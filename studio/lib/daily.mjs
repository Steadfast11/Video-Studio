// The release day is a New York calendar day, independent of the Mac time zone.
import { eastern } from './growth.mjs';
import { db, save, flush } from './store.mjs';
import { add } from './queue.mjs';
import { status } from './youtube.mjs';

const hour=3600000;
const calendar=new Intl.DateTimeFormat('en-CA',{timeZone:'America/New_York',year:'numeric',month:'2-digit',day:'2-digit'});
export function dayKey(now=Date.now(),delta=0) {
  const parts=Object.fromEntries(calendar.formatToParts(now).map(p=>[p.type,p.value]));
  return new Date(Date.UTC(+parts.year,+parts.month-1,+parts.day+delta)).toISOString().slice(0,10);
}
const active=job=>['running','queued','waiting'].includes(job.status);
const videoOf=slot=>db.videos.find(v=>v.daily===slot.key && v.attempt===slot.attempt);
const lastJob=slot=>db.jobs.findLast(j=>j.daily===slot.key && j.attempt===slot.attempt);
export function dailyStatus() {
  const d=db.settings.daily;
  if (!d) return {on:false,rows:[]};
  return {on:d.on,repeat:d.repeat,day:d.day,pause:d.pause,rows:d.slots.map(s=>{
    const v=videoOf(s),j=lastJob(s);
    const state=v?.yt?.id?'Uploaded':v?.uploading?'Uploading':s.stop||v?.error||
      (s.sent?'Check Studio':j?.status==='running'?j.stage:j?.status==='done'?'Checking':j?.status)||'Waiting';
    return {at:s.at,engine:s.engine,kind:s.kind,state,title:v?.text?.title};
  })};
}

const times=['09:00','12:00','15:00','18:00','21:00'];
export function batch(day) {
  const date=new Date(day+'T12:00:00'), serial=Math.floor(Date.parse(day)/86400000);
  const variety=['race','arena','double','merge','giant','floors','wall','domino'];
  const choices=variety;
  const engines=['plate',choices[serial%choices.length],'cut',choices[(serial+3)%choices.length],'tower'];
  const slots=times.map((time,i)=>{
    let at=eastern(date,time);
    while (db.videos.some(v=>Math.abs((v.planAt||0)-at)<20*60000)) at+=30*60000;
    return {key:day+'-'+i,at,engine:engines[i],kind:i===4?'long':'short',attempt:0};
  });
  return {day,slots};
}

function stop(d) {
  d.on=false;
  d.repeat=false;
  db.settings.autopilot.on=!!d.restore;
  db.settings.autopilot.post=false;
}

export function switchDaily(on,repeat=false,now=Date.now()) {
  const previous=db.settings.daily, a=db.settings.autopilot;
  if (!on) {
    if(previous?.on) stop(previous);
  } else {
    const account=status();
    if (!account.connected || !account.channel?.id) throw Error('Connect your YouTube channel first.');
    const today=dayKey(now);
    const resume=previous?.day>=today && previous.channel===account.channel.id &&
      previous.slots.some(s=>!videoOf(s)?.yt?.id && !s.stop && s.at>now+15*60000);
    const tomorrow=batch(today).slots[0].at<now+hour || previous?.day===today;
    const day=tomorrow?dayKey(now,1):today;
    if(previous?.on || resume) {
      if(previous.channel!==account.channel.id) throw Error('Reconnect the original channel');
      previous.on=true;
      previous.repeat=repeat;
    } else {
      if(previous?.day>=day && !repeat) throw Error('This batch has already run. Try again next release day.');
      const next=previous?.day>=day?dayKey(now,2):day;
      db.settings.daily={...batch(next),channel:account.channel.id,on:true,repeat,restore:a.on};
    }
    a.on=true;
    a.post=false;
  }
  save('settings',db.settings);
  flush();
}

let working=false;
export async function dailyTick(call,now=Date.now()) {
  const d=db.settings.daily;
  if(!d?.on || working) return;
  working=true;
  const current=()=>db.settings.daily===d && d.on && db.settings.autopilot.on;
  const update=()=>{ save('settings',db.settings); flush(); };
  try {
    if(!current()) return;
    if(d.day<dayKey(now)){
      if(!d.repeat) { stop(d); update(); return; }
      const day=batch(dayKey(now)).slots[0].at<now+hour?dayKey(now,1):dayKey(now);
      Object.assign(d,batch(day));
      update();
    }
    if (d.slots.every(s=>videoOf(s)?.yt?.id || s.stop)) {
      if(!d.repeat) {stop(d);update();}
      return;
    }
    const account=status();
    const pause=account.connected && account.channel?.id===d.channel ?
      (d.retry>now?'YouTube limit · retry in '+Math.ceil((d.retry-now)/60000)+' min':'') :
      'Reconnect the original channel';
    if(d.pause!==pause){d.pause=pause;update();}
    if(!account.connected || account.channel?.id!==d.channel) return;
    for(const slot of d.slots) {
      if(!current()) return;
      const v=videoOf(slot),job=lastJob(slot);
      if (slot.stop||v?.yt?.id||v?.uploading||job&&active(job)) continue;
      if (slot.at<=now+15*60000) { slot.stop='Missed time'; update(); continue; }
      if (job?.status==='cancelled' || v?.status==='trash') {slot.stop='Cancelled';update();continue;}
      const rejected=v && (v.kind!==slot.kind || (slot.kind==='long' && (!v.facts?.winner || v.dur<360 || v.dur>720)) || !v.check || v.check.warnings?.length);
      if (!v||rejected) {
        if(db.jobs.some(active)) continue;
        if (rejected||job) {
          if (slot.attempt>=2) {slot.stop='Review needed';update();continue;}
          slot.attempt++;
        }
        add({type:'make',engine:slot.engine,opts:slot.kind==='long'?{kind:'long',rounds:18}:{kind:'short'},auto:true,daily:slot.key,attempt:slot.attempt});
        update();
        continue;
      }
      if (slot.sent || d.retry>now || db.videos.some(x=>x.uploading)) continue;
      if(db.videos.some(x=>x.id!==v.id && Math.abs(x.planAt-slot.at)<20*60000)) {
        slot.stop='Schedule conflict';update();continue;
      }
      if (!slot.approved) {
        if(v.status!=='new') {slot.stop='Manually changed';update();continue;}
        await call('approve',{ids:[v.id]});
        if(!current()) return;
        await call('plan_set',{id:v.id,time:new Date(slot.at).toISOString()});
        slot.approved=true; update();
      }
      if(!current()) return;
      if(v.status!=='planned'||v.planAt!==slot.at){slot.stop='Manually changed';update();continue;}
      // Persist intent before network I/O. Never repeat an ambiguous result.
      slot.sent=true; update();
      const result=await call('post',{ids:[v.id]});
      if(result.posted!==1) {
        if (/uploadLimitExceeded|quotaExceeded/.test(v.error||'') && (slot.retries||0)<3) {
          slot.retries=(slot.retries||0)+1; d.retry=now+2*hour; slot.sent=false;
          d.pause='YouTube limit · retry in 2 hours';
        } else slot.stop='Check YouTube Studio';
      }
      if(!d.repeat && d.slots.every(s=>videoOf(s)?.yt?.id || s.stop)) stop(d);
      update();
      return;
    }
  } finally {working=false;}
}

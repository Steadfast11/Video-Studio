import { $, S, V, esc, act, api, guard, toast, n, vids, eng, med, mm, jobPct } from './core.js';
import { posted } from './chat.js';
import { postable } from './posting.js';

const setup = y => `<ol class="steps"><li>Make the YouTube channel. In YouTube Studio turn on “Advanced features” (phone check).</li><li class="${y.client ? 'ok' : ''}">In Google Cloud make a project, turn on “YouTube Data API v3” and create an OAuth client of type “Desktop app”. Save its file as <code>studio/data/youtube-client.json</code>.</li><li>Sign in with the channel’s Google account.<p class="row"><button class="go" data-do="connect" ${y.client ? '' : 'disabled'}>Sign in with Google</button>${y.client ? '' : '<span class="s">Do step 2 first.</span>'}</p></li><li>Google’s rule: a new project can only upload as <b>private</b> until Google checks it. Send the audit form early. Until then, switch each video to public in YouTube Studio.</li></ol>`;
const settings = () => `<div class="sets"><label>Automatic posting<input id="auto-post" type="checkbox" ${S.pilot.post ? "checked" : ""}></label><p class="s">Uploads approved, planned videos while Autopilot is on.</p><label>Auto-approve clean new videos<input id="auto-approve" type="checkbox" ${S.pilot.approve ? "checked" : ""}></label><label>New uploads are<select id="pr">${['private', 'unlisted', 'public'].map((x) => `<option ${x === S.settings.privacy ? 'selected' : ''}>${x}</option>`).join('')}</select></label><label>Claude model<select id="mo">${[['haiku', 'Haiku, cheapest'], ['sonnet', 'Sonnet'], ['opus', 'Opus, smartest']].map(([x, t]) => `<option value="${x}" ${x === S.settings.model ? 'selected' : ''}>${t}</option>`).join('')}</select></label><p class="s">The Claude panel uses your own Claude plan. Everything works without it.</p></div>`;
const fmt = x => x == null ? '—' : x.toLocaleString('en-US');
const time = t => new Date(t).toLocaleString('en-US', {
  timeZone: 'America/New_York', month: 'short', day: 'numeric', hour: 'numeric', minute: '2-digit'
}) + ' ET';
const mb = x => (x / 1048576).toFixed(2);
const delivered = () => vids().filter(v => v.yt?.id || v.status === 'posted').sort((a,b) => (b.yt?.at || 0) - (a.yt?.at || 0));
const thumb = v => `<span class="ch-thumb"><img loading="lazy" alt="" src="${med(v,'thumb.jpg')}"></span>`;
const title = v => esc(v.text?.title || eng(v.engine)?.name || v.id);
const link = (url, label) => `<a href="${url}" target="_blank" rel="noopener noreferrer">${label} ↗</a>`;
const metrics = [['views','Views'],['likes','Likes'],['comments','Comments'],['subs','Subs gained']];
let report = new Map(), checked = 0, message = '', analytics, loading = false, generation = 0;
let timer, sort = 'latest', filter = 'all', owner;

function status(v) {
  const m = report.get(v.yt?.id);
  if (!m) return [v.yt?.id ? 'Uploaded' : 'Unverified', !v.yt?.id ? 'Missing YouTube ID' : checked && report.has(v.yt.id) ? 'Unavailable on YouTube' : 'Visibility unverified', 'unknown'];
  if (['failed','rejected','deleted'].includes(m.status)) return [m.status, m.reason || 'Check YouTube Studio', 'bad'];
  if (m.status === 'uploaded') return ['Processing', 'YouTube received the file', 'pending'];
  if (m.status !== 'processed') return ['Uploaded', 'Processing unverified', 'unknown'];
  if (m.privacy === 'private' && m.publishAt) return ['Scheduled', time(m.publishAt), 'scheduled'];
  if (m.privacy === 'public') return ['Public', '', 'public'];
  return [m.privacy || 'Uploaded', v.planAt ? 'No schedule confirmed' : '', 'unknown'];
}

function activity() {
  const pane = $('#ch-activity');
  if (!pane) return;
  const list = vids().filter(v => !v.yt && (v.uploading || postable(v)));
  const active = list.filter(v => v.uploading), waiting = list.filter(postable);
  const stages = { access:'Checking YouTube access', session:'Opening upload session', sending:'Uploading to YouTube' };
  const review = vids().filter(v => v.outbox && v.status === 'new').length;
  const warning = S.eventsOffline ? '<div class="ch-warning">Live updates paused. Reconnecting to Video Studio…</div>' : '';
  const html = warning + active.map(v => {
    const t = S.transfers?.[v.id];
    if (!t) return `<div class="ch-warning">${title(v)} · No live transfer confirmed. Check YouTube Studio before retrying.</div>`;
    const pct = Math.floor(100 * t.bytes / t.size);
    const elapsed = Math.max(0, Math.floor(((S.eventsOffline ? t.updated : Date.now())-t.started)/1000));
    const speed = t.bytes && t.updated > t.started ? mb(t.bytes * 1000 / (t.updated-t.started)) : null;
    const idle = Math.floor((Date.now()-t.updated)/1000);
    return `<section class="ch-live">${thumb(v)}<div>
      <div class="row"><strong>${stages[t.stage]}</strong><span class="sp"></span><b>${pct}%</b></div>
      ${title(v)}<progress aria-label="Bytes confirmed by YouTube" value="${t.bytes}" max="${t.size}"></progress>
      <div class="row">${mb(t.bytes)} / ${mb(t.size)} MiB confirmed · ${mm(elapsed)} elapsed
      ${speed ? ' · '+speed+' MiB/s avg. at last confirmation' : ''}
      ${idle > 30 ? ' · Waiting for YouTube ('+idle+'s)' : ''}</div></div></section>`;
  }).join('');
  if (pane._last !== html) { pane.innerHTML = html; pane._last = html; }
  const pending = $('#ch-pending');
  const rows = waiting.map(v => `<div class="ch-local">${thumb(v)}<div class="sp"><strong>${title(v)}</strong>
    <div class="${v.error ? 'warn':'s'}">${v.error ? 'Upload failed · '+esc(v.error) :
    v.planAt ? 'Local plan · '+time(v.planAt)+(v.planAt <= Date.now()+600000 ? ' · Too close to schedule. Check visibility before posting.' : '') :
    'Approved · '+esc(S.settings.privacy)}${v.outbox ? ' · Waiting to send' : ''}</div></div>
    <button data-do="open" data-id="${v.id}">Open</button></div>`).join('');
  const key = [rows,review,S.youtube.connected].join('|');
  if (pending._key === key) return;
  pending._key = key;
  pending.innerHTML = rows ? `<section class="ch-panel"><div class="ch-bar"><h2>Not uploaded · ${waiting.length}</h2>
    ${S.youtube.connected ? '<button class="go" data-do="outbox">Post approved videos</button>' : ''}</div>${rows}</section>` : '';
  $('#ch-review').innerHTML = review ? `<button data-go="review">${review} in outbox need review ↗</button>` : '';
}

function render() {
  if (!$('#channel')) return;
  const all = delivered(), counts = all.map(status);
  const publicCount = counts.filter(x=>x[2]==='public').length;
  const next = all.map(v=>report.get(v.yt?.id)).filter(x=>x?.privacy==='private' && x.publishAt && x.status==='processed').sort((a,b)=>a.publishAt-b.publishAt);
  const total = key => all.length && all.every(v=>report.get(v.yt?.id)?.[key]!=null)
    ? all.reduce((sum,v)=>sum+report.get(v.yt.id)[key],0) : null;
  const complete = all.length && all.every(v=>report.get(v.yt?.id));
  const tiles = [['Uploaded',all.filter(v=>v.yt?.id).length],['Public',complete ? publicCount : null],['Scheduled',complete ? next.length : null],
    ...metrics.slice(0,3).map(([k,label])=>[label,total(k)])];
  $('#ch-summary').innerHTML = tiles.map(([label,value])=>`<div><small>${label}</small><b>${fmt(value)}</b></div>`).join('');
  $('#ch-next').textContent = next.length ? 'Next release · '+time(next[0].publishAt) : '';
  $('#ch-sync').textContent = loading ? 'Checking YouTube…' : (checked ? 'Checked '+time(checked) : '');
  $('#ch-error').textContent = message;
  $('#ch-refresh').disabled = loading || !all.length || !S.youtube.connected;
  const filtered = all.filter(v => filter === 'all' || status(v)[2] === filter);
  if (sort !== 'latest') filtered.sort((a,b)=>(report.get(b.yt?.id)?.[sort] ?? -1)-(report.get(a.yt?.id)?.[sort] ?? -1));
  $('#ch-rows').innerHTML = filtered.map(v => {
    const id = encodeURIComponent(v.yt?.id || ''), m = report.get(v.yt?.id);
    const [label,detail,kind] = status(v);
    const name = esc(m?.title || v.text?.title);
    return `<article class="ch-grid ch-item"><div class="ch-video">${thumb(v)}
      <div><strong>${id ? link('https://youtu.be/'+id,name) : name}</strong>
      <div class="ch-meta">${v.kind==='short'?'Short':'Video'} · ${mm(v.dur)}${v.yt?.at ? ' · Uploaded '+time(v.yt.at) : ''}</div></div></div>
      <div class="ch-state"><span class="ch-tag ${kind}">${esc(label)}</span>${detail ? '<small>'+esc(detail)+'</small>' : ''}</div>
      ${metrics.map(([k,label])=>`<div class="ch-stat"><small>${label}</small>${fmt(m?.[k])}</div>`).join('')}
      <div class="ch-open">${id ? link('https://studio.youtube.com/video/'+id+'/analytics/tab-overview/period-default','Studio') : ''}</div></article>`;
  }).join('') || `<div class="ch-note">${all.length ? 'No uploads match this filter.' : 'Your uploads will appear here once YouTube returns a video ID.'}</div>`;
  $('#ch-note').textContent = !all.length || (loading && !checked) ? '' :
    '— means no data. '+(analytics === 'available' ? 'Subs gained counts subscriptions on each video’s watch page. Analytics can lag.' :
    analytics === 'permission' ? 'Subs gained needs YouTube Analytics read access. Open Studio for the individual report.' :
    'Subscriber data is unavailable. Open Studio for the individual report.');
}

async function sync(force = false) {
  const turn = ++generation, ids = [...new Set(delivered().map(v=>v.yt?.id).filter(Boolean))];
  clearTimeout(timer);
  loading = !!(S.youtube.connected && ids.length);
  message = '';
  render();
  if (!loading) return;
  try {
    const fresh = new Map(ids.map(id=>[id,null]));
    let stamp = Infinity, source;
    for (let i=0; i<ids.length; i+=50) {
      const r = await api('/api/channel',{ids:ids.slice(i,i+50),refresh:force});
      if (turn !== generation) return;
      for (const m of r.videos) fresh.set(m.id,m);
      stamp = Math.min(stamp,r.checked);
      source = r.analytics;
    }
    report = fresh; checked = stamp; analytics = source;
  } catch (e) {
    if (turn === generation) message = e.message + (checked ? ' Showing last known data.' : ' Visibility is unverified.');
  } finally {
    if (turn === generation) {
      loading = false;
      render();
      const processing = [...report.values()].some(m=>m?.status==='uploaded');
      timer = setTimeout(()=>sync(),processing ? 65000 : 300000);
    }
  }
}

function scores() {
  if (!S.scores.length) return '';
  return `<details class="ch-panel ch-note"><summary>What works · Local scores</summary><table>
    <tr><th>Type</th><th>Videos</th><th>Avg views</th><th>Watched</th><th>Clicks</th><th>Assessment</th></tr>
    ${[...S.scores].sort((a,b)=>b.score-a.score).map(x=>`<tr><td>${esc(eng(x.engine)?.name||x.engine)}${x.kind==='long'?' (long)':''}</td>
      <td>${x.n}</td><td>${fmt(x.views)}</td><td>${x.pct || '—'}%</td><td>${x.ctr || '—'}%</td>
      <td>${x.n<3?'Too early to say':x.score>.35?'Make more':x.score>-.35?'Normal':x.n>=5?'Resting':'Weak'}</td></tr>`).join('')}</table></details>`;
}

function dailyProgress() {
  const bar=$('#daily-progress');
  if (!bar) return;
  let done=0, total=0;
  for (const slot of S.settings.daily?.slots || []) {
    const match=x=>x.daily===slot.key && x.attempt===slot.attempt;
    const v=S.videos.find(match), j=S.jobs.findLast(match);
    if (v?.yt?.id) { done++; total+=20; continue; }
    const t=S.transfers?.[v?.id];
    if (v) total+=16+(t?.size ? 4*t.bytes/t.size : 0);
    else if (j?.status==='running') total+=.16*jobPct(j);
  }
  const pct=done===5?100:Math.min(99,Math.floor(total));
  bar.value=pct;
  $('#daily-pct').textContent=pct+'%';
  $('#daily-count').textContent=done+'/5 uploaded';
}
function showDaily() {
  dailyProgress();
  if (!$('#daily-five')) return;
  const d=S.pilot.daily || {rows:[]};
  const b=$('#daily-run'), toggle=$('#daily-repeat');
  b.textContent=d.on?'Stop batch':'Run 5 once';
  b.disabled=!d.on && !S.youtube.connected;
  toggle.checked=!!(d.on && d.repeat);
  toggle.disabled=!d.on && !S.youtube.connected;
  $('#daily-when').textContent=d.pause || (d.day ? d.day+' · New York'+(d.on?'':' · Stopped') : 'Next full release day · New York time');
  $('#daily-rows').innerHTML=d.rows.map(row=>`<div title="${esc(row.title)}">
    <strong>${esc(eng(row.engine)?.name||row.engine)}</strong>
    <small>${time(row.at)}</small><span>${esc(row.state)}</span></div>`).join('');
  $('#auto-post').disabled=$('#auto-approve').disabled=!!d.on;
}
async function dailyChange(on,repeat) {
  try {
    $('#daily-run').disabled=$('#daily-repeat').disabled=true;
    S.pilot=await act('daily_run',{on,repeat});
    toast(on?(repeat?'Daily publishing started':'One batch started'):'Stopped. Existing YouTube schedules are unchanged.');
  } finally { controls(); }
}

function controls() {
  if (!$('#channel')) return;
  $('#auto-post').checked = !!S.pilot.post;
  $('#auto-approve').checked = !!S.pilot.approve;
  $('#pr').value = S.settings.privacy;
  $('#mo').value = S.settings.model;
  showDaily();
  $('#ch-mode').textContent = S.pilot.daily?.on ? (S.pilot.daily.repeat?'Daily 5 on':'One batch running') : 'Auto-post '+(S.pilot.post ? S.pilot.on ? 'on' : 'paused' : 'off');
}

V.channel = {
  show() {
    const y = S.youtube;
    if (!y.connected || owner !== y.channel?.id) {
      report.clear(); checked = 0; analytics = null; owner = y.channel?.id;
    }
    $('#view').innerHTML = `<div id="channel">
      <div class="row ch-head"><span class="ch-logo" aria-hidden="true"></span><div class="sp">
        <h1>${esc(y.channel?.title || 'YouTube channel')}</h1>
        <div class="ch-meta">${y.connected?'YouTube connected':'Not connected'} · <span id="ch-mode"></span></div></div>
        <span id="ch-review"></span><button id="ch-settings" aria-expanded="false" aria-controls="ch-options">Settings</button>
      </div>
      <div id="ch-options" hidden>${settings()}</div>
      ${y.connected?'':setup(y)}
      <div class="daily-total" title="Each video contributes 16% for production and 4% for upload. Progress is estimated until YouTube confirms the upload.">
        <div class="row"><strong>Daily 5 progress</strong><span class="sp"></span><span id="daily-count"></span><b id="daily-pct"></b></div>
        <progress id="daily-progress" aria-label="Daily 5 overall progress" max="100" value="0"></progress>
      </div>
      <section class="ch-panel" id="daily-five">
        <div class="ch-bar"><div><h2>Daily 5</h2><div class="s">2 ASMR Shorts · 2 other Shorts · 1 Tower episode (~8 min)</div></div>
          <div class="row"><button class="go" id="daily-run">Run 5 once</button>
          <label class="row"><input type="checkbox" id="daily-repeat">Automatic</label></div>
        </div>
        <div id="daily-rows"></div>
        <div class="ch-note"><strong id="daily-when"></strong> · Creates, checks and schedules public releases. Keep Studio running. Automatic repeats daily.</div>
      </section>
      <div id="ch-activity" aria-live="polite"></div>
      <div id="ch-summary" aria-label="Totals for uploads tracked in Video Studio"></div>
      <div class="row ch-info"><strong id="ch-next"></strong><span class="sp"></span>
        <span id="ch-sync" role="status"></span><button id="ch-refresh">Refresh</button></div>
      <p id="ch-error" class="warn" role="alert"></p>
      <div id="ch-pending"></div>
      <section class="ch-panel"><div class="ch-bar"><h2>Studio uploads</h2>
        <div class="row"><select id="ch-filter" aria-label="Filter by upload status">
          <option value="all">All uploads</option><option value="public">Public</option><option value="scheduled">Scheduled</option>
          <option value="pending">Processing</option><option value="bad">Rejected or failed</option><option value="unknown">Other</option>
        </select><select id="ch-sort" aria-label="Sort videos"><option value="latest">Latest first</option>
        ${metrics.map(([k,label])=>`<option value="${k}">Most ${label.toLowerCase()}</option>`).join('')}</select></div></div>
        <div class="ch-grid ch-label"><span>Video</span><span>Visibility</span>${metrics.map(([,l])=>'<span>'+l+'</span>').join('')}<span>Report</span></div>
        <div id="ch-rows"></div><p id="ch-note" class="ch-note"></p>
      </section>${scores()}</div>`;
    controls();
    $('#daily-run').onclick=()=>guard(()=>dailyChange(!S.pilot.daily?.on,false));
    $('#daily-repeat').onchange=e=>guard(()=>dailyChange(e.target.checked,e.target.checked));
    $('#ch-filter').value = filter;
    $('#ch-sort').value = sort;
    $('#ch-filter').onchange = e => { filter = e.target.value; render(); };
    $('#ch-sort').onchange = e => { sort = e.target.value; render(); };
    $('#ch-refresh').onclick = () => sync(true);
    $('#ch-settings').onclick = e => {
      const panel = $('#ch-options');
      panel.hidden = !panel.hidden;
      e.currentTarget.setAttribute('aria-expanded', String(!panel.hidden));
    };
    const change = async (name,p) => {
      try {
        const result = await act(name,p);
        if (name==='settings') S.settings = result; else S.pilot = result;
        toast('Saved');
      } finally { controls(); }
    };
    $('#auto-post').onchange = e => guard(() => {
      if (e.target.checked && !confirm('Automatically upload approved, planned videos while Autopilot is on?')) return controls();
      return change('autopilot',{post:e.target.checked});
    });
    $('#auto-approve').onchange = e => guard(()=>change('autopilot',{approve:e.target.checked}));
    $('#pr').onchange = e => guard(()=>change('settings',{privacy:e.target.value}));
    $('#mo').onchange = e => guard(()=>change('settings',{model:e.target.value}));
    activity();
    sync();
  },
  video(v,old) {
    dailyProgress();
    activity();
    if (v.status==='posted' && old?.status!=='posted') {
      filter = 'all'; sort = 'latest';
      $('#ch-filter').value = filter; $('#ch-sort').value = sort;
      sync(true);
    }
    else if (old?.status==='posted') render();
  },
  job:dailyProgress, transfer() { dailyProgress(); activity(); }, machine:activity, pilot:controls, settings() { controls(); activity(); },
  leave() { ++generation; clearTimeout(timer); }
};
export const acts = {
  connect: async () => {
    const w = open('about:blank');
    try { w.location = await act('youtube_connect'); } catch (e) { w?.close(); throw e; }
  },
  outbox: async () => {
    const list = vids().filter(postable);
    if (!list.length) return toast('Approve videos in Review first');
    const scheduled = list.filter(v=>v.planAt>Date.now()+600000).length;
    const immediate = list.length-scheduled;
    if (confirm(`Post ${n(list.length,'video')} to YouTube?\n${scheduled} scheduled · ${immediate} immediately ${S.settings.privacy}`)) {
      posted(await act('post',{ids:list.map(v=>v.id)}));
    }
  }
};

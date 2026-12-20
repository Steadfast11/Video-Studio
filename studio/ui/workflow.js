import { $, S, esc, eng, vid, vids, med, vsrc, fresh, live, cur, jobName, jobPct, STG, mm, left, soon, clock } from './core.js';

const paths = {
  idea:'M9 18h6M10 22h4M9 15c0-3-4-3-4-8a7 7 0 0 1 14 0c0 5-4 5-4 8Z',
  render:'M12 2 2 7v10l10 5 10-5V7ZM2 7l10 5 10-5M12 12v10',
  sound:'M3 10v4m4-9v14m5-17v20m5-15v10m4-7v4',
  encode:'M8 4H3v5m13-5h5v5M3 15v5h5m13-5v5h-5M10 8l6 4-6 4z',
  check:'M21 12a9 9 0 1 1-9-9 9 9 0 0 1 9 9ZM8 12l3 3 6-6',
  text:'M4 7V4h16v3M12 4v16m-4 0h8',
  library:'M3 6h7l2 2h9v12H3ZM4 3h7',
  expand:'M4 9V4h5m6 0h5v5m0 6v5h-5M9 20H4v-5',
  flow:'M3 5h5v5H3zM16 14h5v5h-5zM8 7h1q3 0 3 3v4q0 3 4 3'
};
const icon=k=>`<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true"><path d="${paths[k]}"/></svg>`;
const names={idea:'Idea',render:'Render',sound:'Audio',encode:'Encode',check:'Check',text:'Titles',library:'Library'};
let timer, mediaKey, loading;
function put(id,html) {
  const el=$(id);
  if(el && el._html!==html){el.innerHTML=html;el._html=html;}
}
function preview(j,v) {
  const key=j ? j.id+':'+j.video : v?.id+':'+v?.rev;
  if(key===mediaKey) return;
  mediaKey=key; loading=null;
  const el=$('#wf-media');
  el.innerHTML=j ? '<span>Preparing preview…</span>' : v ?
    `<video playsinline controls preload="metadata" poster="${med(v,'thumb.jpg')}" src="${vsrc(v)}"></video>` : '<span>Choose a simulation below</span>';
  el.style.setProperty('--still',j||!v?'none':'url("'+med(v,'thumb.jpg')+'")');
  refreshFrame();
}
function refreshFrame(){
  const j=cur(),el=$('#wf-media');
  if(!j?.video || !el || loading || document.hidden || j.type==='edit') return;
  const img=new Image(), key=mediaKey;
  loading=img;
  img.onload=()=>{if(key===mediaKey && el.isConnected){el.replaceChildren(img);el.style.setProperty('--still','url("'+img.src+'")');}if(loading===img)loading=null;};
  img.onerror=()=>{if(loading===img)loading=null;};
  img.alt='Latest rendered frame';
  img.src='/media/'+j.video+'/preview.jpg?t='+Date.now();
}
export function paint(){
  if(!$('#workflow'))return;
  const j=cur(), v=j ? vid(j.video) : vids()[0];
  const historyOpen=$('#wf-jobs details')?.open;
  const recent=S.jobs.filter(x=>['done','failed','cancelled'].includes(x.status)).reverse();
  const focus=j||recent.find(x=>x.video===v?.id);
  const waiting=live().filter(x=>x!==j);
  const pilot=S.pilot, daily=pilot.daily;
  preview(j?.type==='edit'?null:j,v);
  put('#wf-title',esc(j?jobName(j):v?.text?.title||'Preview'));
  put('#wf-state',j?'<i></i> '+(j.type==='edit'?'Editing':names[j.stage]||'Preparing'):'Library preview');
  put('#wf-mode',daily?.on ? `<button data-go="channel">Daily 5 · ${daily.rows.filter(x=>x.state==='Uploaded').length}/5 ↗</button>` :
    `<button data-do="pilot" role="switch" aria-checked="${!!pilot.on}"><em></em>Autopilot ${pilot.on?'on':'off'}</button>`);
  put('#wf-running',j?`<span>${esc(STG[j.stage]||'Preparing')} · ${jobPct(j)}% estimated</span><button data-do="cancel" data-id="${j.id}">Stop</button>`:'<span>Idle</span>');
  const keys=Object.keys(names);
  const points=[[12,29],[37,29],[62,29],[87,29],[76,76],[49,76],[21,76]];
  const paths=points.slice(1).map(([x,y],i)=>{
    const [sx,sy]=points[i];
    const d=i===3?'M87 29 C100 29 100 76 76 76':`M${sx} ${sy} L${x} ${y}`;
    const current=keys[i+1]===j?.stage;
    return `<path class="${current?'wf-current':focus?.stages?.[keys[i]]?.t1?'wf-past':''}" d="${d}"/>`;
  }).join('');
  const nodes=keys.map((k,i)=>{
    const stage=focus?.stages?.[k],active=j?.stage===k,done=stage?.t1||stage&&focus?.status==='done';
    const metric=active?Math.floor((stage?.p||0)*100)+'%':stage?.t1?mm((stage.t1-stage.t0)/1000):'';
    return `<div class="wf-block n${i} ${active?'active':done?'done':''}" style="left:${points[i][0]}%;top:${points[i][1]}%" title="${names[k]} · ${active?'In progress':done?'Completed':'Waiting'} ${metric}">
      <div>${icon(k)}${done?'<b>✓</b>':''}</div><span>${names[k]}</span>${metric?'<small>'+metric+'</small>':''}</div>`;
  }).join('');
  put('#wf-flow',`<svg class="wf-links" viewBox="0 0 100 100" preserveAspectRatio="none">${paths}</svg>${nodes}`);
  const percent=j?jobPct(j):focus?.status==='done'?100:0;
  $('#wf-fill').style.width=percent+'%';
  $('#wf-fill').classList.toggle('moving',!!j);
  const m=S.machine; put('#wf-info',`<span>${j?esc(soon(left(j))||'Processing'):focus?'Last completed run':'Waiting for a job'}</span><span>CPU ${m.cpu??S.tape?.at(-1)?.[2]??'–'}%　 RAM ${m.free==null?'–':Math.round(100-m.free)}%　 ${Math.round(m.disk||0)} GB free</span>`);
  put('#wf-jobs',`<div class="wf-line"><strong>Jobs <small class="wf-waiting">${waiting.length} queued</small></strong><button data-go="review">Review ${fresh().length} ↗</button></div>`+
    [...live(),...recent].slice(0,3).map(x=>{
      const video=vid(x.video),src=video?med(video,'thumb.jpg'):x.engine?'/ui/posters/'+x.engine+'.jpg':'';
      const action=x.status==='failed'?'retry':live().includes(x)?'cancel':video?'open':'';
      const label={retry:'Retry',cancel:'Cancel',open:'Open'};
      return `<div class="wf-job">${src?`<img alt="" src="${src}">`:icon('flow')}<div><strong>${esc(video?.text?.title||jobName(x))}</strong><small class="${x.status==='failed'?'wf-failed':''}" title="${esc(x.error)}">${esc(x.why||(x.error==='probe is not defined'?'Previous render failed · Media check':x.error)||(x.status==='running'?STG[x.stage]||'Starting':x.status))}</small></div>
        ${action?`<button data-do="${action}" data-id="${action==='open'?video.id:x.id}">${label[action]}</button>`:''}</div>`;
    }).join('')+`<details><summary>All jobs & history</summary><div id="wf-history"></div></details>`);
  if(historyOpen) $('#wf-jobs details').open=true;
  put('#wf-history',[...live(),...recent].map(x=>`<p>${clock(x.created)} · ${esc(jobName(x))} · ${esc(x.status)} ${x.status==='failed'?`<button data-do="retry" data-id="${x.id}">Retry</button>`:''}</p>`).join('')+(waiting.length?'<button data-do="stopall">Stop all</button>':''));
}
export function mount(){
  mediaKey=null;
  $('#rackbox').innerHTML=`<div id="workflow">
    <div class="wf-line wf-top"><h1>${icon('flow')} Studio <small>${esc(S.youtube?.channel?.title||'Local workspace')}</small></h1><span class="sp"></span><span id="wf-mode"></span>
    <button data-go="channel">Daily 5 ↗</button><button data-do="layout">Classic view</button><button class="go" data-do="browse">＋ Create video</button></div>
    <div class="wf-grid"><section class="wf-preview"><div class="wf-line"><span id="wf-state"></span><button data-do="expand" aria-label="Full screen">${icon('expand')}</button></div>
    <div id="wf-media"></div><strong id="wf-title"></strong></section>
    <div class="wf-right"><section><div class="wf-line"><strong>Production workflow</strong><div id="wf-running"></div></div>
    <div id="wf-flow"></div><div class="wf-track"><div id="wf-fill"></div></div><div id="wf-info"></div></section><section id="wf-jobs"></section></div></div></div>`;
  paint();timer=setInterval(refreshFrame,1200);
}
export function unmount(){clearInterval(timer);mediaKey=null;loading=null;}
export const expand=()=>document.fullscreenElement?document.exitFullscreen():$('#wf-media')?.requestFullscreen();
export function listen(){const v=$('#wf-media video');if(v){v.muted=!v.muted;v.play();}}

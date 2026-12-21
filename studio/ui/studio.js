import * as flow from './workflow.js';
// Home: the machine (rack.js) and, under it, the types you can order.
import * as rack from './rack.js';
import { $, $$, S, V, at, esc, act, toast, guard, go, mm, n, med, vsrc, eng, vid, vids, live, cur, fresh, STG, jobName, jobPct, left, soon, when, status, store, keep } from './core.js';
let pick = store('type', ''), only = store('only', 'all')==='rest'?'all':store('only','all'), opts = store('opts', {}), count = 1;
const types = () => S.engines.filter((e) => !e.hidden), shown = () => types().filter((e) => only === 'all' ? true : only === 'rest' ? e.retired : e.kinds.includes(only) && !e.retired), usable = (id) => (S.pilot.types.some(id=>types().some(t=>t.id===id)) ? S.pilot.types.includes(id) : !eng(id)?.retired);
let classic=store('studioClassic',false);
const paint=()=>classic?rack.paint():flow.paint();
V.studio = {
  show() {
    document.body.classList.toggle('workflow-mode',!classic);
    $('#view').innerHTML=(classic?'<button data-do="layout" class="mh">Workflow view</button>':'')+'<section id="rackbox"></section><section id="make"></section>';
    make();
    if(classic) rack.mount({picked:()=>pick}); else flow.mount();
  },
  job(j){if(classic) rack.onJob(j);else flow.paint();},
  video(v,old){if(classic) rack.onVideo(v,old);else flow.paint();if(!$('#make:focus-within')&&!v.uploading)make();},
  pilot:paint, machine(){if(classic)rack.onTape();else flow.paint();},
  leave(){if(classic)rack.unmount();else flow.unmount();document.body.classList.remove('workflow-mode');},
  keys:{f:()=>classic?rack.acts.show():flow.expand(),m:()=>classic?rack.acts.listen():flow.listen(),Escape:()=>{if(classic)rack.acts.closebox();}}
};
/* ---------- order a video ---------- */
function make() {
  const T = shown(), e = T.find((x) => x.id === pick) || T[0], b = $('#make'); if (!b || !e) return; pick = e.id; const s = vids().find((v) => v.engine === e.id && v.kind === 'short') || vids().find((v) => v.engine === e.id), o = opts[e.id] || {}, made = vids().filter((v) => v.engine === e.id).length;
  b.innerHTML = `<div class="row mh"><h1>Physics Studio</h1><span class="sp"></span><div class="seg" role="group" aria-label="Show">${[['all', 'All'], ['short', 'Shorts'], ['long', 'Long']].map(([k, t]) => `<button data-do="only" data-k="${k}" aria-pressed="${only === k}">${t}</button>`).join('')}</div><button data-do="surprise" title="One video of a type you have not made for a while">Surprise me</button><button data-do="mix">One of every type</button></div>
  <div class="order"><div class="types" role="listbox" aria-label="Video types">${T.map((x) => `<button class="ty ${x.retired ? 'old' : ''}" role="option" aria-selected="${x.id === e.id}" data-do="type" data-id="${x.id}"><img src="/ui/posters/${x.id}.jpg" alt="" loading="lazy" data-alt="${vids().find((v) => v.engine === x.id)?.id || ''}"><span>${esc(x.name)}</span></button>`).join('')}</div>
  <aside class="slip"><div class="pv ${s?.kind === 'long' ? 'wide' : ''}">${s ? `<video src="${vsrc(s)}" poster="${med(s, 'thumb.jpg')}" muted loop playsinline autoplay></video>` : `<img src="/ui/posters/${e.id}.jpg" alt="">`}</div><h2>${esc(e.name)}</h2><p>${esc(e.about)}</p>${e.retired ? `<p class="warn">Autopilot skips it: ${esc(e.retired.toLowerCase())}.</p>` : ''}<div class="opts">${e.options.map((q) => q.key==='seed'?`<label>Seed<input type="number" min="0" max="2147483647" data-opt="seed" value="${esc(o.seed||'')}" placeholder="Random"></label>`:`<label>${esc(q.label)}<select data-opt="${q.key}">${q.values.map((x) => `<option value="${esc(x.v)}" ${o[q.key] === x.v ? 'selected' : ''}>${esc(x.t)}</option>`).join('')}</select></label>`).join('')}</div><div class="row buy"><div class="step"><button data-step="-1" aria-label="Fewer">−</button><output>${count}</output><button data-step="1" aria-label="More">+</button></div><button class="go" data-do="make">Make ${n(count, 'video')}</button></div><p class="s">${esc(e.time || '')}${made ? `, ${made} made so far` : ', never made yet'}</p></aside></div>`;
  $$('.ty img', b).forEach((i) => { i.onerror = () => { i.onerror = null; const v = vid(i.dataset.alt); v ? (i.src = med(v, 'thumb.jpg')) : i.remove(); }; });
}
const DO_make = (k) => { const o = Object.fromEntries($$('.slip [data-opt]').map((x) => [x.dataset.opt, x.value]).filter((x) => x[1])); return act('make_videos', { engine: pick, count: k, options: o }).then((r) => toast(`${n(r.length, 'video')} ordered`, { undo: async () => { for (const i of r) await act('cancel_job', { id: i }); } })); };
const pset = async (p) => { S.pilot = await act('autopilot', p); paint(); };
export const acts = { ...rack.acts,
  layout:()=>{V.studio.leave();classic=!classic;keep('studioClassic',classic);V.studio.show();},
  expand:flow.expand,browse:()=>$('#make').scrollIntoView({behavior:'smooth'}),
  make1: (b) => DO_make(1),
  type: (b) => { pick = b.dataset.id; keep('type', pick); count = 1; const y = $('#view').scrollTop, l = $('.types').scrollTop; make(); paint(); $('#view').scrollTop = y; $('.types').scrollTop = l; $(`.ty[data-id="${pick}"]`)?.focus({ preventScroll: true }); }, only: (b) => { only = b.dataset.k; keep('only', only); make(); },
  make: () => DO_make(count),
  surprise: () => { const T = types().filter((e) => !e.retired && e.kinds.includes('short')), last = S.jobs.filter((j) => j.type === 'make').map((j) => j.engine), L = T.filter((e) => !last.slice(-8).includes(e.id)), e = (L.length ? L : T)[Math.floor(Math.random() * (L.length || T.length))]; return act('make_videos', { engine: e.id, count: 1 }).then((r) => toast(`${e.name} ordered`, { undo: () => act('cancel_job', { id: r[0] }) })); },
  mix: async () => { const T = types().filter((e) => !e.retired && e.kinds.includes('short')).map((e) => e.id); if (!confirm(`Make ${T.length} Shorts, one of every good type? It takes about ${Math.round(T.length * 1.5)} minutes.`)) return; const r = await act('make_mix', { types: T }); toast(`${r.length} videos ordered`); },
  cancel: (b) => act('cancel_job', { id: b.dataset.id }), retry: (b) => act('retry_job', { id: b.dataset.id }), stopall: async () => { if (confirm('Stop every video in the queue?')) for (const j of live().reverse()) await act('cancel_job', { id: j.id }); },
  pilot: () => pset({ on: !S.pilot.on }), ptype: (b) => { const T = types().map((e) => e.id), now = T.filter(usable), i = b.dataset.id, x = now.includes(i) ? now.filter((t) => t !== i) : [...now, i]; if (!x.length) throw new Error('Keep at least one type'); return pset({ types: x }); } };
document.addEventListener('click', (e) => { const s = e.target.closest('[data-step]'); if (s) { count = Math.max(1, Math.min(20, count + +s.dataset.step)); $('.step output').textContent = count; $('.buy .go').textContent = `Make ${n(count, 'video')}`; } });
document.addEventListener('change', (e) => { const d = e.target.dataset || {}; if (d.opt) { (opts[pick] ??= {})[d.opt] = e.target.value; keep('opts', opts); } if (d.ap) { const v = e.target.type === 'checkbox' ? e.target.checked : +e.target.value; e.target.blur(); guard(() => pset({ [d.ap]: v })); } });

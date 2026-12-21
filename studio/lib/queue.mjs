// One heavy job at a time. Before each one: is there enough memory and disk? If not, wait and say why.
import fs from 'node:fs'; import path from 'node:path'; import { db, save, uid, video, vdir } from './store.mjs'; import { pace } from './pacing.mjs'; import { direct, storyWarnings } from "./director.mjs"; import { assets, probe, master, quality, renderEdit, machine } from './media.mjs'; import { ENGINES } from './engines.mjs'; import { write, similar } from './text.mjs'; import { pack } from './growth.mjs';
export const STAGES = ['idea', 'render', 'sound', 'encode', 'check', 'text', 'library']; let cur = null;
export const fileOf = (v) => path.join(vdir(v.id), v.edited ? 'edited.mp4' : 'source.mp4');
export function add(j) { const job = { id: uid('j'), status: 'queued', stages: {}, log: [], created: Date.now(), ...j }; db.jobs.push(job); while (db.jobs.length > 200) db.jobs.shift(); save('job', job); setTimeout(tick, 0); return job; }
export function cancel(id) { const j = db.jobs.find((x) => x.id === id); if (!j) throw new Error('No job ' + id); if (['queued', 'waiting'].includes(j.status)) { j.status = 'cancelled'; save('job', j); } else if (cur?.job === j) { cur.cancelled = true; for (const p of cur.procs) p.kill('SIGTERM'); } return j; }
// after a crash or restart: the job goes back to the front of the queue with the same recipe. A finished picture is not drawn again (render.mjs keeps it in work/).
for (const j of db.jobs) if (j.status === 'running' || j.status === 'waiting') { if (j.status === 'running') { j.tries = (j.tries || 0) + 1; j.log.push('The studio was closed. Going on from here.'); } j.status = (j.tries || 0) < 3 ? 'queued' : 'failed'; j.stages = {}; j.stage = null; if (j.status === 'failed') j.error = 'It stopped the studio three times'; }
{ const known = new Set([...db.videos.map((v) => v.id), ...db.jobs.filter((j) => j.status === 'queued' && j.draft).map((j) => j.draft.id)]); try { for (const d of fs.readdirSync(vdir(''))) if (/^v[a-z0-9]{8,}$/.test(d) && !known.has(d) && !db.jobs.some((j) => j.video === d && j.status === 'done') && fs.existsSync(path.join(vdir(d), 'work'))) fs.rmSync(vdir(d), { recursive: true, force: true }); } catch {} }
let timer = null, onAuto = async () => {}; export const setAuto = (f) => { onAuto = f; };
export async function tick() {
  if (cur) return; const job = db.jobs.find((j) => ['queued', 'waiting'].includes(j.status)); if (!job) return; cur = { job, procs: new Set() };
  const m = await machine(), why = m.free !== null && m.free < 22 ? `Only ${m.free}% memory free. Waiting for other apps to finish.` : m.disk !== null && m.disk < 12 ? `Only ${m.disk} GB disk left. Free some space.` : null;
  if (job.status === 'cancelled') { cur = null; return tick(); }
  if (why) { job.status = 'waiting'; job.why = why; save('job', job); cur = null; clearTimeout(timer); timer = setTimeout(tick, 20000); return; }
  job.status = 'running'; job.why = null; job.started = Date.now(); let last = 0;
  const me = cur, stage = (n, p = 0, f) => { const now = Date.now(); if (job.stage !== n) { if (job.stage) { const o = job.stages[job.stage]; o.p = 1; o.t1 = now; } job.stage = n; job.stages[n] = { t0: now, p }; } else job.stages[n].p = p; if (f) job.stages[n].f = f; if (now - last > 250 || p === 0 || p === 1) { last = now; save('job', job); } }, log = (l) => { if (!l) return; job.log.push(String(l).slice(0, 300)); if (job.log.length > 60) job.log.shift(); };
  const ctx = { cancelled:()=>me.cancelled, procs: me.procs, stage, log, find: video, file: fileOf }; let v = null;
  try { if (job.type === 'make') { stage('idea'); const E = ENGINES[job.engine], h = (db.history[job.engine] ??= []); if(!E?.make) throw Error('Archived video type'); if (job.draft) v = job.draft; else { const pl = await direct(E,job,h,ctx); if(me.cancelled) throw Error('stopped'); v = job.draft = { id: uid('v'), engine: job.engine, kind: pl.kind, recipe: pl.recipe, selection:pl.selection, ...(job.daily?{daily:job.daily,attempt:job.attempt}:{}), status: 'new', created: Date.now(), edited: false }; } job.video = v.id; save('job', job); fs.mkdirSync(vdir(v.id), { recursive: true }); log(JSON.stringify(v.recipe).slice(0, 280)); stage('render'); await E.make(v, ctx); if(me.cancelled) throw Error('stopped'); await finish(v, ctx, true,job.auto); h.push({ ...v.recipe, ...(v.facts ? { facts: { ...v.facts, marks: undefined, stills: undefined, cast: undefined, out: undefined, chapters: undefined } } : {}), at: Date.now() }); delete job.draft; if (h.length > 100) h.shift(); if (job.auto) v.auto=true; db.videos.unshift(v); save('video',v); }
    else if (job.type === 'edit') { v = video(job.video); const d = vdir(v.id), tmp = path.join(d, 'edit.tmp.mp4'); stage('render'); await renderEdit(path.join(d, 'source.mp4'), tmp, job.edit, v.source, { procs: me.procs, p: (p) => stage('render', p) }); if (me.cancelled) throw new Error('stopped'); fs.renameSync(tmp, path.join(d, 'edited.mp4')); v.edited = true; v.edit = job.edit; v.rev = (v.rev || 0) + 1; stage('check'); const m2 = await assetsFor(v, ctx); Object.assign(v, m2); v.kind = v.h > v.w && v.dur <= 180 ? 'short' : 'long'; v.check = await quality(fileOf(v),levels); stage('text', .3); try { await pack(v, me.procs); } catch (e) { log('thumbnails: ' + e.message); } save('video', v); stage('library', 1); }
    if (me.cancelled) throw new Error('stopped'); stage('library', 1); job.stages.library.t1 = Date.now(); job.status = 'done';
  } catch (e) { job.status = me.cancelled ? 'cancelled' : 'failed'; job.error = me.cancelled ? null : e.message.slice(0, 600); if (job.type === 'make' && v && !db.videos.includes(v)) { fs.rmSync(vdir(v.id), { recursive: true, force: true }); delete job.draft; job.video = null; if (!me.cancelled && !job.again) { job.again = true; job.status = 'queued'; job.log.push('Failed: ' + job.error.slice(0, 200) + ' Trying once more with a new idea.'); job.stages = {}; job.stage = null; } } else if (v) fs.rmSync(path.join(vdir(v.id), 'edit.tmp.mp4'), { force: true }); }
  if (job.status !== 'queued') job.ended = Date.now(); save('job', job); cur = null; if (job.status === 'done' && job.auto) await onAuto(v); setTimeout(tick, 300);
}
async function assetsFor(v, c) { const { probe } = await import('./media.mjs'); return probe(fileOf(v)); }
export async function finish(v,c,generated=false,auto=false) {
  c.stage('check');
  const dir=vdir(v.id), source=path.join(dir,'source.mp4');
  let file=source, levels=generated ? await master(source,c) : undefined;
  if (auto && v.recipe?.type!=='study') {
    const events=path.join(dir,'source.events.json');
    const info=await probe(source);
    const data=fs.existsSync(events)?JSON.parse(fs.readFileSync(events)):null;
    const cut=await pace(v,source,info,c,Array.isArray(data?.events)?data.events:[]);
    if (cut) { file=cut.file; levels=cut.levels; v.source=info; }
  }
  const m=await assets(v.id,file,{procs:c.procs});
  Object.assign(v,m);
  if (!v.edited) v.source=m;
  v.kind=v.h>v.w && v.dur<=180?'short':'long';
  v.check=await quality(file,levels);
  if(generated) v.check.warnings.push(...storyWarnings(v));
  if(v.pacingWarning) v.check.warnings.push(v.pacingWarning);
  const s=similar(v,db.videos);
  v.check.similar=s;
  if(s.s>=.6) v.check.warnings.push(`very close to "${s.title}"`);
  c.stage('text',.5);
  v.text=write(v,db.videos);
  c.stage('text',.6);
  try { await pack(v,c.procs); }
  catch(e) { c.log('thumbnails: '+e.message); if(auto) v.check.warnings.push('Cover generation failed'); }
  c.stage('text',1);
}

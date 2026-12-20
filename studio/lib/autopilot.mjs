import { dailyTick, dailyStatus } from './daily.mjs';
import { learn } from './feedback.mjs';
// Autopilot: keeps making different videos by itself, approves clean ones, gives them a time in the plan. Local generation with optional YouTube feedback.
import { db, save } from './store.mjs'; import { ENGINES } from './engines.mjs'; import { add, setAuto } from './queue.mjs'; import { call } from './actions.mjs'; import * as yt from './youtube.mjs'; import { autoCandidates } from '../ui/posting.js'; import { scores, weight, retired } from './growth.mjs';
const today = () => { const d = new Date(); d.setHours(0, 0, 0, 0); return +d; }, all = () => Object.values(ENGINES).filter((e) => !e.hidden);
export const status = () => { const A = db.settings.autopilot, made = db.jobs.filter((j) => j.auto && j.created >= today() && !['failed', 'cancelled'].includes(j.status)).length; const daily=dailyStatus();
  if(daily.on) return {...A,daily,perDay:5,made:daily.rows.filter(x=>x.state==='Uploaded').length,next:daily.pause||'Daily 5'};
  return { ...A, daily, made, next: A.on ? (made >= A.perDay ? 'Done for today' : full() ? 'The plan is full for a week. It waits.' : 'Working') : 'Off' }; };
// enough videos for seven days: more would only pile up
export const full = () => { const A = db.settings.autopilot, w = db.videos.filter((v) => v.auto && ['new', 'ready', 'planned'].includes(v.status)); return w.filter((v) => v.kind === 'short').length >= A.perDay * 7 && w.filter((v) => v.kind === 'long').length >= A.longPerWeek; };
// good types more often, bad ones never, not the same one twice in a row, new ones get a fair try
export function choose() {
  const A = db.settings.autopilot, sc = scores(), wk = Date.now() - 7 * 864e5, isLong = (j) => j.opts?.kind === 'long' || ENGINES[j.engine]?.kinds?.length === 1 && ENGINES[j.engine].kinds[0] === 'long', longs = db.jobs.filter((j) => j.auto && isLong(j) && j.created > wk && j.status !== 'failed').length, shortsFull = db.videos.filter((v) => v.auto && v.kind === 'short' && ['new', 'ready', 'planned'].includes(v.status)).length >= A.perDay * 7;
  const long = longs < A.longPerWeek && (shortsFull || Math.random() < A.longPerWeek / 7 / Math.max(1, A.perDay) * 1.6), kind = long ? 'long' : 'short', last = [...db.jobs].reverse().filter((j) => j.type === 'make').map((j) => j.engine), T = all().filter((e) => e.kinds.includes(kind) && (A.types.length ? A.types.includes(e.id) : !retired(e.id))); if (!T.length) return null;
  const w = T.map((e) => { const i = last.indexOf(e.id); return weight(e.id, kind, sc) * (i < 0 ? 1.4 : i < 2 ? .02 : Math.min(1.3, .25 + i * .09)) * (long && e.id === 'tower' ? 4 : 1); }); let r = Math.random() * w.reduce((a, b) => a + b, 0), k = 0; while (k < w.length - 1 && (r -= w[k]) > 0) k++;
  return { engine: T[k].id, opts: long && T[k].kinds.includes('short') ? { kind: 'long' } : {} };
}
let sending = false;
export async function postPlanned() {
  const A = db.settings.autopilot;
  if (db.settings.daily?.on || !A.on || !A.post || sending || !yt.status().connected) return;
  const v = autoCandidates(db.videos.filter(v=>!v.daily))[0]; if (!v) return;
  sending = true;
  try { await call('post', {ids:[v.id]}); }
  catch (e) { console.error('Autopilot posting:', e.message); }
  finally { sending = false; }
}
export function pulse() {
  void learn().catch(()=>console.warn('Channel feedback unavailable. Keeping existing scores.'));
  if(db.settings.daily?.on) {
    void dailyTick(call).catch(e=>console.warn('Daily 5:', e.message));
    return;
  }
  void postPlanned(); const A = db.settings.autopilot; if (!A.on || db.jobs.some((j) => ['queued', 'waiting', 'running'].includes(j.status))) return; const s = status(), bad = db.jobs.filter((j) => j.auto && j.status === 'failed' && j.created >= today()).length; if (s.made >= A.perDay || bad >= 5 || full()) return; const c = choose(); if (c) add({ type: 'make', ...c, auto: true }); }
setAuto(async (v) => {
  if(v?.daily || db.settings.daily?.on) {setTimeout(pulse,500);return;}
  const A = db.settings.autopilot; if (A.on && A.approve && v && !v.check?.warnings?.length) { await call('approve', { ids: [v.id] }); await call('plan_auto', {ids:[v.id]}); } setTimeout(pulse, 500); });
setInterval(pulse, 60000).unref();

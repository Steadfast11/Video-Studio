import { fileURLToPath } from 'node:url';
// Everything that helps a finished video get clicks and watch time: 3 titles, 3 thumbnails, chapters, a question for the comments, hashtags, its series, and the way from a Short to the long video.
// No AI. Every word comes from what is really in the video.
import fs from 'node:fs'; import path from 'node:path'; import { db, vdir } from './store.mjs'; import { run } from './media.mjs'; import { BY } from '../../domino/lab/types.mjs';
const PY = process.env.STUDIO_PYTHON || (process.platform === 'win32' ? 'python' : ['/Library/Frameworks/Python.framework/Versions/3.12/bin/python3'].find((f) => fs.existsSync(f)) || 'python3'), HERE = path.dirname(fileURLToPath(import.meta.url)), mm = (s) => (s >= 3600 ? Math.floor(s / 3600) + ':' + String(Math.floor(s / 60) % 60).padStart(2, '0') : Math.floor(s / 60)) + ':' + String(Math.floor(s % 60)).padStart(2, '0'), num = (x) => Number(x).toLocaleString('en-US'), up = (s) => String(s).toUpperCase();
const last = (a) => a?.[a.length - 1];
// words on the thumbnail (max 3-4 words), the question, the series
const W = {
  tower: (r, f) => ({ t: [`${r.cast.length} → 1`, 'WHO IS LEFT?', `FLOOR ${r.floors.length}`], q: `Which ${one(r)} did you pick, and on which floor did it go?`, s: 'The Tower' }),
  survive: (r, f) => ({ t: [`${r.cast.length} → 1`, 'ONLY ONE', 'WHO IS LEFT?'], q: `Which ${one(r)} should go into the next machine?`, s: 'Only One Survives' }),
  bend: (r, f) => ({ t: [f.kg ? `${f.kg} KG` : 'IT BREAKS', 'WHICH ONE?', 'STRONGEST'], q: 'Which material should I test next?', s: 'What Breaks First' }),
  quake: (r, f) => ({ t: ['EARTHQUAKE', 'LAST ONE UP', `${r.ids?.length || 3} TOWERS`], q: 'Which tower did you bet on?', s: 'What Breaks First' }),
  stack: (r, f) => ({ t: [`${f.count ?? r.record} HIGH`, f.beat ? 'NEW RECORD' : 'SO CLOSE', 'ONE MORE?'], q: `The record is ${Math.max(f.count || 0, r.record)} now. What should I stack next?`, s: 'Record Attempts' }),
  fill: (r, f) => ({ t: ['HOW MANY?', 'A, B OR C?', 'YOUR GUESS?'], q: 'What was your guess before the end? A, B or C?', s: 'Guess the Number' }),
  wheels: (r, f) => ({ t: ['SQUARE WINS?', 'WHICH SHAPE?', 'ROUND 1'], q: 'Which shape surprised you?', s: 'Strange Races' }),
  dam: (r, f) => ({ t: [f.held ? `${num(f.held)} BALLS` : 'IT BURSTS', 'TOO MANY', 'HOW MANY?'], q: 'How close was your guess?', s: 'What Breaks First' }),
  lines: (r, f) => ({ t: ['WHICH IS FASTER?', 'UP OR DOWN?', 'SAME SPEED?'], q: 'How many rounds did you get right?', s: 'Guess the Number' }),
  giant: (r, f) => ({ t: [`${last(r.sizes)} METERS`, 'CITY VS BALL', `${r.sizes?.[0]} M → ${last(r.sizes)} M`], q: 'How big should the next ball be?', s: 'Real Scale' }),
  scale: (r, f) => ({ t: ['REAL SIZE', 'HOW SMALL ARE YOU?', 'NEXT TO YOU'], q: 'Which size surprised you most?', s: 'Real Scale' }),
  domino: (r, f, v) => ({ t: [`${r.ids.length} DOMINOES`, 'TINY → GIANT', 'LAST ONE FALLS?'], q: 'What should the last domino be next time?', s: 'Domino Chains' }),
  plate: (r) => ({ t: [`1 → ${r.max}`, `${r.max} PIECES`, 'LISTEN'], q: 'Which drop sounded best?', s: 'Satisfying Sounds' }),
  floors: (r) => ({ t: ['46 FLOORS', 'HOW FAR?', 'BREAKS ALL?'], q: 'What should fall next?', s: 'What Breaks First' }), wall: () => ({ t: ['LAST SHOT', '1,000 KG?', 'WILL IT HOLD?'], q: 'What should I shoot at the wall next?', s: 'What Breaks First' }),
  race: (r, f) => ({ t: ['PICK A COLOR', 'WHO WINS?', 'FINISH LINE'], q: 'Which color did you pick?', s: 'Strange Races' }), arena: () => ({ t: ['LAST ONE', 'OUT!', 'WHO STAYS?'], q: 'Who did you bet on?', s: 'Only One Survives' }),
  double: () => ({ t: ['1 → 1,000', 'X2 X2 X2', 'TOO MANY'], q: 'When did you lose count?', s: 'It Gets Out of Control' }), merge: (r) => ({ t: [String(r.goal), 'SO CLOSE', '2 + 2 + 2'], q: 'What number should be the next goal?', s: 'It Gets Out of Control' }),
  cut: () => ({ t: ['SLICE', 'WHAT IS INSIDE?', 'SO SOFT'], q: 'What should be inside the next cube?', s: 'Satisfying Sounds' }), field: () => ({ t: ['11,000 DOMINOES', 'WHAT IS IT?', 'ONE PUSH'], q: 'When did you see the picture?', s: 'Domino Chains' }),
  compile: (r, f, v) => ({ t: [`${Math.round(v.dur / 60)} MINUTES`, `${r.parts?.length || ''} VIDEOS`, 'DO NOT STOP'], q: 'Which part was the best?', s: 'Long Videos' }) };
const ONE = { states: 'state', countries: 'country', months: 'birth month', zodiac: 'zodiac sign', letters: 'first letter', ages: 'age', colors: 'color' }, one = (r) => ONE[r.castId] || 'one';
export const words = (v) => {
 if(v.recipe?.type==='study'){
  const {steps,parts}=v.recipe, title=parts[0].title;
  return {t:parts.length>1?[parts.length+' TESTS','3D PHYSICS',title]:[title,steps[0].label,steps.at(-1).label],q:'Which result surprised you?',s:'Physics Studio'};
 }
 const f = v.facts || {}; try { return (W[v.engine] || (() => ({ t: ['WATCH THIS', 'WAIT FOR IT', 'HOW?'], q: 'What should I try next?', s: 'Simulations' })))(v.recipe, f, v); } catch { return { t: ['WATCH THIS', 'WAIT FOR IT', 'HOW?'], q: 'What should I try next?', s: 'Simulations' }; } };
export function chapters(v) {   // YouTube needs 3 or more, the first at 0:00, each 10 s or longer
  const c = (v.recipe?.parts || []).map((p) => ({ t: p.at, n: p.title })).concat(v.facts?.chapters || []), o = []; for (const x of c) { const p = o[o.length - 1]; if (p && x.t - p.t < 10) continue; o.push({ t: o.length ? x.t : 0, n: x.n }); } if (o.length && v.dur - o[o.length - 1].t < 10) o.pop(); return v.edited || o.length < 3 ? [] : o;
}
// three titles that differ in kind (number, question, statement), the chosen one first
export function three(v) { const k = (s) => (/\?$/.test(s) ? 'q' : /\d/.test(s) ? 'n' : 's'), A = [v.text.title, ...(v.text.alts || [])], o = [A[0]]; for (const want of ['n', 'q', 's', 'n', 'q', 's']) { if (o.length > 2) break; if (o.some((x) => k(x) === want)) continue; const c = A.find((x) => !o.includes(x) && k(x) === want); if (c) o.push(c); } for (const x of A) if (o.length < 3 && !o.includes(x)) o.push(x); return o.slice(0, 3); }
const SEC = (v) => `\n\nChapters\n${chapters(v).map((c, i) => `${mm(c.t)} ${v.facts?.chapters && v.engine === 'tower' ? `${i + 1}. ` : ''}${c.n}`).join('\n')}`;
export function describe(v) {   // text.desc without the parts below + the parts; safe to call again
  const w = words(v), base = v.text.desc.split('\n\n— — —')[0], ch = chapters(v), lng = db.videos.filter((x) => x.kind === 'long' && x.status === 'posted' && x.engine===v.engine && x.yt?.privacy==='public' && x.yt?.url && x.id !== v.id).sort((a, b) => (b.engine === 'tower') - (a.engine === 'tower') || b.yt.at - a.yt.at)[0];
  const add = [ch.length ? SEC(v).trim() : '', v.kind === 'short' && lng ? `Full episode: ${lng.yt.url}` : '', w.q].filter(Boolean).join('\n\n'); const tail = base.match(/\n\n(#\S+(?: #\S+)*)\s*$/), body = tail ? base.slice(0, tail.index) : base; return `${body}\n\n— — —\n${add}${tail ? '\n\n' + tail[1] : ''}`.slice(0, 4990);
}
export async function pack(v, procs) {   // called when a video is finished, and when its text or picture changes
  const w = words(v), d = vdir(v.id), long = v.kind === 'long'; v.text.titles = three(v); v.text.question = w.q; v.text.series = w.s; v.text.desc = describe(v);
  const st = path.join(d, 'stills'), list = fs.existsSync(st) ? (v.facts?.stills || []).filter((s) => fs.existsSync(path.join(st, s.f))).map((s) => ({ ...s, f: path.join(st, s.f) })) : [], job = { out: d, video: path.join(d, v.edited ? 'edited.mp4' : 'source.mp4'), dur: v.dur, tall: !long, stills: v.edited && v.kind !== (v.source?.h > v.source?.w ? 'short' : 'long') ? [] : list, words: w.t, marks: (v.facts?.marks || []).filter((m) => !v.edited && m.t < v.dur) };
  const o = await run(PY, [path.join(HERE, 'thumbs.py')], { procs, capture: true, env: { JOB: JSON.stringify(job) } }); v.thumbs = JSON.parse(String(o).trim().split('\n').pop()); v.thumb = 0; fs.copyFileSync(path.join(d, 'thumb-a.jpg'), path.join(d, 'thumb.jpg')); v.rev = (v.rev || 0) + 1; return v.thumbs;
}
// ---------- what works ----------
// YouTube numbers in, one score per type out. 0 = like the channel average, +1 = twice as good. Few videos = little trust.
export function scores() {
  const P = db.videos.filter((v) => v.stats?.views != null && Date.now() - (v.yt?.at || 0) > 2 * 864e5), med = (L) => { L = L.filter((x) => x > 0).sort((a, b) => a - b); return L.length ? L[L.length >> 1] : 0; }, out = {};
  for (const kind of ['short', 'long']) { const K = P.filter((v) => v.kind === kind); if (!K.length) continue; const exposure = v => (1+v.stats.views)*48/(v.stats.ageHours||48), mv = med(K.map(exposure)), mw = med(K.map((v) => v.stats.pct)), mc = med(K.map((v) => v.stats.ctr));
    for (const e of new Set(K.map((v) => v.engine))) { const L = K.filter((v) => v.engine === e), s = L.map((v) => { const lg = (a, b) => (a > 0 && b > 0 ? Math.max(-2, Math.min(2, Math.log2(a / b))) : 0); return lg(exposure(v), mv) * .45 + lg(v.stats.pct, mw) * 1.1 + lg(v.stats.ctr, mc) * .5; }), m = s.reduce((a, b) => a + b, 0) / (L.length + 2); out[e + ':' + kind] = { engine: e, kind, n: L.length, score: +m.toFixed(2), views: Math.round(L.reduce((a, v) => a + v.stats.views, 0) / L.length), pct: +(L.reduce((a, v) => a + (v.stats.pct || 0), 0) / L.length).toFixed(1), ctr: +(L.reduce((a, v) => a + (v.stats.ctr || 0), 0) / L.length).toFixed(1) }; } }
  return out;
}
export const resting = (sc = scores()) => Object.values(sc).filter((x) => x.n >= 5 && x.score <= -.6);   // five tries and clearly worse: autopilot stops making it
export function weight(engine, kind, sc = scores()) { const x = sc[engine + ':' + kind]; return x ? (x.n >= 5 && x.score <= -.6 ? .07 : 2 ** (x.score * 1.6) + .35 / Math.sqrt(x.n)) : 1.2; }   // new types get a fair chance
// ---------- when ----------
const ET = { short: ['18:00', '12:00', '21:00', '15:00', '09:00', '19:30', '13:30', '22:30'], long: ['15:00', '19:00', '11:00'] };
export const bestTimes = (kind, n) => ET[kind].slice(0, Math.max(1, Math.min(n, ET[kind].length))).sort();
export function eastern(day, hm) {   // the moment when it is hm in New York on that day; summer time included
  const [h, m] = hm.split(':').map(Number), g = Date.UTC(day.getFullYear(), day.getMonth(), day.getDate(), h, m), p = Object.fromEntries(new Intl.DateTimeFormat('en-US', { timeZone: 'America/New_York', hourCycle: 'h23', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric' }).formatToParts(g).map((x) => [x.type, +x.value])); return g + (g - Date.UTC(p.year, p.month - 1, p.day, p.hour, p.minute));
}
export const retired = (id) => BY[id]?.retired || null;

// Plate ASMR auto-generator v2 ("smart"): random RULES, not just colours.
// Per video it invents: base shape + finish, a material program across rounds (gold/glass/jelly/mercury...),
// the red bet piece, the finale (tape-rewind loop or hold), speed, plate size.
// It dry-runs the physics first and throws away seeds that make a bad video, avoids repeating recent setups,
// renders deterministic frames + offline sound to MP4, and writes a title/description/tags file. No AI.
// Usage: node generate.mjs --count 3   [--max 1024] [--shape torus] [--program escalate]
import puppeteer from 'puppeteer-core';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > 0 ? process.argv[i + 1] : d; };
const COUNT = parseInt(arg('count', '1'), 10);
const PAGE = path.resolve(arg('page', path.join(HERE, '..', 'web', 'plate-asmr.html')));
const OUT = path.resolve(arg('out', path.join(HERE, '..', 'videos')));
const FFMPEG = arg('ffmpeg', process.env.FFMPEG || (fs.existsSync('/opt/homebrew/bin/ffmpeg') ? '/opt/homebrew/bin/ffmpeg' : 'ffmpeg'));
const CHROME = arg('chrome', process.env.CHROME || (fs.existsSync('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome') ? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' : '/usr/bin/google-chrome'));
const PY = process.env.STUDIO_PYTHON || (process.platform === 'win32' ? 'python' : ['/Library/Frameworks/Python.framework/Versions/3.12/bin/python3'].find((f) => fs.existsSync(f)) || 'python3');
const FPS = 30, TAIL = 0.4, MAXLEN = 120, TRIES = 4;
const HIST = path.join(OUT, 'history.json');

const R = Math.random;
const pick = (a) => a[Math.floor(R() * a.length)];
const rr = (a, b, d = 3) => +(a + R() * (b - a)).toFixed(d);
const shuffle = (a) => a.map((v) => [R(), v]).sort((x, y) => x[0] - y[0]).map((x) => x[1]);

const SHAPES = { sphere: 'sphere', torus: 'donut', cube: 'cube', cone: 'cone' };
const BASES = [
  { name: 'chrome', baseColor: '#f2f2f4', baseRough: 0.05 },
  { name: 'gold', baseColor: '#dca43c', baseRough: 0.12 },
  { name: 'black steel', baseColor: '#1b1b1e', baseRough: 0.3 },
  { name: 'dark steel', baseColor: '#5a5d63', baseRough: 0.22 },
  { name: 'copper', baseColor: '#c8744a', baseRough: 0.15 },
];
const METALS = ['gold', 'silver', 'copper', 'rosegold'];
const SPECIAL = ['glass', 'jelly', 'mercury'];
const JELLY = ['#ff3d6e', '#3dd6ff', '#7cff4f', '#b45cff', '#ffb43d'];
const NAME = { gold: 'gold', silver: 'silver', copper: 'copper', rosegold: 'rose gold', glass: 'glass', jelly: 'jelly', mercury: 'liquid metal' };

// material programs: how the plate's material changes from round to round
const PROGRAMS = {
  pure:      (n) => { const m = pick([...METALS, 'mercury', 'glass']); return Array(n).fill(m); },
  escalate:  (n) => { const a = pick(METALS), b = pick(['glass', 'mercury']); return Array.from({ length: n }, (_, i) => (i < n * 0.5 ? a : i < n - 2 ? b : 'jelly')); },
  cycle:     (n) => { const set = shuffle([...METALS, ...SPECIAL]).slice(0, 3); return Array.from({ length: n }, (_, i) => set[i % 3]); },
  chaos:     (n) => Array.from({ length: n }, () => pick([...METALS, ...SPECIAL])),
  transmute: (n) => { const set = shuffle(METALS); return Array.from({ length: n }, (_, i) => set[Math.floor(i / Math.ceil(n / 4)) % 4]); },
  meltdown:  (n) => { const a = pick(METALS); return Array.from({ length: n }, (_, i) => (i < n - 3 ? a : 'mercury')); },
};

function randomRules(hist) {
  const recent = hist.slice(-4);
  let r, tries = 0;
  do {
    const max = parseInt(arg('max', pick(['512', '1024'])), 10);
    const rounds = Math.round(Math.log2(max)) + 1;
    const program = arg('program', pick(Object.keys(PROGRAMS)));
    r = {
      shape: arg('shape', pick(Object.keys(SHAPES))), program, base: pick(BASES),
      mats: PROGRAMS[program](rounds), jellyColor: pick(JELLY),
      bet: R() < 0.6 ? 1 : 0, finale: R() < 0.7 ? 'rewind' : 'hold', cold: 1,
      max, slow: rr(0.5, 0.7, 2), plate: rr(1.8, 2.3, 2), size: rr(0.55, 0.68, 2),
      offset: rr(0.02, 0.10), tilt: rr(0, 10, 1), camDir: R() < 0.5 ? -1 : 1, camH: rr(4.1, 5.1, 2),
    };
    tries++;
  } while (tries < 50 && recent.some((h) => h.shape === r.shape && (h.program === r.program || h.base === r.base.name)));
  return r;
}

const params = (r, seed) => ({
  auto: 1, seed, shape: r.shape, baseColor: r.base.baseColor, baseRough: r.base.baseRough, mats: r.mats.join(','),
  jellyColor: r.jellyColor, bet: r.bet, finale: r.finale, cold: r.cold, max: r.max, slow: r.slow, plate: r.plate,
  size: r.size, offset: r.offset, tilt: r.tilt, camDir: r.camDir, camH: r.camH, gap: 0.17, hold: 0.88, finalHold: 1.65,
});

// titles/descriptions from templates (no AI): built from what actually happens in this video
function metadata(r) {
  const shape = SHAPES[r.shape], base = r.base.name;
  const uniq = [...new Set(r.mats)].map((m) => NAME[m]);
  const first = NAME[r.mats[0]], last = NAME[r.mats[r.mats.length - 1]];
  const titles = [
    `1 to ${r.max} pieces of ${first} vs a ${base} ${shape}`,
    `I cut a ${first} plate into ${r.max} pieces and dropped it on a ${shape}`,
    uniq.length > 1 ? `${uniq.slice(0, 3).join(' → ')}: ${r.max} pieces on a ${base} ${shape}` : `${r.max} ${first} pieces melt over a ${shape}`,
    `Every drop doubles the pieces… until ${r.max}`,
    r.bet ? `Watch the red piece 🔴 (${r.max} pieces vs ${shape})` : `What ${r.max} ${last} pieces do to a ${shape}`,
  ];
  const title = pick(titles).slice(0, 95) + ' #satisfying';
  const desc = [
    `A ${first} plate falls on a ${base} ${shape}. Every round it comes back cut into twice as many pieces, from 1 to ${r.max}.`,
    uniq.length > 1 ? `Materials this time: ${uniq.join(', ')}.` : '',
    r.bet ? 'One piece is always red. Follow it.' : '',
    r.finale === 'rewind' ? 'At the end everything rewinds, so it loops.' : '',
    '', 'Real-time physics simulation. Every sound is a real recorded impact (CC0 recordings from Freesound).',
    '', '#satisfying #asmr #physics #oddlysatisfying #simulation #shorts',
  ].filter((x, i, a) => x !== '' || a[i - 1] !== '').join('\n');
  return { title, desc, tags: ['satisfying', 'asmr', 'physics simulation', 'oddly satisfying', shape, ...uniq, `${r.max} pieces`] };
}

function run(cmd, args, input) {
  return new Promise((res, rej) => {
    const p = spawn(cmd, args, { stdio: [input ? 'pipe' : 'ignore', 'ignore', 'pipe'] });
    let err = ''; p.stderr.on('data', (d) => { err = (err + d).slice(-3000); });
    p.on('error', rej); p.on('close', (c) => (c === 0 ? res() : rej(new Error(cmd + ' failed: ' + err))));
    if (input) input(p.stdin);
  });
}

async function open(browser, prm) {
  const page = await browser.newPage();
  page.on('pageerror', (e) => console.log('  page error:', e.message));
  const q = new URLSearchParams(Object.fromEntries(Object.entries(prm).map(([k, v]) => [k, String(v)])));
  await page.goto(pathToFileURL(PAGE).href + '?' + q, { waitUntil: 'load' });
  await page.waitForFunction('window.__ready && window.__autoReady', { timeout: 60000 });
  return page;
}

async function makeOne(browser, r, idx) {
  // 1) dry-run seeds until the physics makes a good video (sheet ends on the shape, no round misses it)
  let seed, best = -Infinity;
  for (let t=1;t<=TRIES;t++) {
    const candidate = Math.floor(R()*1e6);
    const preview = await open(browser,params(r,candidate));
    try {
      const sim = await preview.evaluate(()=>window.__simulate());
      const q = sim.quality;
      if (!q || q.missed!==0 || q.onBase<.35 || sim.seconds>=MAXLEN) continue;
      const score = q.onBase - .01*Math.abs(sim.seconds-21);
      if (score>best) { seed=candidate; best=score; }
    } finally { await preview.close(); }
  }
  if (seed==null) throw Error('No clean plate impact sequence. Try a new recipe.');
  const page = await open(browser,params(r,seed));
  // 2) render
  const stamp = new Date().toISOString().slice(0, 16).replace(/[-:]/g, '').replace('T', '-');
  const base = `plate_${r.shape}_${r.program}_${stamp}_${seed}`;
  const tmpV = path.join(OUT, `.${base}.video.mp4`), tmpA = path.join(OUT, `.${base}.wav`), mp4 = path.join(OUT, base + '.mp4');
  const t0 = Date.now();
  let frames = 0, endT = null;
  await run(FFMPEG, ['-y', '-loglevel', 'error', '-f', 'image2pipe', '-framerate', String(FPS), '-c:v', 'mjpeg', '-i', '-',
    '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', tmpV], async (stdin) => {
    try {
      for (;;) {
        const t = frames / FPS;
        const url = await page.evaluate((t) => window.__frame(t), t);
        const jpg = Buffer.from(url.slice(url.indexOf(',') + 1), 'base64'); if (process.env.PREVIEW && frames % 30 === 0) try { fs.writeFileSync(process.env.PREVIEW + '.tmp', jpg); fs.renameSync(process.env.PREVIEW + '.tmp', process.env.PREVIEW); if (frames % (FPS * 2) === 0) { const d = path.join(path.dirname(process.env.PREVIEW), 'reel'); fs.mkdirSync(d, { recursive: true }); fs.writeFileSync(path.join(d, String(frames / FPS / 2 + 1).padStart(4, '0') + '.jpg'), jpg); } } catch {}   // the panel shows this
        if (!stdin.write(jpg)) await new Promise((res) => stdin.once('drain', res));
        frames++;
        const st = await page.evaluate(() => window.__state());
        if (st.finished && endT === null) endT = t + TAIL;
        if ((endT !== null && t >= endT) || t > MAXLEN) break;
        if (frames % 90 === 0) process.stdout.write(`  [${idx}] ${t.toFixed(0)} s video, ${((Date.now() - t0) / 1000).toFixed(0)} s elapsed, ${frames} frames\r`);
      }
    } finally { stdin.end(); }
  });
  const dur = frames / FPS;
  const quality = (await page.evaluate(() => window.__state())).quality;
  fs.writeFileSync(tmpA, Buffer.from(await page.evaluate((d) => window.__audio(d), dur), 'base64'));
  await page.close();
  const tmpB = tmpA.replace('.wav', '.f.wav'); await run(PY, [path.join(HERE, '../../domino/sound.py'), tmpA, tmpB]);   // room, air, loudness, no dead silence
  await run(FFMPEG, ['-y', '-loglevel', 'error', '-i', tmpV, '-i', tmpB, '-map', '0:v', '-map', '1:a', '-c:v', 'copy',
    '-ar', '48000', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-movflags', '+faststart', mp4]);
  for (const f of [tmpV, tmpA, tmpB]) { try { fs.unlinkSync(f); } catch {} }
  const meta = metadata(r);
  fs.writeFileSync(path.join(OUT, base + '.txt'), `TITLE:\n${meta.title}\n\nDESCRIPTION:\n${meta.desc}\n\nTAGS:\n${meta.tags.join(', ')}\n`);
  const info = { trials:TRIES, file: base + '.mp4', ...params(r, seed), program: r.program, base: r.base.name, seconds: +dur.toFixed(2), quality, renderSeconds: Math.round((Date.now() - t0) / 1000), title: meta.title };
  fs.writeFileSync(path.join(OUT, base + '.json'), JSON.stringify(info, null, 2));
  const csv = path.join(OUT, 'catalog.csv');
  if (!fs.existsSync(csv)) fs.writeFileSync(csv, 'file,shape,program,base,materials,bet,finale,max,seconds,title\n');
  fs.appendFileSync(csv, [info.file, r.shape, r.program, r.base.name, r.mats.join('|'), r.bet, r.finale, r.max, info.seconds, JSON.stringify(meta.title)].join(',') + '\n');
  return { mp4, dur, secs: (Date.now() - t0) / 1000, title: meta.title };
}

fs.mkdirSync(OUT, { recursive: true });
let hist = []; try { hist = JSON.parse(fs.readFileSync(HIST, 'utf8')); } catch {}
const browser = await puppeteer.launch({
  executablePath: CHROME, headless: 'new', defaultViewport: { width: 540, height: 960, deviceScaleFactor: 1 },
  args: process.platform === 'darwin'
    ? ['--use-angle=metal', '--ignore-gpu-blocklist', '--enable-gpu', '--allow-file-access-from-files']
    : process.platform === 'win32' ? ['--use-angle=d3d11','--enable-gpu','--allow-file-access-from-files'] : ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--no-sandbox', '--allow-file-access-from-files'],
  protocolTimeout: 600000,
});
let ok = 0;
for (let i = 1; i <= COUNT; i++) {
  const r = randomRules(hist);
  console.log(`\n[${i}/${COUNT}] ${r.shape} (${r.base.name}), program "${r.program}": ${r.mats.join(' ')}, bet ${r.bet}, finale ${r.finale}`);
  try {
    const res = await makeOne(browser, r, i);
    console.log(`  done: ${path.basename(res.mp4)}  (${res.dur.toFixed(1)} s video, rendered in ${res.secs.toFixed(0)} s)\n  title: ${res.title}`);
    hist.push({ shape: r.shape, program: r.program, base: r.base.name, at: new Date().toISOString() });
    fs.writeFileSync(HIST, JSON.stringify(hist.slice(-200), null, 1)); ok++;
  } catch (e) { console.log('  FAILED:', e.message); }
}
await browser.close();
console.log(`\nFinished: ${ok}/${COUNT} videos in ${OUT}`);

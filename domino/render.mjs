// node render.mjs --out DIR --name NAME [--size 1920x1080] [--fps 60] [--chain recipe.json]
// Godot draws -> ffmpeg packs -> python mixes. Finished steps are kept in DIR/work, so after a crash the same command goes on from there.
// While it draws, DIR/preview.jpg is renewed twice a second for the panel. Clean pictures for thumbnails end up in DIR/stills.
import { spawn } from 'node:child_process'; import net from 'node:net'; import fs from 'node:fs'; import path from 'node:path'; import os from 'node:os'; import { fileURLToPath } from 'node:url';
const H = path.dirname(fileURLToPath(import.meta.url)), arg = (k, d) => { const i = process.argv.indexOf('--' + k); return i > 0 ? process.argv[i + 1] : d; }, first = (...L) => L.find((f) => fs.existsSync(f)) || L.at(-1);
const GODOT = process.env.GODOT || first('/Applications/Godot.app/Contents/MacOS/Godot', '/opt/homebrew/bin/godot', 'godot'), FF = process.env.FFMPEG || first('/opt/homebrew/bin/ffmpeg', '/usr/bin/ffmpeg', 'ffmpeg'), PY = process.env.STUDIO_PYTHON || (process.platform === 'win32' ? 'python' : first('/Library/Frameworks/Python.framework/Versions/3.12/bin/python3', 'python3'));
const out = path.resolve(arg('out')), name = arg('name'), size = arg('size', '1920x1080'), fps = arg('fps', '60'), work = path.join(out, 'work'), vid = path.join(work, 'v.mp4'), ev = path.join(work, 'events.json'), ok1 = path.join(work, 'picture.done'), prev = path.join(out, 'preview.jpg');
const kids = new Set(), log = (o) => console.log('@' + JSON.stringify(o)); for (const s of ['SIGTERM', 'SIGINT']) process.on(s, () => { for (const k of kids) k.kill(); fs.rmSync(work, { recursive: true, force: true }); fs.rmSync(prev, { force: true }); process.exit(1); });
const run = (c, a, env = {}, on, born) => new Promise((ok, no) => { const p = spawn(c, a, { env: { ...process.env, ...env }, cwd: H }); kids.add(p);
  if (lab && p.pid && process.platform==='darwin') {
    const timer=setInterval(()=>{
      const ps=spawn('/bin/ps',['-o','rss=','-p',String(p.pid)]);
      ps.on('error',()=>{});
      ps.stdout.on('data',d=>{const rss=Number(String(d).trim());if(rss>0)console.log((rss*1024)+' maximum resident set size');});
    },2000);
    p.once('close',()=>clearInterval(timer));
  }
   born && born(p); let e = ''; const f = (d) => { e = (e + d).slice(-3000); on && on(String(d)); }; p.stdout.on('data', f); p.stderr.on('data', f); p.on('error', no); p.on('close', (x) => { kids.delete(p); x === 0 ? ok() : no(new Error(path.basename(c) + ': ' + e)); }); });
async function picture(chain) {
  fs.rmSync(work, { recursive: true, force: true }); fs.mkdirSync(work, { recursive: true }); let feed; const srv = net.createServer((s) => { srv.close(); s.on('error', () => {}); feed(s); }); await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
  const env = { OUT: work, FPS: fps, SIZE: size, PIPE: String(srv.address().port) }; if (chain) env.CHAIN = path.resolve(chain); let beat = Date.now(), tail = '', started = false, done = 0; const reel = path.join(out, 'reel'); fs.rmSync(reel, { recursive: true, force: true }); fs.mkdirSync(reel, { recursive: true }); const [w, h] = size.split('x').map(Number);
  const pack = process.platform === 'darwin' ? ['-c:v', 'h264_videotoolbox', '-q:v', '58', '-maxrate', '16M', '-bufsize', '32M', '-profile:v', 'high', '-g', '120'] : ['-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20', '-maxrate', '16M', '-bufsize', '32M'];
  const enc = run(FF, ['-y', '-v', 'error', '-f', 'mjpeg', '-framerate', fps, '-i', '-', '-filter_complex', `[0:v]scale=in_range=pc:out_range=tv,format=yuv420p,split=3[a][b][c];[b]fps=1,scale=${w > h ? 640 : 360}:-2[p];[c]fps=1/2,scale=-2:120[r]`, '-map', '[a]', ...pack, '-pix_fmt', 'yuv420p', '-color_range', 'tv', vid, '-map', '[p]', '-f', 'image2', '-update', '1', '-atomic_writing', '1', '-q:v', '5', prev, '-map', '[r]', '-q:v', '6', path.join(reel, '%04d.jpg'), '-progress', 'pipe:1', '-stats_period', '1'], {}, (d) => { const m = [...d.matchAll(/^frame=\s*(\d+)/gm)].pop(); if (m && +m[1]) log({ stage: 'render', p: done, f: +m[1] }); }, (p) => { p.stdin.on('error', () => {}); feed = (s) => s.pipe(p.stdin); });
  const god = run(GODOT, ['--path', H, '--resolution', '320x180', '--fixed-fps', fps, '--disable-vsync', ...(lab ? ['res://lab.tscn'] : [])], env, (d) => { beat = Date.now(); if (/SCRIPT ERROR|ERROR:/.test(d)) console.error(d); if (/SCRIPT ERROR/.test(d)) { tail = d.slice(0, 300); if (!started) beat = 0; } if (/@p/.test(d)) started = true; const m = [...d.matchAll(/@p ([\d.]+)/g)].pop(); if (m) { done = +m[1]; log({ stage: 'render', p: done }); } });
  let dead = null; const dog = setInterval(() => { if (Date.now() - beat > 120000) { dead = new Error('The render froze and was stopped. ' + tail); for (const k of kids) k.kill('SIGKILL'); } }, 5000);
  try { await Promise.all([enc, god]); } catch (e) { for (const k of kids) k.kill('SIGKILL'); srv.close(); throw dead || e; } finally { clearInterval(dog); } if (!fs.existsSync(ev)) throw new Error('The render window was closed before the end.'); fs.writeFileSync(ok1, '1');
}
let lab = false;
try {
  fs.mkdirSync(out, { recursive: true }); const chain = arg('chain'); lab = !!(chain && JSON.parse(fs.readFileSync(chain)).type); log({ stage: 'render', p: 0 }); const t0 = Date.now(), again = fs.existsSync(ok1) && fs.existsSync(ev); if (again) log({ stage: 'render', p: 1 }); else await picture(chain);
  const t1 = Date.now(), wav = path.join(work, 'a.wav'), mp4 = path.join(out, name + '.mp4'); log({ stage: 'sound', p: 0 }); await run(PY, [lab ? 'lab/mix.py' : 'mix.py', ev, wav], {}, (d) => { const m = d.match(/@(\{.*\})/); if (m) console.log('@' + m[1]); });
  log({ stage: 'encode', p: 0 }); await run(FF, ['-y', '-v', 'error', '-i', vid, '-i', wav, '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-ar', '48000', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-movflags', '+faststart', mp4]);
  fs.copyFileSync(ev, path.join(out, name + '.events.json')); const st = path.join(out, 'stills'); fs.rmSync(st, { recursive: true, force: true }); for (const f of fs.readdirSync(work).filter((x) => /^still_\d+\.jpg$/.test(x))) { fs.mkdirSync(st, { recursive: true }); fs.renameSync(path.join(work, f), path.join(st, f)); }
  fs.rmSync(work, { recursive: true, force: true }); fs.rmSync(path.join(out, 'reel'), { recursive: true, force: true }); fs.rmSync(prev, { force: true }); log({ stage: 'done', file: mp4, again, seconds: { picture: Math.round((t1 - t0) / 1000), rest: Math.round((Date.now() - t1) / 1000) } });
} catch (e) { console.error(e.message); process.exitCode = 1; }

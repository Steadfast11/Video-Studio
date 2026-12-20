import { spawn, execFile } from 'node:child_process'; import fs from 'node:fs'; import os from 'node:os'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { vdir, ROOT } from './store.mjs';
const bin = (n) => ['/opt/homebrew/bin/', '/usr/local/bin/', '/usr/bin/'].map((d) => d + n).find((f) => fs.existsSync(f)) || n;
export const FF = process.env.FFMPEG || bin('ffmpeg'), FP = process.env.FFPROBE || bin('ffprobe');
// spawn with line callback; `ctx.procs` lets the queue cancel it
export const run = (cmd, args, { line, procs, cwd, env, capture, timeout } = {}) => new Promise((ok, no) => {
  const p = spawn(cmd, args, { cwd, timeout, env: { ...process.env, ...env } }); procs && procs.add(p); let err = '', out = [], rest = '';
  const f = (d) => { const s = String(d); err = (err + s).slice(-4000); if (line) { const L = (rest + s).split(/[\r\n]+/); rest = L.pop(); L.forEach((l) => l && line(l)); } };
  p.stdout.on('data', (d) => (capture ? out.push(d) : f(d))); p.stderr.on('data', f); p.on('error', no);
  p.on('close', (c, sig) => { procs && procs.delete(p); rest && line && line(rest); c === 0 ? ok(Buffer.concat(out)) : no(new Error(sig ? 'stopped' : `${path.basename(cmd)} failed: ${err.slice(-700)}`)); });
});
export async function probe(f) { const j = JSON.parse(await run(FP, ['-v', 'error', '-show_entries', 'stream=codec_type,width,height,r_frame_rate:format=duration,size', '-of', 'json', f], { capture: true })); const v = j.streams.find((s) => s.codec_type === 'video'), [a, b] = v.r_frame_rate.split('/'); return { dur: +(+j.format.duration).toFixed(2), w: v.width, h: v.height, fps: Math.round(a / b), size: +j.format.size, audio: j.streams.some((s) => s.codec_type === 'audio') }; }
// poster, film strip and waveform for the editor
export async function assets(id, file, ctx = {}) {
  const d = vdir(id), m = await probe(file), n = 24, tall = m.h > m.w, tw = tall ? 68 : 160, th = tall ? 120 : 90;
  if (!ctx.keepThumb) await run(FF, ['-y', '-v', 'error', '-ss', String(m.dur * .62), '-i', file, '-frames:v', '1', '-q:v', '2', path.join(d, 'thumb.jpg')], ctx);
  await run(FF, ['-y', '-v', 'error', '-skip_frame', 'nokey', '-i', file, '-vf', `fps=${(n / m.dur).toFixed(5)}:round=up,scale=${tw}:${th},tile=${n}x1`, '-frames:v', '1', '-q:v', '4', path.join(d, 'strip.jpg')], ctx);
  const N = 600, pk = Array(N).fill(0); if (m.audio) { const b = await run(FF, ['-v', 'error', '-i', file, '-ac', '1', '-ar', '4000', '-f', 's16le', '-'], { ...ctx, capture: true, line: null }), s = new Int16Array(b.buffer.slice(b.byteOffset, b.byteOffset + (b.length & ~1))); for (let i = 0; i < s.length; i++) { const k = Math.min(N - 1, Math.floor(i / s.length * N)), a = Math.abs(s[i]) / 32768; if (a > pk[k]) pk[k] = a; } }
  fs.writeFileSync(path.join(d, 'wave.json'), JSON.stringify(pk.map((x) => +x.toFixed(2)))); return m;
}
export async function quality(file,levels) {   // things a person would be annoyed by
  let bl = 0, mean = -99, max = -99, dur = 0, gapAt = null; const gaps = []; await run(FF, ['-hide_banner', '-i', file, '-vf', 'scale=160:-2,blackdetect=d=0.4:pix_th=0.06', '-af', 'silencedetect=n=-50dB:d=2.6,volumedetect', '-f', 'null', '-'], { line: (l) => { let m; if ((m = l.match(/black_duration:([\d.]+)/))) bl += +m[1]; if ((m = l.match(/mean_volume: (-?[\d.]+)/))) mean = +m[1]; if ((m = l.match(/max_volume: (-?[\d.]+)/))) max = +m[1]; if ((m = l.match(/Duration: (\d+):(\d+):([\d.]+)/))) dur = +m[1] * 3600 + +m[2] * 60 + +m[3]; if ((m = l.match(/silence_start: (-?[\d.]+)/))) gapAt = Math.max(0, +m[1]); if ((m = l.match(/silence_end: ([\d.]+)/)) && gapAt != null) { gaps.push([+gapAt.toFixed(1), +(+m[1]).toFixed(1)]); gapAt = null; } } });
  const w = [];
  if (levels) {
    if (levels.peak==null || levels.lufs==null) w.push('Missing audio or loudness measurement');
    else if (levels.peak > -1) w.push('Audio peak '+levels.peak+' dBTP');
  }
  if (bl > 0.6) w.push(`${bl.toFixed(1)} s of black picture`); if (max < -30) w.push('almost no sound'); for (const [x, y] of gaps) if (y < dur - .3 || y - x > 4.5) w.push(`no sound from ${x} to ${y} s`); return { ...levels, black: bl, mean, max, gaps, warnings: w };
}
// edit = { clips:[{in,out,speed,speed2,vol}], crop:'none'|'vertical', cropX:0..1, fade:bool, texts:[{t,from,to,y,size,color}], music:{file,vol} }
// speed2 = the speed at the end of the part: it changes smoothly on the way (8 small steps)
const STEPS = 8; export const ramp = (c) => { const a = c.speed || 1, b = c.speed2; if (!b || b === a) return [{ ...c, speed: a }]; const d = (c.out - c.in) / STEPS; return Array.from({ length: STEPS }, (_, k) => ({ ...c, in: +(c.in + d * k).toFixed(4), out: +(c.in + d * (k + 1)).toFixed(4), speed: +(a * (b / a) ** ((k + .5) / STEPS)).toFixed(4) })); };
export const cutLength = (L) => L.flatMap(ramp).reduce((a, c) => a + (c.out - c.in) / c.speed, 0);
export async function renderEdit(src, dst, e, m, ctx) {
  if (!e.clips?.length) throw new Error('The timeline is empty'); const g = [], L = e.clips.flatMap(ramp), inp = ['-i', src], d = path.dirname(dst); let total = 0;
  L.forEach((c, i) => {
    const sp = Math.min(4, Math.max(.25, c.speed)); if (!(c.out > c.in)) throw new Error(`Part ${i + 1} has no length`); total += (c.out - c.in) / sp; const at = []; let s = sp; while (s > 2) { at.push('atempo=2'); s /= 2; } while (s < .5) { at.push('atempo=0.5'); s *= 2; } at.push('atempo=' + s.toFixed(4));
    g.push(`[0:v]trim=${c.in}:${c.out},setpts=(PTS-STARTPTS)/${sp},fps=${m.fps}[v${i}]`); g.push(m.audio ? `[0:a]atrim=${c.in}:${c.out},asetpts=PTS-STARTPTS,${at.join(',')},volume=${c.vol ?? 1}[a${i}]` : `anullsrc=r=48000:cl=stereo,atrim=0:${((c.out - c.in) / sp).toFixed(3)}[a${i}]`);
  });
  const vert = e.crop === 'vertical' && m.w > m.h, W = vert ? 1080 : m.w, H = vert ? 1920 : m.h, F = Math.max(0, total - .6); let v = 'v', a = 'a', n = 1; g.push(L.map((_, i) => `[v${i}][a${i}]`).join('') + `concat=n=${L.length}:v=1:a=1[v][a]`);
  if (vert) { g.push(`[v]crop=trunc(ih*9/16/2)*2:ih:(iw-ow)*${Math.min(1, Math.max(0, e.cropX ?? .5))}:0,scale=1080:1920:flags=lanczos[vc]`); v = 'vc'; }
  if (e.texts?.length) { await run(process.env.STUDIO_PYTHON || (process.platform === 'win32' ? 'python' : ['/Library/Frameworks/Python.framework/Versions/3.12/bin/python3'].find((f) => fs.existsSync(f)) || 'python3'), [path.join(path.dirname(fileURLToPath(import.meta.url)), 'texts.py')], { procs: ctx.procs, env: { JOB: JSON.stringify({ w: W, h: H, out: d, texts: e.texts }) } });
    e.texts.forEach((t, i) => { inp.push('-loop', '1', '-t', String(total + 1), '-i', path.join(d, `text-${i}.png`)); const q = n++, z = Math.min(.15, (t.to - t.from) / 4); g.push(`[${q}:v]format=rgba,fade=t=in:st=${t.from}:d=${z}:alpha=1,fade=t=out:st=${Math.max(t.from, t.to - z)}:d=${z}:alpha=1[t${i}]`, `[${v}][t${i}]overlay=(W-w)/2:H*${t.y}:enable='between(t,${t.from},${t.to})':shortest=0:eof_action=pass[vt${i}]`); v = `vt${i}`; }); }
  if (e.music) { inp.push('-stream_loop', '-1', '-i', path.join(ROOT, 'music', path.basename(e.music.file))); const q = n++; g.push(`[${a}]aresample=48000,aformat=channel_layouts=stereo,asplit[am][ak]`, `[${q}:a]aresample=48000,aformat=channel_layouts=stereo,atrim=0:${total.toFixed(3)},volume=${e.music.vol},afade=t=in:d=.4,afade=t=out:st=${Math.max(0, total - 1)}:d=1[mu]`, '[mu][ak]sidechaincompress=threshold=.05:ratio=5:attack=8:release=320[md]', '[am][md]amix=inputs=2:normalize=0:duration=first,alimiter=limit=.84:level=false[amx]'); a = 'amx'; }   // hits push the music down
  g.push(`[${v}]${e.fade ? `fade=t=out:st=${F}:d=0.6` : 'null'},format=yuv420p[vo];[${a}]${e.fade ? `afade=t=out:st=${F}:d=0.6` : 'anull'}[ao]`);
  try { await run(FF, ['-y', '-v', 'error', '-stats', ...inp, '-filter_complex', g.join(';'), '-map', '[vo]', '-map', '[ao]', '-t', total.toFixed(3), '-c:v', 'libx264', '-preset', 'medium', '-crf', '19', '-maxrate', '16M', '-bufsize', '32M', '-c:a', 'aac', '-b:a', '256k', '-ar', '48000', '-movflags', '+faststart', dst], { ...ctx, line: (l) => { const x = l.match(/time=(\d+):(\d+):([\d.]+)/); if (x) ctx.p?.((+x[1] * 3600 + +x[2] * 60 + +x[3]) / total); } }); } finally { for (let i = 0; i < (e.texts?.length || 0); i++) fs.rmSync(path.join(d, `text-${i}.png`), { force: true }); }
}
export async function join(files, dst, size, ctx) {   // long compilation / live reel, with short dips to black between parts
  const [w, h] = size, ms = await Promise.all(files.map(probe)), g = [], T = ms.reduce((a, m) => a + m.dur, 0);
  ms.forEach((m, i) => { const D = .35, same = (m.w > m.h) === (w > h); g.push(same ? `[${i}:v]scale=${w}:${h}:force_original_aspect_ratio=increase,crop=${w}:${h},setsar=1,fps=60,fade=t=in:d=${D},fade=t=out:st=${m.dur - D}:d=${D},format=yuv420p[v${i}]` : `[${i}:v]split[b${i}][f${i}];[b${i}]scale=${w / 4}:${h / 4}:force_original_aspect_ratio=increase,crop=${w / 4}:${h / 4},gblur=14,eq=brightness=-0.18,scale=${w}:${h}[bb${i}];[f${i}]scale=${w}:${h}:force_original_aspect_ratio=decrease[ff${i}];[bb${i}][ff${i}]overlay=(W-w)/2:(H-h)/2,setsar=1,fps=60,fade=t=in:d=${D},fade=t=out:st=${m.dur - D}:d=${D},format=yuv420p[v${i}]`); g.push(`[${i}:a]aresample=48000,aformat=channel_layouts=stereo,apad,atrim=0:${m.dur}[a${i}]`); });
  g.push(ms.map((_, i) => `[v${i}][a${i}]`).join('') + `concat=n=${ms.length}:v=1:a=1[v][a]`);
  await run(FF, ['-y', '-v', 'error', '-stats', ...files.flatMap((f) => ['-i', f]), '-filter_complex', g.join(';'), '-map', '[v]', '-map', '[a]', '-c:v', 'libx264', '-preset', 'fast', '-crf', '19', '-c:a', 'aac', '-b:a', '256k', '-movflags', '+faststart', dst], { ...ctx, line: (l) => { const x = l.match(/time=(\d+):(\d+):([\d.]+)/); if (x) ctx.p?.((+x[1] * 3600 + +x[2] * 60 + +x[3]) / T); } });
  let t = 0; return ms.map((m) => { const s = t; t += m.dur; return s; });
}
export const machine = () => new Promise((ok) => { const gb = 2 ** 30; let disk = null; try { const s = fs.statfsSync(vdir('')); disk = +(s.bavail * s.bsize / gb).toFixed(1); } catch {} const base = { ram: +(os.totalmem() / gb).toFixed(0), disk, load: +(os.loadavg()[0] / os.cpus().length).toFixed(2) };
  if (process.platform !== 'darwin') return ok({ ...base, free: Math.round(os.freemem() / os.totalmem() * 100) }); execFile('/usr/bin/memory_pressure', ['-Q'], (e, o) => { const m = String(o).match(/percentage: (\d+)/); ok({ ...base, free: m ? +m[1] : null }); }); });

// Measure decoded AAC, including inter-sample peaks, before a new render enters the library.
export async function audioLevels(file,ctx={}) {
  let summary='';
  await run(FF,['-hide_banner','-nostats','-i',file,'-vn','-af','ebur128=peak=true:framelog=verbose','-f','null','-'],
    {procs:ctx.procs,line:l=>{summary=(summary+'\n'+l).slice(-2000);}});
  const peak=summary.match(/Peak:\s+(-?[\d.]+) dBFS/), loud=summary.match(/I:\s+(-?[\d.]+) LUFS/);
  return {peak:peak?Number(peak[1]):null,lufs:loud?Number(loud[1]):null};
}

export async function master(file,ctx) {
  const info=await probe(file);
  if (!info.audio) return {peak:null,lufs:null};
  const before=await audioLevels(file,ctx);
  if (before.peak==null || before.peak<=-1) return before;
  const tmp=file+'.master.mp4';
  try {
    await run(FF,['-y','-v','error','-i',file,'-map','0:v:0','-map','0:a:0','-c:v','copy',
      '-af','aresample=192000,alimiter=limit=0.72:attack=5:release=65:level=false:latency=true,aresample=48000',
      '-c:a','aac','-b:a','256k','-movflags','+faststart',tmp],{procs:ctx.procs});
    const after=await audioLevels(tmp,ctx);
    if (after.peak!=null && after.peak<before.peak && Math.abs((await probe(tmp)).dur-info.dur)<.1) {
      fs.renameSync(tmp,file);
      return {...after,originalPeak:before.peak};
    }
    return before;
  } finally { fs.rmSync(tmp,{force:true}); }
}

// Splitting-plate ASMR — three.js + Rapier, real-time.
// A gold plate falls on a fixed shape. Every round it comes cut into 2x more pieces (1 → 512).
// The pieces stay joined at the cuts (hinges), so the plate bends; with many pieces it drapes like cloth.
// Every collision plays a real recorded hit (Freesound CC0) — pitch by piece size, loudness by impact speed.
import * as THREE from 'three';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { Sheet } from './sheet.js';
import { HDRLoader } from 'three/examples/jsm/loaders/HDRLoader.js';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import HDR_B64 from '../studio.hdr.b64';
import BANK from '../bank.json';

// ------------------------------------------------------------------ config (URL params override)
const Q = new URLSearchParams(location.search);
const num = (k, d) => (Q.has(k) ? parseFloat(Q.get(k)) : d);
const AUTO = Q.has('auto');
const CFG = {
  shape: Q.get('shape') || 'sphere',          // sphere | torus | cube | cone
  baseSize: num('size', 0.6),
  baseColor: Q.get('baseColor') || '#f2f2f4',
  baseRough: num('baseRough', 0.05),
  plateColor: Q.get('plateColor') || '#dca43c',
  plateRough: num('plateRough', 0.2),
  plateSize: num('plate', 2.0),
  thickness: num('thick', 0.022),
  maxPieces: num('max', 1024),
  dropHeight: num('drop', 2.85),
  holdAfterHit: num('hold', 1.0),           // seconds the plate stays after it hits, then it vanishes
  finalHold: num('finalHold', 3.5),
  joint: Q.get('joint') || 'cloth',          // cloth (ball joint mid-cut: drapes like fabric) | metal (hinge spring + yield) | none (pieces separate)
  offset: num('offset', 0.03),
  tiltDeg: num('tilt', 4),
  seed: num('seed', 7),
  volume: num('vol', 0.9),
  gscale: num('g', 3.0),                     // gravity x3 = reads like a tabletop-size object (snappier, less floaty)
  stiff: num('stiff', 900),                  // bending stiffness of each cut (hinge spring)
  yieldRad: num('yield', 0.12),              // bends beyond this stay bent (soft gold = plastic)
  bounce: num('bounce', 0.05),
  res: num('res', 64),
  slow: num('slow', 0.6),                    // slow motion: 0.6 = video runs at 60% of real speed
  gap: num('gap', 0.5),                      // empty pause between rounds (video seconds)
  camDir: num('camDir', 1),
  mats: (Q.get('mats') || 'gold').split(','),  // material per round, cycles: gold|silver|copper|rosegold|glass|jelly|mercury
  jellyColor: Q.get('jellyColor') || '#ff3d6e',
  bet: num('bet', 1),                        // one red "bet" piece per round
  finale: Q.get('finale') || 'rewind',       // rewind (tape-rewind back to a flat plate = loops) | hold
  cold: num('cold', 1),                      // cold open: first plate is already falling on frame 1                  // camera orbit direction (+1 / -1)
  showFor: num('show', 0.5),                 // new plate hangs at the top this long before it drops                       // particles across the sheet
};
const ROUNDS = [];
for (let n = 1; n <= CFG.maxPieces; n *= 2) ROUNDS.push(n);

// deterministic random
let _s = CFG.seed * 9301 + 49297;
const rnd = () => ((_s = (_s * 9301 + 49297) % 233280) / 233280);
const urnd = (a, b) => a + (b - a) * rnd();

// ------------------------------------------------------------------ renderer / scene
const W = 1080, H = 1920;
const canvas = document.getElementById('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, preserveDrawingBuffer: false });
renderer.setPixelRatio(1);
renderer.setSize(W, H, false);
renderer.toneMapping = (Q.get('tm')==='agx'?THREE.AgXToneMapping:THREE.NeutralToneMapping);
renderer.toneMappingExposure = 1.0;
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.VSMShadowMap;
const BG = new THREE.Color('#060607');

const scene = new THREE.Scene();
scene.background = BG;
const pmrem = new THREE.PMREMGenerator(renderer);
{
  // real studio lighting: Poly Haven "studio_small_09" HDRI (CC0)
  const bin = Uint8Array.from(atob(HDR_B64), (c) => c.charCodeAt(0));
  const hdr = new HDRLoader().parse(bin.buffer);
  const tex = new THREE.DataTexture(hdr.data, hdr.width, hdr.height, THREE.RGBAFormat, hdr.type);
  tex.colorSpace = THREE.LinearSRGBColorSpace; tex.mapping = THREE.EquirectangularReflectionMapping;
  tex.minFilter = THREE.LinearFilter; tex.magFilter = THREE.LinearFilter; tex.generateMipmaps = false; tex.flipY = true; tex.needsUpdate = true;
  scene.environment = pmrem.fromEquirectangular(tex).texture;
  scene.environmentIntensity = num('env', 1.0);
  scene.environmentRotation = new THREE.Euler(0, num('envRot', 0.6), 0);
}

const camera = new THREE.PerspectiveCamera(33.4, W / H, 0.1, 100);
const rt = new THREE.WebGLRenderTarget(W, H, { type: THREE.HalfFloatType, samples: 4 });
const composer = new EffectComposer(renderer, rt);
composer.addPass(new RenderPass(scene, camera));
composer.addPass(new UnrealBloomPass(new THREE.Vector2(W / 2, H / 2), num('bloom', 0.12), 0.4, 1.0));
composer.addPass(new OutputPass());
const render = () => composer.render();
const camTarget = new THREE.Vector3(0, num('camY', 1.35), 0);

const key = new THREE.DirectionalLight(0xfff3e6, 1.4);
key.position.set(-3, 6, 3);
key.castShadow = true;
key.shadow.mapSize.set(4096, 4096);
Object.assign(key.shadow.camera, { left: -3, right: 3, top: 3, bottom: -3, near: 1, far: 15 });
key.shadow.radius = 8; key.shadow.blurSamples = 16; key.shadow.bias = -0.0004;
scene.add(key);
const rim = new THREE.DirectionalLight(0xdfe8ff, 0.6); rim.position.set(2, 3, -5); scene.add(rim);

// floor: dark satin that fades into the background (no horizon)
{
  const c = document.createElement('canvas'); c.width = c.height = 512;
  const g = c.getContext('2d');
  const gr = g.createRadialGradient(256, 256, 0, 256, 256, 256);
  gr.addColorStop(0, '#2b2b2f'); gr.addColorStop(0.3, '#141416'); gr.addColorStop(1, '#060607');
  g.fillStyle = gr; g.fillRect(0, 0, 512, 512);
  const tex = new THREE.CanvasTexture(c); tex.colorSpace = THREE.SRGBColorSpace;
  // unlit glow pool (edge == background colour, so no horizon) + a shadow-only layer on top
  const pool = new THREE.Mesh(new THREE.CircleGeometry(6, 96), new THREE.MeshBasicMaterial({ map: tex, toneMapped: false }));
  pool.rotation.x = -Math.PI / 2; scene.add(pool);
  const floor = new THREE.Mesh(new THREE.CircleGeometry(6, 96), new THREE.ShadowMaterial({ opacity: 0.55 }));
  floor.position.y = 0.001;
  floor.rotation.x = -Math.PI / 2; floor.receiveShadow = true; scene.add(floor);
}

const baseMat = new THREE.MeshPhysicalMaterial({ color: CFG.baseColor, metalness: 1, roughness: CFG.baseRough });
const goldMat = new THREE.MeshPhysicalMaterial({ color: CFG.plateColor, metalness: 1, roughness: CFG.plateRough });
// plate materials: look + how it moves (jelly = springy bounce, rigid < 1 = each piece itself is soft) + how it sounds
const metal = (color, rough) => () => new THREE.MeshPhysicalMaterial({ color, metalness: 1, roughness: rough });
const MATS = {
  gold:     { make: () => goldMat.clone(), snd: 'metal' },
  silver:   { make: metal('#e6e6ea', 0.16), snd: 'metal' },
  copper:   { make: metal('#d9814f', 0.22), snd: 'metal' },
  rosegold: { make: metal('#e8a48e', 0.2), snd: 'metal' },
  glass:    { make: () => new THREE.MeshPhysicalMaterial({ color: '#f4fbff', metalness: 0, roughness: 0.03, transmission: 1, ior: 1.5,
              thickness: 0.08, specularIntensity: 1, clearcoat: 1, clearcoatRoughness: 0.02 }), snd: 'glass', jelly: 0 },
  jelly:    { make: () => new THREE.MeshPhysicalMaterial({ color: CFG.jellyColor, metalness: 0, roughness: 0.18, transmission: 0.75, ior: 1.35,
              thickness: 0.35, attenuationColor: CFG.jellyColor, attenuationDistance: 0.25, clearcoat: 1, clearcoatRoughness: 0.1 }),
              snd: 'soft', jelly: 1, rigid: 0.12 },
  mercury:  { make: metal('#b4b8be', 0.13), snd: 'liquid', jelly: 1, rigid: 0.3 },
};
const matOf = (i) => MATS[CFG.mats[i % CFG.mats.length]] || MATS.gold;

// ------------------------------------------------------------------ physics
const GRAV = 9.81 * CFG.gscale;
const SUB = 8, DT = 1 / 480;   // physics substep

const S = CFG.baseSize;
let baseMesh, baseCenter, baseSDF;
{
  let geo;
  if (CFG.shape === 'torus') {
    const R = S, r = S * 0.42;
    geo = new THREE.TorusGeometry(R, r, 48, 160); geo.rotateX(Math.PI / 2); geo.translate(0, r, 0);
    baseCenter = new THREE.Vector3(0, r, 0);
    baseSDF = (x, y, z) => { const q = Math.hypot(x, z) - R; return Math.hypot(q, y - r) - r; };
  } else if (CFG.shape === 'cube') {
    const a = S * 0.8, rr = 0.04;
    geo = new RoundedBoxGeometry(2 * a, 2 * a, 2 * a, 6, rr); geo.translate(0, a, 0);
    baseCenter = new THREE.Vector3(0, a, 0);
    baseSDF = (x, y, z) => { const qx = Math.abs(x) - a + rr, qy = Math.abs(y - a) - a + rr, qz = Math.abs(z) - a + rr;
      return Math.hypot(Math.max(qx, 0), Math.max(qy, 0), Math.max(qz, 0)) + Math.min(Math.max(qx, qy, qz), 0) - rr; };
  } else if (CFG.shape === 'cone') {
    const hgt = S * 1.8;
    geo = new THREE.CylinderGeometry(0.035, S, hgt, 128); geo.translate(0, hgt / 2, 0);   // slightly blunt tip so it can't pierce the sheet
    baseCenter = new THREE.Vector3(0, hgt / 2, 0);
    const sa = S / Math.hypot(S, hgt), ca = hgt / Math.hypot(S, hgt);
    baseSDF = (x, y, z) => { const rq = Math.hypot(x, z), side = (rq - 0.035 - (S - 0.035) * (1 - y / hgt)) * ca; return Math.max(side, -y, y - hgt) - 0.03; };
  } else {
    geo = new THREE.SphereGeometry(S, 128, 64); geo.translate(0, S, 0);
    baseCenter = new THREE.Vector3(0, S, 0);
    baseSDF = (x, y, z) => Math.hypot(x, y - S, z) - S;
  }
  baseMesh = new THREE.Mesh(geo, baseMat);
  baseMesh.castShadow = baseMesh.receiveShadow = true;
  scene.add(baseMesh);
}
const SKIN = CFG.thickness * 0.6;
const BASE_TOP = { torus: S * 0.84, cube: S * 1.6, cone: S * 1.8 }[CFG.shape] ?? S * 2;
const NRM = [0, 0, 0];
let lastSurface = 'base';
// particle collision against the base (SDF) and the floor; returns the contact normal or null
function collide(x, k) {
  const px = x[3 * k], py = x[3 * k + 1], pz = x[3 * k + 2];
  if (py < SKIN) { x[3 * k + 1] = SKIN; NRM[0] = 0; NRM[1] = 1; NRM[2] = 0; lastSurface = 'floor'; return NRM; }
  const d = baseSDF(px, py, pz);
  if (d >= SKIN) return null;
  const e = 1e-3;
  let gx = baseSDF(px + e, py, pz) - baseSDF(px - e, py, pz), gy = baseSDF(px, py + e, pz) - baseSDF(px, py - e, pz), gz = baseSDF(px, py, pz + e) - baseSDF(px, py, pz - e);
  const gl = Math.hypot(gx, gy, gz) || 1; gx /= gl; gy /= gl; gz /= gl;
  const push = SKIN - d;
  x[3 * k] += gx * push; x[3 * k + 1] += gy * push; x[3 * k + 2] += gz * push;
  NRM[0] = gx; NRM[1] = gy; NRM[2] = gz; lastSurface = 'base';
  return NRM;
}

// ------------------------------------------------------------------ audio
let AC = null, master = null, recDest = null;
const buffers = {};
async function initAudio() {
  AC = new (window.AudioContext || window.webkitAudioContext)({ sampleRate: 48000 });
  const comp = AC.createDynamicsCompressor();
  comp.threshold.value = -14; comp.knee.value = 12; comp.ratio.value = 4; comp.attack.value = 0.002; comp.release.value = 0.12;
  master = AC.createGain(); master.gain.value = CFG.volume;
  master.connect(comp); comp.connect(AC.destination);
  recDest = AC.createMediaStreamDestination(); comp.connect(recDest);
  for (const [k, list] of Object.entries(BANK)) {
    buffers[k] = [];
    for (const b64 of list) {
      const bin = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
      buffers[k].push(await AC.decodeAudioData(bin.buffer));
    }
  }
}
let windowStart = 0, windowCount = 0, active = 0;
const audioLog = [], ends = [];
function playHit(s, dv, x, surface, body = false) {
  if (!AC && !AUTO) return;
  const now = AUTO ? vidT : AC.currentTime;
  if (AUTO) { for (let i = ends.length - 1; i >= 0; i--) if (ends[i] <= now) ends.splice(i, 1); active = ends.length; }
  // abs: after a restart the clock is back at 0. Without it the old time from the dry run blocked every hit until the clock passed it again (12 s of silence)
  if (Math.abs(now - windowStart) > 0.025) { windowStart = now; windowCount = 0; }
  if (!body && (windowCount >= 12 || active > 72)) return;      // voice limit: dense moments become a shimmer, not noise
  windowCount++;
  const prof = plate ? plate.snd : 'metal';
  let coinP = body ? 0 : Math.min(1, Math.max(0, (0.5 - s) / 0.3));
  if (prof === 'glass') coinP = 1; else if (prof !== 'metal') coinP = 0;
  let cls, rate;
  if (rnd() < coinP) { cls = rnd() < 0.2 ? 'clink' : 'coin'; rate = Math.pow(0.18 / Math.max(s, 0.04), 0.33); }
  else { cls = 'plate'; rate = Math.pow(1 / s, 0.45) * 0.85; }
  rate = Math.min(2.6, Math.max(0.45, rate * urnd(0.95, 1.05) * Math.sqrt(CFG.slow)));   // slow-mo lowers the pitch a bit
  // material: glass rings higher, jelly is a soft muffled thud, liquid metal a dark low splash-knock (same real recordings, filtered)
  rate *= { glass: 1.35, soft: 0.5, liquid: 0.7 }[prof] || 1;
  const list = buffers[cls]; const buf = list[Math.floor(rnd() * list.length)];
  let g = Math.pow(dv / 4, 0.85) * Math.pow(s, 0.3) * 0.45;
  if (surface === 'floor') g *= 0.7;
  if (prof === 'soft') g *= 1.4; else if (prof === 'liquid') g *= 1.2;
  g = Math.min(g, 0.9);
  let len = Math.min(buf.duration / rate, 0.12 + 1.4 * s);
  if (prof === 'soft') len = Math.min(len, 0.35);
  const pan = Math.max(-1, Math.min(1, x / 1.4)) * 0.8;
  const ring = surface === 'base' && s > 0.45 && dv > 1.0 && buffers.ring?.length ? urnd(1.4, 1.6) : 0;
  const lp = prof === 'soft' ? 650 : prof === 'liquid' ? 1800 : 0;
  emitEv({ t: now, buf, rate, g, len, pan, ring, lp, rev: false });
}
const revCache = new Map();
function reversed(buf) {
  let r = revCache.get(buf);
  if (!r) {
    r = new AudioBuffer({ length: buf.length, numberOfChannels: buf.numberOfChannels, sampleRate: buf.sampleRate });
    for (let c = 0; c < buf.numberOfChannels; c++) { const d = buf.getChannelData(c).slice().reverse(); r.copyToChannel(d, c); }
    revCache.set(buf, r);
  }
  return r;
}
// one sound event -> audio graph (shared by the live player and the offline renderer)
function wire(ctx, dest, ev, when) {
  const src = ctx.createBufferSource(); src.buffer = ev.rev ? reversed(ev.buf) : ev.buf; src.playbackRate.value = ev.rate;
  const gn = ctx.createGain();
  const pan = ctx.createStereoPanner(); pan.pan.value = ev.pan;
  if (ev.rev) {   // reversed hit: swells in, cuts off (a tape-rewind feel)
    const off = Math.max(0, ev.buf.duration - ev.len * ev.rate);
    gn.gain.setValueAtTime(0, when); gn.gain.linearRampToValueAtTime(ev.g, when + ev.len);
    src.start(when, off, ev.len + 0.01);
  } else {
    gn.gain.setValueAtTime(ev.g, when); gn.gain.setValueAtTime(ev.g, when + ev.len * 0.7); gn.gain.linearRampToValueAtTime(0, when + ev.len);
    src.start(when, 0, ev.len + 0.02);
  }
  let head = src;
  if (ev.lp) { const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = ev.lp; f.Q.value = 0.9; src.connect(f); head = f; }
  head.connect(gn); gn.connect(pan); pan.connect(dest);
  if (ev.ring && !ev.rev) {   // the base's own ring for big hits
    const r = ctx.createBufferSource(); r.buffer = buffers.ring[0]; r.playbackRate.value = ev.ring;
    const rg = ctx.createGain(); rg.gain.value = ev.g * 0.3; r.connect(rg); rg.connect(pan); r.start(when, 0, 1.8);
  }
  return src;
}
let rewindRec = null;   // sound events of the final round, replayed backwards during the rewind
function emitEv(ev) {
  if (rewindRec && !ev.rev) rewindRec.push({ ...ev, snap: snaps.length });
  if (AUTO) { audioLog.push(ev); ends.push(ev.t + ev.len + 0.02); return; }
  const src = wire(AC, master, ev, AC.currentTime);
  active++; src.onended = () => { active--; };
}

// Few pieces: every piece hit is its own sound. Many pieces (jelly sheet): the sheet moves as one body,
// so a frame's hits are merged into one body hit (weight = total impact) plus a few sparse small ticks.
// This stops hundreds of tiny clicks per second turning into crackle.
let lastBody = -1;
function emitSounds(evs) {
  if (!evs.length) return;
  const n = plate.n;
  if (n < 128) { for (const e of evs) playHit(plate.s, e[0], e[1], e[2]); return; }
  let E = 0, xs = 0, onBase = false;
  for (const e of evs) { E += e[0] * e[0]; xs += e[1]; if (e[2] === 'base') onBase = true; }
  const frac = evs.length / plate.sheet.clusters.length;
  const dvEff = Math.sqrt(E / evs.length);
  if (simT - lastBody > 0.07 * CFG.slow && frac > 0.04 && dvEff > 1.0) {
    lastBody = simT;
    const sz = Math.min(0.9, Math.max(0.35, plate.s * Math.sqrt(evs.length)));   // size of the part that hit
    playHit(sz, dvEff * Math.min(1, 0.4 + frac * 2), xs / evs.length, onBase ? 'base' : 'floor', true);
  }
  const ticks = Math.min(2, Math.floor(evs.length / 40) + (rnd() < 0.35 ? 1 : 0));
  for (let i = 0; i < ticks; i++) { const e = evs[Math.floor(rnd() * evs.length)]; if (e[0] > 1.2) playHit(Math.max(plate.s, 0.12), e[0] * 0.5, e[1], e[2]); }
}

// ------------------------------------------------------------------ rounds
const counterEl = document.getElementById('count');
let countVal = '', countAt = -9;
let plate = null;   // { bodies, mesh, n, tiles, area, t0, tHit, removeAt }
const tmpM = new THREE.Matrix4(), tmpQ = new THREE.Quaternion(), tmpP = new THREE.Vector3(), tmpS = new THREE.Vector3(1, 1, 1);

function gridOf(n) { const k = Math.round(Math.log2(n)); return [2 ** Math.ceil(k / 2), 2 ** Math.floor(k / 2)]; }

function grooveTexture(cols, rows, bet = -1) {
  const c = document.createElement('canvas'); c.width = c.height = 1024;
  const g = c.getContext('2d');
  g.fillStyle = '#ffffff'; g.fillRect(0, 0, 1024, 1024);
  if (bet >= 0) {   // the red "bet" piece: where will it end up?
    const bi = bet % cols, bj = Math.floor(bet / cols), cw = 1024 / cols, ch = 1024 / rows;
    g.fillStyle = '#ff1a1a'; g.fillRect(bi * cw, bj * ch, cw, ch);
  }
  g.strokeStyle = 'rgba(60,35,5,0.85)'; g.lineWidth = Math.max(1.5, 5 - Math.log2(cols * rows) * 0.35);
  g.beginPath();
  for (let i = 1; i < cols; i++) { const u = (i / cols) * 1024; g.moveTo(u, 0); g.lineTo(u, 1024); }
  for (let j = 1; j < rows; j++) { const v = (j / rows) * 1024; g.moveTo(0, v); g.lineTo(1024, v); }
  g.stroke();
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8;
  return t;
}

function spawn(n, height = CFG.dropHeight) {
  const [cols, rows] = gridOf(n);
  const M = matOf(roundIdx);
  const bet = CFG.bet && n >= 4 ? Math.floor(rnd() * n) : -1;
  const yaw = urnd(0, Math.PI / 2), tilt = CFG.tiltDeg * Math.PI / 180;
  const rot = new THREE.Quaternion().setFromEuler(new THREE.Euler(urnd(-tilt, tilt), yaw, urnd(-tilt, tilt)));
  const off = new THREE.Vector3(urnd(-1, 1) * CFG.offset, height, urnd(-1, 1) * CFG.offset);
  const sheet = new Sheet({ size: CFG.plateSize, cols, rows, perPiece: CFG.res, origin: off, rot });
  // one continuous mesh over the particle grid; the cuts are drawn as fine grooves
  const geo = new THREE.BufferGeometry();
  const pos = new THREE.BufferAttribute(sheet.x, 3); pos.setUsage(THREE.DynamicDrawUsage);
  geo.setAttribute('position', pos);
  const uv = new Float32Array(sheet.N * 2), index = [];
  for (let j = 0; j < sheet.nz; j++) for (let i = 0; i < sheet.nx; i++) {
    const k = j * sheet.nx + i; uv[2 * k] = i / (sheet.nx - 1); uv[2 * k + 1] = j / (sheet.nz - 1);
    if (i + 1 < sheet.nx && j + 1 < sheet.nz) index.push(k, k + sheet.nx, k + 1, k + 1, k + sheet.nx, k + sheet.nx + 1);
  }
  geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  geo.setIndex(index);
  const mat = M.make(); mat.side = THREE.DoubleSide; mat.map = grooveTexture(cols, rows, bet);
  if (bet >= 0 && mat.metalness === 1) {   // the bet piece is red paint (dielectric), not red metal: reads clearly red, no blown highlight
    const c = document.createElement('canvas'); c.width = c.height = 256; const g = c.getContext('2d');
    g.fillStyle = `rgb(0,${Math.round(255 * mat.roughness)},255)`; g.fillRect(0, 0, 256, 256);
    const cw = 256 / cols, ch = 256 / rows; g.fillStyle = 'rgb(0,110,0)'; g.fillRect((bet % cols) * cw, Math.floor(bet / cols) * ch, cw, ch);
    const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.NoColorSpace; t.magFilter = THREE.NearestFilter;
    mat.roughness = 1; mat.roughnessMap = mat.metalnessMap = t;
  }
  const mesh = new THREE.Mesh(geo, mat);
  mesh.castShadow = mesh.receiveShadow = true; mesh.frustumCulled = false;
  scene.add(mesh);
  // 256 -> a bit wobbly, 512 -> jelly, 1024 -> very jelly
  const jelly = M.jelly ?? Math.min(1, Math.max(0, (Math.log2(n) - 7) / 3));
  plate = { jelly, rigid: M.rigid ?? 1, snd: M.snd, sheet, mesh, n, s: Math.sqrt(1 / n), t0: simT, tHit: null, removeAt: null, hitBase: false };
  counterEl.textContent = n; countVal = n; countAt = vidT < 0.01 ? -9 : vidT;
  counterEl.classList.remove('pop'); void counterEl.offsetWidth; counterEl.classList.add('pop');
}
function despawn() {
  if (!plate) return;
  scene.remove(plate.mesh); plate.mesh.geometry.dispose(); plate.mesh.material.map.dispose(); plate.mesh.material.roughnessMap?.dispose(); plate.mesh.material.dispose();
  plate = null;
}

// ------------------------------------------------------------------ main loop
let simT = 0, roundIdx = 0, running = false, finished = false, onFinish = null;
const VS = Math.sqrt(CFG.gscale);   // velocities scale with sqrt(gravity)
const FDT = SUB * DT;
function stepPhysics() {
  for (let i = 0; i < SUB; i++) plate && plate.sheet.step(DT, GRAV, collide, plate.jelly ? 0.25 : 0.5, plate.jelly, plate.rigid);
  simT += FDT;
  if (!plate) return;
  const sh = plate.sheet, v = sh.v;
  // one impact check per piece (cluster centre velocity), every frame
  const evs = [];
  for (const C of sh.clusters) {
    let vx = 0, vy = 0, vz = 0, touching = 0;
    for (const k of C.idx) { vx += v[3 * k]; vy += v[3 * k + 1]; vz += v[3 * k + 2]; touching |= sh.contact[k]; }
    const n = C.idx.length; vx /= n; vy /= n; vz /= n;
    const dv = Math.hypot(vx - C.vprev.x, vy - C.vprev.y + GRAV * FDT, vz - C.vprev.z);
    if (C.cool > 0) C.cool--;
    if (dv > 0.6 * VS && Math.max(C.vprev.length(), Math.hypot(vx, vy, vz)) > 0.5 * VS && C.cool === 0) {
      C.cool = 6;
      const surface = touching ? (C.c.y < 0.08 ? 'floor' : 'base') : 'piece';
      if (plate.tHit === null && touching) plate.tHit = simT;
      if (surface === 'base') plate.hitBase = true;
      evs.push([dv / VS, C.c.x, surface]);
    }
    C.vprev.set(vx, vy, vz);
  }
  emitSounds(evs);
  const last = roundIdx === ROUNDS.length - 1;
  if (last && CFG.finale === 'rewind') snaps.push(sh.x.slice());
  if (plate.tHit !== null && plate.removeAt === null) plate.removeAt = plate.tHit + (last ? CFG.finalHold : CFG.holdAfterHit) * CFG.slow;
  if (plate.tHit === null && simT - plate.t0 > 4) plate.removeAt = simT;   // safety
}

function syncMeshes() {
  if (!plate) return;
  const g = plate.mesh.geometry;
  g.attributes.position.needsUpdate = true;
  g.computeVertexNormals();
  const fade = plate.removeAt !== null && roundIdx < ROUNDS.length - 1 ? Math.max(0, Math.min(1, (plate.removeAt - simT) / (0.15 * CFG.slow))) : 1;
  plate.mesh.material.opacity = fade; plate.mesh.material.transparent = fade < 1; plate.mesh.visible = fade > 0.01;
}

function updateCamera() {
  const total = ROUNDS.length * 3.0;
  const u = Math.min(1, vidT / total);
  const ang = CFG.camDir * THREE.MathUtils.degToRad(-12 + 24 * (0.5 - 0.5 * Math.cos(Math.PI * u)));
  const d = num('camD', 7.6), h = num('camH', 4.6);
  camera.position.set(d * Math.sin(ang), h, d * Math.cos(ang));
  camera.lookAt(camTarget);
}

// round state machine in video time: gap (empty) -> hold (plate hangs at the top) -> fall (physics) -> vanish
const VDT = FDT / CFG.slow;
let vidT = 0, phase = 'gap', phaseEnd = 0.25;
let snaps = [], rwPos = 0, rwSpeed = 0, missed = 0, quality = null;
function startRound(cold) {
  if (roundIdx === ROUNDS.length - 1 && CFG.finale === 'rewind') { snaps = []; rewindRec = []; }
  if (cold) { spawn(ROUNDS[roundIdx], BASE_TOP + 0.45); phase = 'fall'; plate.t0 = simT; }
  else { spawn(ROUNDS[roundIdx]); phase = 'hold'; phaseEnd = vidT + CFG.showFor; }
}
function endShow() { finished = true; running = false; onFinish && onFinish(); }
function advance(ticks, draw = true) {
  for (let k = 0; k < ticks && running; k++) {
    vidT += VDT;
    if (phase === 'gap' && vidT >= phaseEnd) startRound(false);
    else if (phase === 'hold' && vidT >= phaseEnd) { phase = 'fall'; plate.t0 = simT; }
    else if (phase === 'fall') {
      stepPhysics();
      if (plate && plate.removeAt !== null && simT >= plate.removeAt) {
        if (!plate.hitBase) missed++;
        if (roundIdx === ROUNDS.length - 1) {   // final drape
          const x = plate.sheet.x; let up = 0;
          for (let i = 1; i < x.length; i += 3) if (x[i] > 0.06) up++;
          quality = { onBase: +(up / (x.length / 3)).toFixed(3), missed, rounds: ROUNDS.length };
          if (CFG.finale === 'rewind' && snaps.length > 2) { phase = 'rewind'; rwPos = snaps.length - 1; rwSpeed = 0.6; }
          else { endShow(); break; }
        } else { despawn(); roundIdx++; phase = 'gap'; phaseEnd = vidT + CFG.gap; }
      }
    } else if (phase === 'rewind') {
      // tape rewind: speeds up, everything un-happens back to the flat plate (the video then loops to frame 1)
      const prev = rwPos;
      rwSpeed = Math.min(7, rwSpeed * 1.07 + 0.08);
      rwPos = Math.max(0, rwPos - rwSpeed);
      plate.sheet.x.set(snaps[Math.round(rwPos)]);
      for (const ev of rewindRec) if (ev.snap <= prev && ev.snap > rwPos && rnd() < 0.5)
        emitEv({ ...ev, t: AUTO ? vidT : AC.currentTime, rev: true, rate: ev.rate * 1.25, len: Math.min(ev.len, 0.3), g: ev.g * 0.7 });
      if (rwPos <= 0) { phase = 'rewound'; phaseEnd = vidT + 0.25; countVal = 1; countAt = vidT; counterEl.textContent = 1; }
    } else if (phase === 'rewound' && vidT >= phaseEnd) { endShow(); break; }
  }
  if (!draw) return;
  syncMeshes(); updateCamera();
  render();
}

let lastFrame = null;
function frame(ts) {
  if (running) {
    if (lastFrame === null) lastFrame = ts;
    const ticks = Math.min(6, Math.round((ts - lastFrame) / (1000 * VDT)));
    if (ticks > 0) { lastFrame += ticks * VDT * 1000; advance(ticks); }
  } else { syncMeshes(); updateCamera(); render(); }
  requestAnimationFrame(frame);
}

function reset() {
  despawn(); simT = 0; vidT = 0; phase = 'gap'; phaseEnd = 0.25; roundIdx = 0; finished = false; _s = CFG.seed * 9301 + 49297; lastFrame = null;
  snaps = []; rewindRec = null; missed = 0; quality = null; lastBody = -1; windowStart = 0; windowCount = 0; active = 0;
  if (CFG.cold) startRound(true);
}

// ------------------------------------------------------------------ UI: start / record
const ui = document.getElementById('ui');
document.getElementById('play').onclick = async () => {
  if (!AC) await initAudio();
  await AC.resume(); reset(); running = true; ui.classList.add('hide');
  onFinish = () => setTimeout(() => ui.classList.remove('hide'), 1500);
};
document.getElementById('rec').onclick = async () => {
  if (!AC) await initAudio();
  await AC.resume(); reset();
  const stream = new MediaStream([...canvas.captureStream(60).getVideoTracks(), ...recDest.stream.getAudioTracks()]);
  const types = ['video/mp4;codecs=avc1,mp4a.40.2', 'video/mp4', 'video/webm;codecs=vp9,opus', 'video/webm'];
  const mime = types.find((t) => MediaRecorder.isTypeSupported(t)) || '';
  const rec = new MediaRecorder(stream, { mimeType: mime, videoBitsPerSecond: 16e6 });
  const chunks = []; rec.ondataavailable = (e) => e.data.size && chunks.push(e.data);
  rec.onstop = () => {
    const blob = new Blob(chunks, { type: rec.mimeType });
    const a = document.createElement('a'); a.href = URL.createObjectURL(blob);
    a.download = `plate-${CFG.shape}-${Date.now()}.${rec.mimeType.includes('mp4') ? 'mp4' : 'webm'}`; a.click();
    ui.classList.remove('hide');
  };
  rec.start(); running = true; ui.classList.add('hide');
  onFinish = () => setTimeout(() => rec.stop(), 1200);
};

// test hook: ?shot=<seconds> runs the sim silently to that time and renders one frame
window.__shot = (t) => { reset(); running = true; while (running && vidT < t) advance(1, false); running = false; syncMeshes(); updateCamera(); render(); return vidT; };
updateCamera(); render();
if (!AUTO) requestAnimationFrame(frame);
window.__ready = true;

// ------------------------------------------------------------------ auto mode (offline, deterministic) for generate.mjs
if (AUTO) {
  ui.style.display = 'none'; counterEl.style.display = 'none';
  const ov = document.createElement('canvas'); ov.width = W; ov.height = H;
  const cx = ov.getContext('2d');
  const drawCounter = () => {
    if (countVal === '') return;
    const k = Math.min(1, Math.max(0, (vidT - countAt) / 0.35)), e = 1 - Math.pow(1 - k, 3);
    const sc = 1.35 - 0.35 * e, op = 0.2 + 0.8 * e;
    cx.save();
    cx.font = '800 144px -apple-system, "SF Pro Display", "Inter", system-ui, sans-serif';
    cx.letterSpacing = '-2.9px'; cx.textAlign = 'center'; cx.textBaseline = 'middle';
    cx.globalAlpha = op; cx.fillStyle = '#ffe9bf';
    cx.shadowColor = 'rgba(0,0,0,0.6)'; cx.shadowBlur = 23; cx.shadowOffsetY = 7.7;
    const y = H * 0.11 + 88;
    cx.translate(W / 2, y); cx.scale(sc, sc); cx.fillText(String(countVal), 0, 0);
    cx.restore();
  };
  const restart = () => { countVal = ''; countAt = -9; audioLog.length = 0; ends.length = 0; reset(); running = true; };
  // dry run: physics only, no drawing; tells the generator if this seed makes a good video
  window.__simulate = () => { restart(); while (running && vidT < 120) advance(1, false); return { quality, seconds: +vidT.toFixed(2) }; };
  window.__frame = (t, q = 0.92) => {
    if (t === 0 || (!running && !finished)) restart();
    while (running && vidT < t) advance(1, false);
    syncMeshes(); updateCamera(); render();
    cx.drawImage(canvas, 0, 0, W, H); drawCounter();
    return ov.toDataURL('image/jpeg', q);
  };
  window.__state = () => ({ vidT, finished, events: audioLog.length, quality });
  window.__audio = async (dur) => {
    const SR = 48000, OC = new OfflineAudioContext(2, Math.ceil(dur * SR), SR);
    const comp = OC.createDynamicsCompressor();
    comp.threshold.value = -14; comp.knee.value = 12; comp.ratio.value = 4; comp.attack.value = 0.002; comp.release.value = 0.12;
    const m = OC.createGain(); m.gain.value = CFG.volume; m.connect(comp); comp.connect(OC.destination);
    for (const ev of audioLog) if (ev.t < dur) wire(OC, m, ev, ev.t);
    const out = await OC.startRendering();
    const L = out.getChannelData(0), R = out.getChannelData(1), n = L.length;
    const buf = new ArrayBuffer(44 + n * 4), dv = new DataView(buf);
    const str = (o, s) => { for (let i = 0; i < s.length; i++) dv.setUint8(o + i, s.charCodeAt(i)); };
    str(0, 'RIFF'); dv.setUint32(4, 36 + n * 4, true); str(8, 'WAVE'); str(12, 'fmt ');
    dv.setUint32(16, 16, true); dv.setUint16(20, 1, true); dv.setUint16(22, 2, true); dv.setUint32(24, SR, true);
    dv.setUint32(28, SR * 4, true); dv.setUint16(32, 4, true); dv.setUint16(34, 16, true); str(36, 'data'); dv.setUint32(40, n * 4, true);
    for (let i = 0, o = 44; i < n; i++, o += 4) {
      dv.setInt16(o, Math.max(-1, Math.min(1, L[i])) * 32767, true); dv.setInt16(o + 2, Math.max(-1, Math.min(1, R[i])) * 32767, true);
    }
    const u8 = new Uint8Array(buf); let bin = '';
    for (let i = 0; i < u8.length; i += 0x8000) bin += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000));
    return btoa(bin);
  };
  (async () => {   // decode the sound bank offline (no AudioContext / user gesture needed)
    const OC = new OfflineAudioContext(2, 48000, 48000);
    for (const [k, list] of Object.entries(BANK)) {
      buffers[k] = [];
      for (const b64 of list) buffers[k].push(await OC.decodeAudioData(Uint8Array.from(atob(b64), (c) => c.charCodeAt(0)).buffer));
    }
    window.__autoReady = true;
  })();
}

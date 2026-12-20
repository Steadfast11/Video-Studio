// every object the domino generator can use: [id, label, height m, file, parts, rotation, sound, kind]
import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
const ph = (a) => `ph/${a}/${a}.gltf`, ov = (a) => `ov/${a}.glb`;
export const CATALOG = [
  ['match', 'Match', .045, '', '', [0, 0, 0], 'wood', 'tiny'], ['matchbox', 'Matchbox', .056, ov('matchbox'), '', [0, 90, 90], 'wood', 'tiny'],
  ['queen', 'Chess queen', .098, ov('queen'), '', [0, 0, 0], 'stone', 'small'], ['phone', 'Phone', .147, ov('phone'), '', [0, 90, 0], 'glass', 'small'], ['alarm', 'Alarm clock', .174, ph('alarm_clock_01'), '', [0, -90, 0], 'metal', 'small'],
  ['horse', 'Horse figurine', .22, ph('horse_statue_01'), '', [0, 90, 0], 'stone', 'small'], ['book', 'Encyclopedia', .237, ph('book_encyclopedia_set_01'), '#0', [0, 0, 0], 'wood', 'small'], ['duck', 'Rubber duck', .286, ph('rubber_duck_toy'), '', [0, -90, 0], 'wood', 'small'], ['lantern', 'Oil lantern', .294, ph('Lantern_01'), '', [0, 90, 0], 'metal', 'small'],
  ['wine', 'Wine bottle', .33, ph('wine_bottles_01'), '#1', [0, 90, 0], 'glass', 'small'], ['nutcracker', 'Nutcracker', .38, ov('nutcracker'), '', [0, -90, 0], 'wood', 'small'], ['microscope', 'Microscope', .4, ph('vintage_microscope'), '', [0, 90, 0], 'metal', 'small'], ['jerrycan', 'Jerrycan', .455, ph('metal_jerrycan'), '', [0, 90, 0], 'metal', 'small'],
  ['tv', 'Old TV', .457, ph('Television_01'), '', [0, 90, 0], 'metal', 'small'], ['bust', 'Marble bust', .515, ph('marble_bust_01'), '', [0, -90, 0], 'stone', 'small'], ['gas', 'Gas bottle', .554, ph('propane_tank'), '', [0, 0, 0], 'metal', 'small'], ['gnome', 'Garden gnome', .6, ph('garden_gnome'), '', [0, -90, 0], 'stone', 'small'], ['tyre', 'Tyre', .6, ph('old_tyre'), '', [0, 90, 0], 'wood', 'small'], ['extinguisher', 'Fire extinguisher', .66, ph('korean_fire_extinguisher_01'), '', [0, -90, 0], 'metal', 'small'],
  ['hydrant', 'Fire hydrant', .8, ph('fire_hydrant'), 'x+', [0, 90, 0], 'metal', 'medium'], ['winebarrel', 'Wine barrel', .87, ph('wine_barrel_01'), '', [0, 0, 0], 'wood', 'medium'], ['barrel', 'Oil drum', .88, ph('Barrel_01'), '', [0, -90, 0], 'metal', 'medium'], ['guitar', 'Guitar', 1.05, ov('guitar'), '', [0, -90, 0], 'wood', 'medium'],
  ['arcade', 'Arcade machine', 1.75, ov('arcade'), '', [0, 180, 0], 'wood', 'medium'], ['vending', 'Vending machine', 1.9, ov('vending'), '', [0, 180, 0], 'metal', 'medium'], ['clock', 'Grandfather clock', 2.19, ph('vintage_grandfather_clock_01'), '', [0, 90, 0], 'wood', 'medium'], ['cabinet', 'Gothic cabinet', 2.36, ph('GothicCabinet_01'), '', [0, 90, 0], 'wood', 'medium'], ['booth', 'Phone box', 2.5, ov('booth'), '', [0, 0, 0], 'metal', 'medium'],
  ['door', 'Castle door', 2.96, ph('large_castle_door'), '', [0, 90, 0], 'wood', 'medium'], ['traffic', 'Traffic light', 3.3, ov('traffic'), '', [0, -90, 0], 'metal', 'medium'], ['lamp', 'Street lamp', 3.87, ph('street_lamp_01'), '', [0, 0, 0], 'metal', 'medium'],
  ['giraffe', 'Giraffe statue', 5.5, ov('giraffe'), '', [0, 90, 0], 'stone', 'large'], ['container', 'Shipping container', 6.06, ov('container'), '', [0, 0, 90], 'metal', 'large'], ['buoy', 'Sea marker', 6.84, ph('lateral_sea_marker'), '', [0, 0, 0], 'metal', 'large'], ['moai', 'Moai', 9.8, ov('moai'), '', [0, -90, 0], 'stone', 'large'], ['bus', 'School bus', 10.8, ov('bus'), '', [-90, 0, 0], 'metal', 'large'], ['apartment', 'Apartment block', 21, ov('apartment'), '', [0, 0, 0], 'stone', 'large'],
  ['ship', 'Sailing ship', 32, ph('dutch_ship_large_01'), '', [0, 90, 0], 'wood', 'large'], ['lighthouse', 'Lighthouse', 35, ov('lighthouse'), '', [0, 0, 0], 'stone', 'large'], ['shuttle', 'Space Shuttle', 37, ov('shuttle'), '', [-90, 90, 0], 'metal', 'large'], ['watertower', 'Water tower', 45, ov('watertower'), '', [0, 0, 0], 'metal', 'large'], ['pisa', 'Leaning Tower of Pisa', 56, ov('pisa2'), '', [0, 180, 0], 'stone', 'landmark'],
  ['ferris', 'Ferris wheel', 65, ov('ferris'), '', [0, 90, 0], 'metal', 'landmark'], ['falcon', 'Falcon 9', 70, ov('falcon'), '', [0, 0, 0], 'metal', 'landmark'], ['liberty', 'Statue of Liberty', 93, ov('liberty'), '', [0, 90, 0], 'metal', 'landmark'], ['bigben', 'Big Ben', 96, ov('bigben'), '', [0, 0, 0], 'stone', 'landmark'], ['starship', 'Starship', 121, ov('starship'), '', [0, 90, 0], 'metal', 'landmark'], ['turbine', 'Wind turbine', 150, ov('turbine'), '', [0, 90, 0], 'metal', 'landmark'],
  ['hirise', 'Residential tower', 180, ov('hirise2'), '', [0, 0, 0], 'stone', 'landmark'], ['needle', 'Space Needle', 184, ov('needle'), '', [0, 0, 0], 'metal', 'landmark'], ['tvtower', 'TV tower', 250, ov('tvtower'), '', [0, 0, 0], 'stone', 'landmark'], ['eiffel', 'Eiffel Tower', 330, ov('eiffel2'), '', [0, 0, 0], 'metal', 'landmark'], ['burj', 'Burj Khalifa', 828, ov('burj'), '', [0, 0, 0], 'metal', 'landmark'],
].map(([id, label, h, file, part, rot, snd, kind]) => ({ id, label, h, file, part, rot, snd, kind }));
const H = path.dirname(fileURLToPath(import.meta.url));
fs.writeFileSync(path.join(H, 'catalog.json'), JSON.stringify(CATALOG));
export const SKIES = { noon: 'kloofendal_48d_partly_cloudy_puresky', clear: 'kloofendal_43d_clear_puresky', afternoon: 'qwantani_puresky', evening: 'kloppenheim_06_puresky', sunset: 'belfast_sunset_puresky' };
export const PLACES = ['city', 'desert', 'snow', 'field'];
const R = Math.random, pick = (a) => a[Math.floor(R() * a.length)];
// a new recipe: where, when, what starts it, what ends it, and a ladder of objects in between (each 1.05-2.95x the last)
export function recipe(opt = {}, history = []) {
  const recent = new Set(history.slice(-3).flatMap((h) => h.ids || [])), last = history[history.length - 1] || {};
  const by = Object.fromEntries(CATALOG.map((c) => [c.id, c])); let best = null, bs = -1e9;
  for (let t = 0; t < 400; t++) {
    const end = by[opt.end] || pick(CATALOG.filter((c) => c.h >= (opt.minEnd || 90) && c.id !== last.end)), start = by[opt.start] || pick(CATALOG.filter((c) => c.h < .3 && c.h < end.h)), n = +opt.count || Math.round(12 + R() * 8);
    const ids = [start.id]; let h = start.h; const step = Math.pow(end.h / start.h, 1 / (n - 1));
    while (h < end.h) { if (end.h / h <= 2.95 && (ids.length >= n - 1 || end.h / h < step * 1.2)) { ids.push(end.id); break; }
      const c = CATALOG.filter((x) => x.h > h * 1.03 && x.h <= h * 2.95 && x.h < end.h); if (!c.length) { if (end.h / h <= 3) ids.push(end.id); break; }
      const w = c.map((x) => Math.exp(-((Math.log(x.h / h / step)) ** 2) * 6) * (recent.has(x.id) ? .25 : 1) * (.4 + R())); ids.push(c[w.indexOf(Math.max(...w))].id); h = by[ids[ids.length - 1]].h; }
    if (ids[ids.length - 1] !== end.id) continue;
    const sc = -ids.filter((i) => recent.has(i)).length - Math.abs(ids.length - n) * .6 + R(); if (sc > bs) { bs = sc; best = { ids, start: start.id, end: end.id }; }
  }
  if (!best) throw new Error('No chain fits these limits: pick a start smaller than the end');
  const place = opt.place || pick(PLACES.filter((p) => p !== last.place)), time = opt.time || pick(Object.keys(SKIES).filter((s) => s !== last.time));
  return { ...best, place, time, sky: SKIES[time], seed: Math.floor(R() * 1e6), angle: +(R() * .75 - .12).toFixed(2), swing: +(R() * 6.28).toFixed(2), low: +(R() * .9).toFixed(2), pace: +(+opt.pace || .85 + R() * .3).toFixed(2), sunaz: Math.round(20 + R() * 40) };
}
if (process.argv[1] === fileURLToPath(import.meta.url)) console.log(JSON.stringify(recipe(Object.fromEntries(process.argv.slice(2).map((a) => a.split('=')))), null, 1));

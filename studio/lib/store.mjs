import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url';
export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..'), DATA = process.env.STUDIO_DATA || path.join(ROOT, 'data'), LIB = process.env.STUDIO_LIBRARY || path.join(ROOT, 'library');
fs.mkdirSync(DATA, { recursive: true }); fs.mkdirSync(LIB, { recursive: true });
const F = path.join(DATA, 'db.json'), blank = { videos: [], jobs: [], history: {}, approvals: [], chat: [], chatSession: null, settings: { slotsAuto: true, slots: { short: ['04:00'], long: ['05:00'] }, longDays: [6, 0], privacy: 'private', model: 'sonnet', autoText: true, autopilot: { on: false, perDay: 1, longPerWeek: 2, types: [], approve: true, post: false } } };
let db = blank; if (fs.existsSync(F)) { db = { ...blank, ...JSON.parse(fs.readFileSync(F, 'utf8')) }; db.settings = { ...blank.settings, ...db.settings }; }
export { db };
let t = null; export const flush = () => { clearTimeout(t); t = null; fs.writeFileSync(F + '.tmp', JSON.stringify(db, null, 1)); fs.renameSync(F + '.tmp', F); };
const subs = new Set(); export const subscribe = (f) => { subs.add(f); return () => subs.delete(f); };
export const emit = (type, data) => { for (const f of subs) f(type, data); };
export const save = (type, data) => { if (!t) t = setTimeout(flush, 250); if (type) emit(type, data); };
export const uid = (p) => p + Date.now().toString(36) + Math.random().toString(36).slice(2, 5);
export const video = (id) => { const v = db.videos.find((x) => x.id === id); if (!v) throw new Error('No video with id ' + id); return v; };
export const vdir = (id) => path.join(LIB, id);

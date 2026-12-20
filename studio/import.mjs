// node import.mjs engine file.mp4 recipe.json   brings a finished video into the library (studio must be closed)
import fs from 'node:fs'; import path from 'node:path'; import { db, flush, uid, vdir } from './lib/store.mjs'; import { finish } from './lib/queue.mjs';
const [, , engine, f, rf] = process.argv, v = { id: uid('v'), engine, recipe: JSON.parse(fs.readFileSync(rf)), status: 'new', created: Date.now(), edited: false }; fs.mkdirSync(vdir(v.id), { recursive: true }); fs.copyFileSync(f, path.join(vdir(v.id), 'source.mp4'), fs.constants.COPYFILE_FICLONE);
await finish(v, { procs: new Set(), stage() {} }); db.videos.unshift(v); (db.history[engine] ??= []).push(v.recipe); flush(); console.log(v.id, v.text.title, v.check.warnings); process.exit(0);

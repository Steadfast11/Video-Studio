import fs from 'node:fs';
import path from 'node:path';
import {vdir} from './store.mjs';
import {join} from './media.mjs';
import {creditsFor} from './text.mjs';
import {TYPES} from '../../domino/lab/types.mjs';
import {studyEngines} from './study-render.mjs';

// Keep legacy metadata for saved projects. Only studies accept new orders.
const archived=[...TYPES,{id:'domino',name:'Domino world'},{id:'plate',name:'Splitting plate'}];
export const ENGINES={
 ...studyEngines,
 ...Object.fromEntries(archived.map(({id,name})=>[id,{id,name,hidden:true,retired:'Archive',options:[],kinds:[]}])),
  compile: { id: 'compile', name: 'Join videos', hidden: true, about: 'Puts the videos you picked into one long wide video. Also the file for a 24/7 live stream.', kinds: ['long'], options: [], plan: (o) => ({ kind: 'long', recipe: { ids: o.ids } }),
    async make(v, c) { const src = v.recipe.ids.map(c.find), files = src.map((x) => c.file(x)); c.stage('render', 0); const at = await join(files, path.join(vdir(v.id), 'source.mp4'), [1920, 1080], { procs: c.procs, p: (p) => c.stage('render', p) }); v.recipe = { ids: src.map((x) => x.id), parts: src.map((x, i) => ({ id: x.id, title: x.text.title, at: at[i] })), credits: [...new Set(src.flatMap(creditsFor))] }; } },
};

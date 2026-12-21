import assert from 'node:assert/strict';
import {ids,planStudy,copyFor} from '../lib/studies.mjs';
for(const id of ids){
 const a=planStudy(id,{seed:0});
 assert.deepEqual(a,planStudy(id,{seed:0}));
 assert.notEqual(planStudy(id,{},[a.recipe]).recipe.steps[0].signature,a.recipe.steps[0].signature);
 for(const kind of ['short','long']){
  const r=planStudy(id,{kind,seed:123}).recipe;
  const duration=r.steps.length*r.seconds;
  assert(kind==='long'?duration>=480&&duration<=720:duration>=15&&duration<=40);
  assert.equal(new Set(r.steps.map(s=>s.id)).size,kind==='long'?17:1);
  assert(copyFor(r).titles.length>=3);
  for(const p of new Set(r.steps.map(x=>x.id))){
   const group=r.steps.filter(x=>x.id===p);
   assert.equal(new Set(group.map(x=>x.value)).size,group.length);
   assert.equal(new Set(group.map(({label,value,...rest})=>JSON.stringify(rest))).size,1);
  }
 }
}
console.log('PASS controlled variables, reproducibility, duration, chapters and titles');

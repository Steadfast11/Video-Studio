import {db} from './store.mjs';
export async function direct(engine,job,history){
 if(!engine?.plan)throw Error('Archived video type');
 const previous=db.videos.filter(v=>v.recipe?.type==='study').map(v=>v.recipe);
 const selected=engine.plan(job.opts||{},history.concat(previous));
 if(selected.recipe.type==='study'){
  const r=selected.recipe;
  selected.selection={seed:r.seed,experiments:r.parts.length,stages:r.steps.length};
 }
 return selected;
}
export function storyWarnings(v){
 if(v.recipe?.type!=='study')return legacyWarnings(v);
 const warnings=[...(v.facts?.warnings||[])];
 const long=v.kind==='long', parts=v.recipe.parts;
 if(long&&(v.dur<480||v.dur>720||new Set(parts.map(p=>p.title)).size!==parts.length))warnings.push('Check showcase');
 if(!long&&(v.dur<15||v.dur>40))warnings.push('Check Short duration');
 return warnings;
}

// Historical library checks only.
export function evaluate(type, result) {
  const {dur, facts:f, events} = result;
  if (!(dur>2) || !f || !events?.length) return -Infinity;
  if (type==='tower') return f.winner && dur>=360 && dur<=720 ? 100-Math.abs(dur-488)/4 : -Infinity;
  if (type==='race' && (!f.winner || !f.finishes?.length)) return -Infinity;
  if (type==='arena' && !f.winner) return -Infinity;
  if (type==='rings' && !f.mode) return -Infinity;
  if (type==='merge' && !(f.best>=f.goal)) return -Infinity;
  const beats = new Set(events.filter(e=>e.v>=.13).map(e=>Math.floor(e.t)));
  const rounds = f.races || 1;
  const target = ({race:rounds>1?28:17, arena:14, rings:12, merge:28})[type];
  const pacing = 1-Math.min(1,Math.abs(dur/rounds-target)/target);
  let score = 30*pacing + 15*Math.min(1,beats.size/dur);
  if (type==='race') {
    const close = f.margins.reduce((s,t)=>s+(t<0?0:Math.exp(-t/.4)),0);
    score += (32*close + 2*f.passes.reduce((s,n)=>s+Math.min(9,n),0) - 4*f.recoveries)/rounds;
  }
  if (type==='arena') score += 2*new Set(events.map(e=>e.s)).size;
  return score;
}

function legacyWarnings(v) {
  const f=v.facts||{}, r=v.recipe||{}, warnings=[];
  if (v.engine==='race') {
    if (!f.winner || f.finishes?.length!==r.heats) warnings.push('Incomplete race');
    else if (v.dur-f.finishes.at(-1)>4) warnings.push('Long wait after the finish');
  }
  if (v.engine==='arena' && !f.winner) warnings.push('No winner');
  if (v.engine==='merge' && !(f.best>=r.goal)) warnings.push('Merge target missed');
  if (v.engine==='rings' && (!f.mode || (r.mode==='grow' && !f.bounces))) warnings.push('Ring challenge unfinished');
  if (r.limit && v.dur>=r.limit) warnings.push('Simulation reached its time limit');
  return warnings;
}

// Trial runs use the same scene, seed, physics clock and aspect ratio as the final render.
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { ROOT } from './store.mjs';
import { run } from './media.mjs';
import { alike } from '../../domino/lab/types.mjs';

const world = path.resolve(ROOT, '../domino');
const godot = process.env.GODOT || ['/Applications/Godot.app/Contents/MacOS/Godot','/opt/homebrew/bin/godot'].find(x=>fs.existsSync(x)) || 'godot';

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

async function trial(recipe, kind, ctx, dir) {
  const chain=path.join(dir,'recipe.json'), result=path.join(dir,'events.json');
  fs.rmSync(result,{force:true});
  fs.writeFileSync(chain,JSON.stringify(recipe));
  let scriptError;
  await run(godot,['--headless','--path',world,'--fixed-fps','60','--quit-after',String(Math.ceil(60*(recipe.limit+6))),'res://lab.tscn'],{
    procs:ctx.procs, timeout:recipe.type==='tower'?240000:kind==='long'?90000:30000, cwd:world,
    env:{CHAIN:chain,OUT:dir,FPS:'60',SIZE:kind==='short'?'1080x1920':'1920x1080'},
    line:l=>{ if(l.includes('SCRIPT ERROR')) scriptError=l; }
  });
  if (scriptError) throw Error(scriptError);
  return JSON.parse(fs.readFileSync(result,'utf8'));
}

export async function direct(engine, job, history, ctx) {
  const plan=()=>engine.plan(job.opts||{},history);
  const first=plan(), type=first.recipe.type;
  if (!(job.daily && type==='tower') && !['race','arena','rings','merge'].includes(type)) return first;
  const fast=first.kind==='short' && (type==='race'||type==='arena'||(type==='rings' && first.recipe.mode==='grow'));
  const count=job.auto && fast ? 100 : first.kind==='long'?2:4;
  const dir=fs.mkdtempSync(path.join(os.tmpdir(),'studio-scout-'));
  const recent=history.filter(r=>r.type===type).slice(-8);
  let best, high=-Infinity, valid=0;
  try {
    for (let i=0;i<count;i++) {
      if (ctx.cancelled?.()) throw Error('stopped');
      const candidate=i?plan():first;
      const r=candidate.recipe;
      if (type==='rings') r.mode=first.recipe.mode;
      const result=await trial(r,candidate.kind,ctx,dir);
      const similarity=Math.max(0,...recent.map(old=>alike(type,r,old)));
      const score=evaluate(type,result)-25*similarity;
      if (Number.isFinite(score)) valid++;
      if (score>high) { best=candidate; high=score; }
      ctx.stage('idea',(i+1)/count);
      if (i===0 || (i+1)%10===0) ctx.log('Physics previews: '+(i+1)+'/'+count);
    }
    if (!best) throw Error('No complete outcome in '+count+' trials');
    best.selection={trials:count,valid,score:+high.toFixed(2)};
    return best;
  } finally { fs.rmSync(dir,{recursive:true,force:true}); }
}

export function storyWarnings(v) {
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

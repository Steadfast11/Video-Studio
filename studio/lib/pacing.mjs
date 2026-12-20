import path from 'node:path';
import { FF, run, renderEdit, master, probe } from './media.mjs';

// Measure at 6 fps. A small fast object must count even on a large blank background.
export function slowSpans(pixels,duration,events=[]) {
  const step=96*160, spans=[];
  let start=0;
  const check=end=>{
    const from=start+.45, to=end-.45;
    if(to-from>1.6 && !events.some(e=>e.v>.12 && e.t>=from && e.t<=to))
      spans.push([+from.toFixed(3),+to.toFixed(3)]);
    start=end;
  };
  for(let frame=1;frame<Math.floor(pixels.length/step);frame++) {
    let changed=0;
    for(let i=frame*step;i<(frame+1)*step;i++){
      if(Math.abs(pixels[i]-pixels[i-step])>12 && ++changed>=7) break;
    }
    if(changed>=7) check(frame/6);
  }
  check(duration);
  return spans;
}

export async function pace(v,file,info,ctx,events) {
  if (v.kind!=='short'||info.dur<10||info.dur>180||!info.audio||
      ['pendulum','planets','war','scale','race','rings','arena'].includes(v.engine)) return;
  const pixels=await run(FF,['-v','error','-i',file,'-an','-vf','fps=6,scale=96:160,format=gray','-f','rawvideo','-'],
    {capture:true,procs:ctx.procs});
  const spans=slowSpans(pixels,info.dur,events);
  if (!spans.length) return;
  if(spans.length>6 || spans.reduce((a,[s,e])=>a+e-s,0)>info.dur*.4) {
    v.pacingWarning='Too much still footage. Review before posting.';
    return;
  }
  const clips=[];
  let last=0;
  for (const [a,b] of spans) {
    clips.push({in:last,out:a,speed:1,vol:1},{in:a,out:b,speed:2,vol:1});
    last=b;
  }
  clips.push({in:last,out:info.dur,speed:1,vol:1});
  const edit={clips,auto:true,crop:'none',texts:[],fade:false};
  const dst=path.join(path.dirname(file),'edited.mp4');
  await renderEdit(file,dst,edit,info,{procs:ctx.procs});
  const levels=await master(dst,ctx);
  const out=await probe(dst);
  if (out.audio && out.dur<info.dur && levels.peak!=null && levels.peak<=-1) {
    v.edited=true;
    v.edit=edit;
    return {file:dst,levels};
  }
}

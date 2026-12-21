import fs from 'node:fs';
import path from 'node:path';
import {ROOT,vdir} from './store.mjs';
import {run,FF,probe} from './media.mjs';
import {formats,ids,planStudy} from './studies.mjs';

const write=(file,data)=>fs.writeFileSync(file,JSON.stringify(data));
export function validStep(s,test){
 const number=test.id==='cloth'?s.faces:['brushes','grass','cubes'].includes(test.id)?s.count:test.value;
 return s.label===test.label&&!s.errors&&Number.isFinite(s.peak)&&s.peak>0&&number===test.value&&
   (!Object.hasOwn(s,'parameter')||s.parameter===test.value);
}
export async function makeStudy(v,c,preview=false){
 const started=Date.now(),d=vdir(v.id),r=v.recipe,long=v.kind==='long';
 fs.mkdirSync(d,{recursive:true});
 const size=preview?(long?'320x180':'180x320'):(long?'1920x1080':'1080x1920'),fps=preview?24:60;
 const parts=r.parts, events=[],facts={steps:[],marks:[],stills:[],warnings:[],chapters:undefined};
 const tmp=path.join(d,'segments'),st=path.join(d,'stills');
 fs.mkdirSync(tmp,{recursive:true});fs.mkdirSync(st,{recursive:true});
 write(path.join(d,'recipe.json'),r);
 const manifest=[];
 for(const [i,part] of parts.entries()){
  if(c.cancelled())throw Error('Stopped');
  const at=part.at,until=parts[i+1]?.at??r.steps.length*r.seconds;
  const steps=r.steps.slice(at/r.seconds,until/r.seconds);
  const folder=long?path.join(tmp,String(i)):d;
  fs.mkdirSync(folder,{recursive:true});
  const file=path.join(folder,'source.mp4'),report=path.join(folder,'source.events.json'),chain=path.join(folder,'recipe.json');
  if(long)write(chain,{...r,steps,parts:[part],limit:until-at+1});
  if(!fs.existsSync(file)||!fs.existsSync(report)){
   await run(process.execPath,[path.join(ROOT,'../domino/render.mjs'),'--out',folder,'--name','source','--chain',chain,'--size',size,'--fps',String(fps)],{procs:c.procs,line:l=>{
    if(l.includes('maximum resident set size'))facts.peakRssBytes=Math.max(facts.peakRssBytes||0,parseInt(l.trim(),10));
    if(/SCRIPT ERROR|ERROR:/.test(l))facts.warnings.push(l.slice(0,120));
    if(!l.startsWith('@')){if(/error|warning/i.test(l))c.log(l);return;}
    const j=JSON.parse(l.slice(1));
    if(j.stage==='render')c.stage('render',(i+j.p)/parts.length,j.f&&at*fps+j.f);
    else if(j.stage==='soundcheck'){c.log(l);facts.warnings.push(...(j.warnings||[]));}
    else if(!long&&['encode','sound'].includes(j.stage))c.stage(j.stage,j.p);
   }});
  }
  const data=JSON.parse(fs.readFileSync(report));
  if(Math.abs(data.dur-(until-at))>.04||data.facts.steps.length!==steps.length)throw Error('Incomplete simulation');
  for(const [k,s] of data.facts.steps.entries()){
   const test=steps[k];
   if(!validStep(s,test))facts.warnings.push(test.id+' — check '+test.label);
   facts.steps.push({...s,t:at+s.t});
  }
  for(const e of data.events)events.push({...e,t:e.t+at});
  for(const m of data.facts.marks)facts.marks.push({...m,t:m.t+at});
  for(const s of data.facts.stills){
   const f=long?i+'_'+s.f:s.f;
   if(long)fs.copyFileSync(path.join(folder,'stills',s.f),path.join(st,f));
   facts.stills.push({...s,f,t:s.t+at});
  }
  manifest.push('file '+i+'/source.mp4','duration '+(until-at));
 }
 const out=path.join(d,'source.mp4');
 if(long){
  c.stage('sound',1);c.stage('encode',0);
  fs.writeFileSync(path.join(tmp,'list.txt'),manifest.join('\n')+'\n');
  await run(FF,['-v','error','-y','-f','concat','-safe','1','-i',path.join(tmp,'list.txt'),'-c:v','copy','-af','aresample=async=1:first_pts=0','-c:a','aac','-b:a','256k','-movflags','+faststart',out],{procs:c.procs});
 }
 const meta=await probe(out);
 if(meta.fps!==fps||meta.w+'x'+meta.h!==size||!meta.audio||Math.abs(meta.dur-r.steps.length*r.seconds)>.1)throw Error('Invalid showcase stream');
 facts.seconds=(Date.now()-started)/1000;
 const py='/Library/Frameworks/Python.framework/Versions/3.12/bin/python3';
 const report=path.join(d,'source.events.json');
 write(report,{facts,events,dur:meta.dur,type:'study'});
 const qc=JSON.parse(String(await run(process.env.STUDIO_PYTHON||(process.platform==='win32'?'python':fs.existsSync(py)?py:'python3'),[path.join(ROOT,'lib/study-check.py'),out,report,String(r.seconds),FF],{capture:true,procs:c.procs})));
 facts.qa=qc;facts.warnings.push(...qc.warnings);
 write(report,{facts,events,dur:meta.dur,type:'study'});
 v.facts=facts;
 fs.rmSync(tmp,{recursive:true,force:true});
}
export const studyEngines=Object.fromEntries(ids.map(id=>[id,{
 id,name:formats[id][0],about:formats[id][1].join(' · ')+(formats[id][3]||'')+' — one controlled variable per run.',
 time:'Short or 17-experiment showcase',kinds:['short','long'],
 options:[{key:'kind',label:'Format',values:[{v:'short',t:'Short · 9:16'},{v:'long',t:'Showcase · 16:9'}]},{key:'seed',label:'Seed',values:[]}],
 plan:(opts,h)=>planStudy(id,opts,h),make:makeStudy
}]));

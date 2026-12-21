import {randomInt} from 'node:crypto';
const percent=[0,25,50,75,100];
export const formats={
 softness:['Softness',percent,'Softness','%'],
 cubes:['Cube Multiplication',[1,8,64,512,4096,8000],'',' cubes'],
 pressure:['Hydraulic Press',[1,10,25,50,100],'Pressure'],
 elasticity:['Elasticity',percent,'Elasticity','%'],
 brushes:['Brush Density',[10,100,1000,10000,100000],'',' bristles'],
 grass:['Grass Simulation',[10,100,500,2500,10000],'',' blades'],
 cloth:['Cloth Resolution',[4,16,64,256,1024,16384],'',' faces'],
 magnets:['Magnetic Attraction',[1,2,4,8,16],'',' magnets'],
 angle:['Ramp Angle',[5,15,30,45,60],'Angle','°'],
 jelly:['Jelly Collision',percent,'Softness','%'],
 spiral:['Glass Spiral',[1,2,3,4,5],'',' turns'],
 gap:['Squeeze Through',[40,55,70,85,100],'Opening','%'],
 sharp:['Soft Body vs Spike',[10,25,45,65,85],'Tip radius','%'],
 materials:['Material Comparison',['Glass','Rubber','Steel','Jelly','Foam'],''],
 bendload:['Bending',[1,3,6,10,16],'Load',' kg'],
 stretch:['Stretching',[1,3,6,10,16],'Load',' kg'],
 fracture:['Breaking Wall',[1,3,8,20,50],'Mass',' kg'],
 fieldstrength:['Magnet Strength',[1,3,6,12,24],'Field','×']
};
export const ids=Object.keys(formats);
export function planStudy(id,options={},history=[]){
 const fixed=options.seed!==undefined&&options.seed!=='';
 const long=options.kind==='long';
 const used=new Set(history.flatMap(r=>r.steps?.map(s=>s.signature)||[]));
 for(let attempt=0;attempt<80;attempt++){
  const seed=fixed?Number(options.seed):randomInt(1,2147483647);
  if(!Number.isSafeInteger(seed)||seed<0||seed>2147483647)throw Error('Invalid seed');
  let state=seed;
  const rand=()=>((state=(Math.imul(1664525,state)+1013904223)>>>0)/4294967296);
  const choose=a=>a[Math.floor(rand()*a.length)];
  const order=[id],pool=ids.filter(x=>x!==id);
  if(long)while(order.length<17)order.push(pool.splice(Math.floor(rand()*pool.length),1)[0]);
  const seconds=long?6:4;
  const steps=[],parts=[];
  for(const name of order){
   const [title,values,key,suffix='']=formats[name];
   parts.push({title,at:steps.length*seconds});
   const radius=.72+rand()*.16,mass=.82+.35*rand(),drop=1.72+rand()*.62;
   const shape=choose([2,3,4]), layout=choose([0,1,2]), finish=choose(['lacquer','satin','pearl','marble']);
   const color=choose(['f59a27','0c96da','03b5a6','f05b49','7160ea','efb536']);
   const bg=choose(['decfb9','b8cdd5','c3d6ca','dccad2','dbd9d2']);
   const geometry=['softness','jelly','materials','elasticity','gap'].includes(name)?shape:0;
   const signature=[name,geometry,layout,Math.round(mass*30),Math.round(drop*10),Math.round(radius*30)].join('/');
   const friction=.24+rand()*.3, restitution=.16+rand()*.09;
   const group={id:name,friction,restitution,seed:Math.floor(rand()*1e9),radius,mass,drop,color,bg,shape,layout,finish,signature};
   for(const value of values)steps.push({...group,value,label:[key,String(value).concat(value===1?suffix.replace(/s$/,''):suffix)].filter(Boolean).join('  ')});
  }
  if(!fixed&&steps.some(x=>used.has(x.signature)))continue;
  return {kind:long?'long':'short',recipe:{type:'study',seed,seconds,steps,parts,limit:steps.length*seconds+1}};
 }
 throw Error('No fresh experiment');
}
export function copyFor(r){
 const first=r.steps[0],end=r.steps.at(-1),long=r.parts.length>1;
 const title=r.parts[0].title, range=first.label+' → '+end.label;
 return long?{titles:[r.parts.length+' Satisfying Physics Experiments in 3D',title+' and '+(r.parts.length-1)+' More Physics Tests','What Changes When You Adjust One Variable?'],desc:r.parts.map(x=>x.title).join(' · ')+'\n\n3D simulations with impact sounds. #physics #satisfying',tags:['3d simulation','physics','asmr','satisfying']}:
 {titles:[title+' | '+range,title+' in '+r.steps.length+' Steps','How Does '+title+' Change the Result?'],desc:title+'\n'+r.steps.map(x=>x.label).join(' · ')+'\n\nOne variable changes in each run. #physics #asmr #shorts',tags:[title,'3d simulation','physics','asmr','satisfying']};
}

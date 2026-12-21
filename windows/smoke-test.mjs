import fs from 'node:fs';import path from 'node:path';import net from 'node:net';import {spawn} from 'node:child_process';import {root,config,runtimeEnv} from './runtime.mjs';
const c=JSON.parse(fs.readFileSync(config,'utf8')),env=runtimeEnv(c);
for(const key of ['GODOT','FFMPEG','FFPROBE','CHROME','STUDIO_PYTHON'])if(!fs.existsSync(env[key]))throw Error('Missing '+key);
const port=await new Promise((ok,no)=>{const s=net.createServer();s.once('error',no);s.listen(0,'127.0.0.1',()=>{const n=s.address().port;s.close(()=>ok(n));});});
env.PORT=String(port);
const server=spawn(process.execPath,[path.join(root,'studio','server.mjs')],{cwd:path.join(root,'studio'),env,stdio:'inherit'});
try{
 let ready=false;for(let i=0;i<60;i++){if(server.exitCode!==null)throw Error('Backend exited prematurely');try{const r=await fetch('http://127.0.0.1:'+port+'/',{signal:AbortSignal.timeout(1000)});if(r.ok&&(await r.text()).includes('Video Studio')){ready=true;break;}}catch{}await new Promise(r=>setTimeout(r,500));}
 if(!ready)throw Error('Backend failed health check');
 console.log('PASS Windows installed runtime and live Studio UI');
}finally{server.kill();}
// Verify the installed physics scripts and the bundled QA runtime without a GPU.
const {spawnSync}=await import('node:child_process');
for(const [exe,args] of [
 [env.STUDIO_PYTHON,['-c','import numpy, scipy, PIL, ast, pathlib; ast.parse(pathlib.Path("studio/lib/study-check.py").read_text(encoding="utf8"))']],
 [env.GODOT,['--headless','--path',path.join(root,'domino'),'--script','res://lab/study.gd','--check-only']]
]){
 const r=spawnSync(exe,args,{env,cwd:root,encoding:'utf8',timeout:60000});
 if(r.error||r.status!==0||/SCRIPT ERROR/.test(r.stderr+r.stdout))throw Error(String(r.error||'Physics smoke check failed')+' '+r.stderr+' '+r.stdout);
}
console.log('PASS installed physics scripts and Python runtime');
const {planStudy}=await import('../studio/lib/studies.mjs');
const {tmpdir}=await import('node:os');
const tmp=fs.mkdtempSync(path.join(tmpdir(),'studio-shot-'));
try{
 const chain=path.join(tmp,'study.json');
 fs.writeFileSync(chain,JSON.stringify(planStudy('softness',{seed:42}).recipe));
 const check=spawnSync(env.GODOT,['--headless','--path',path.join(root,'domino'),'--fixed-fps','24','res://lab.tscn'],{env:{...env,OUT:tmp,CHAIN:chain,SIZE:'180x320',FPS:'24'},encoding:'utf8',timeout:90000});
 if(check.status!==0||/SCRIPT ERROR/.test(check.stderr+check.stdout))throw Error('Simulation failed '+check.stderr);
 const {facts,events}=JSON.parse(fs.readFileSync(path.join(tmp,'events.json')));
 if(facts.steps.length!==5||!events.length||facts.steps.some(s=>s.errors||!(s.peak>0)))throw Error('Invalid softness simulation');
 console.log('PASS installed 5-stage physics simulation');
}finally{fs.rmSync(tmp,{recursive:true,force:true});}

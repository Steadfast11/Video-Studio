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

import fs from 'node:fs';import path from 'node:path';import net from 'node:net';import {spawn} from 'node:child_process';
import {root,config,runtimeEnv} from './runtime.mjs';
import {beforeLaunch,acquireLock} from '../updates/update.mjs';
if(process.platform!=='win32')throw Error('Use the Windows edition on Windows 11.');
acquireLock(root); await beforeLaunch(root);
if(!fs.existsSync(config))throw Error('Run Setup-Windows.cmd first.');
const c=JSON.parse(fs.readFileSync(config,'utf8')),env=runtimeEnv(c);
for(const name of ['STUDIO_PYTHON','GODOT','FFMPEG','FFPROBE','CHROME'])if(!fs.existsSync(env[name]))throw Error(name+' is missing. Run Setup-Windows.cmd again.');
const reserve=port=>new Promise((ok,no)=>{const s=net.createServer();s.once('error',no);s.listen(port,'127.0.0.1',()=>{const p=s.address().port;s.close(()=>ok(p));});});
let port;try{port=await reserve(4777)}catch{port=await reserve(0)}env.PORT=String(port);
const url='http://127.0.0.1:'+port+'/',backend=spawn(process.execPath,[path.join(root,'studio','server.mjs')],{cwd:path.join(root,'studio'),env,stdio:'inherit'});
backend.on('error',err=>{console.error(err.message);process.exitCode=1;});
let exited=false;backend.on('exit',code=>{exited=true;process.exitCode=code||0;});
const stop=()=>backend.kill();process.on('SIGINT',stop);process.on('SIGTERM',stop);
let online=false;for(let i=0;i<60&&!exited;i++){try{const r=await fetch(url,{signal:AbortSignal.timeout(1000)});if(r.ok){online=true;break;}}catch{}await new Promise(ok=>setTimeout(ok,500));}
if(!online){console.error('Studio did not start. Check the backend log above.');backend.kill();process.exitCode=1;}
else{
 console.log('Video Studio is ready: '+url+' (keep this console open)');
 const b=spawn(c.chrome,['--app='+url,'--window-size=1440,920'],{detached:true,stdio:'ignore'});b.on('error',()=>console.log('Open '+url+' in your browser.'));b.unref();
}

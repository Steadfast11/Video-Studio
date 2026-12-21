import fs from 'node:fs';import path from 'node:path';import {spawnSync} from 'node:child_process';import {fileURLToPath} from 'node:url';import readline from 'node:readline/promises';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..'),rl=readline.createInterface({input:process.stdin,output:process.stdout});
if(process.platform!=='darwin'||Number(process.versions.node.split('.')[0])<22)throw Error('macOS and Node.js 22+ required.');
const which=n=>{const r=spawnSync('/usr/bin/which',[n],{encoding:'utf8'});return r.status===0?r.stdout.trim():null;},exists=(...v)=>v.find(x=>x&&fs.existsSync(x));
async function executable(label,p){while(!p||!fs.existsSync(p)){p=(await rl.question(label+' executable path (Enter quits): ')).trim().replace(/^"|"$/g,'');if(!p)throw Error('Install '+label+' and run setup again.');}return p;}
function run(cmd,args,options={}){const r=spawnSync(cmd,args,{stdio:'inherit',...options});if(r.error||r.status!==0)throw Error(cmd+' failed: '+(r.error?.message||r.status));}
try{
 const c={godot:await executable('Godot 4.8',exists(process.env.GODOT,'/Applications/Godot.app/Contents/MacOS/Godot',which('godot'))),ffmpeg:await executable('FFmpeg',exists(process.env.FFMPEG,which('ffmpeg'))),ffprobe:await executable('FFprobe',exists(process.env.FFPROBE,which('ffprobe'))),chrome:await executable('Google Chrome',exists(process.env.CHROME,'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome')),claude:exists(process.env.CLAUDE_BIN,which('claude'))||null};
 const python=await executable('Python 3.12',exists('/Library/Frameworks/Python.framework/Versions/3.12/bin/python3',which('python3.12'),which('python3'))),venv=path.join(root,'.venv'),vp=path.join(venv,'bin','python3');
 if(!fs.existsSync(vp))run(python,['-m','venv',venv]);run(vp,['-m','pip','install','numpy','scipy','Pillow>=10.1']);run(which('npm')||'npm',['ci','--no-audit','--no-fund'],{cwd:path.join(root,'plate-asmr','auto')});
 run(c.godot,['--headless','--path',path.join(root,'domino'),'--script','res://lab/study.gd','--check-only']);
 for(const t of fs.readdirSync(path.join(root,'studio','tests')).filter(t=>t.endsWith('.mjs')))run(process.execPath,[path.join(root,'studio','tests',t)]);
 run(process.execPath,[path.join(root,'updates','update-regression.mjs')]);
 fs.writeFileSync(path.join(root,'macos','runtime.local.json'),JSON.stringify(c,null,2));console.log('Setup completed. Run Start-Video-Studio.command.');
}catch(e){console.error(e.message);process.exitCode=1;}finally{rl.close();}

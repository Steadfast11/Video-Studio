import fs from 'node:fs';import path from 'node:path';import readline from 'node:readline/promises';import {stdin,stdout} from 'node:process';
import {root,config,where,chrome,godot,consoleGodot,exists,checked,runtimeEnv,python312} from './runtime.mjs';
if(process.platform!=='win32') throw Error('This setup is intended for Windows 10 / 11.');
if(Number(process.versions.node.split('.')[0])<22) throw Error('Node.js 22+ is required.');
const rl=readline.createInterface({input:stdin,output:stdout});
async function executable(label,value){
 while(!value||!fs.existsSync(value)){value=(await rl.question(label+' executable path (or Enter to quit): ')).trim().replace(/^"|"$/g,''); if(!value)throw Error('Install '+label+' first, then rerun Setup.');}
 return value;
}
try{
 console.log('Video Studio Windows 10 / 11 — first time setup. No account or previous videos are included.');
 const c={godot:consoleGodot(await executable('Godot 4.8 console',godot())),ffmpeg:await executable('FFmpeg',exists(process.env.FFMPEG,where('ffmpeg.exe'))),ffprobe:await executable('FFprobe',exists(process.env.FFPROBE,where('ffprobe.exe'))),chrome:await executable('Chrome or Microsoft Edge',chrome()),claude:exists(process.env.CLAUDE_BIN,where('claude.exe'))||null};
 checked(c.godot,['--version']); checked(c.ffmpeg,['-version']); checked(c.ffprobe,['-version']);
 const python=python312(); if(!python)throw Error('Python 3.12 is missing. Rerun the one-click installer.');
 const venv=path.join(root,'.venv'), vp=path.join(venv,'Scripts','python.exe');
 if(!fs.existsSync(vp)) checked(python,['-m','venv',venv]);
 checked(vp,['-m','pip','install','--upgrade','pip']);
 checked(vp,['-m','pip','install','numpy','scipy','Pillow>=10.1']);
 if(!where('npm.cmd'))throw Error('Node.js npm is missing. Reinstall Node.js 22+.');
 checked('cmd.exe',['/d','/c','npm.cmd','ci','--no-audit','--no-fund'],{cwd:path.join(root,'plate-asmr','auto')});
 const env=runtimeEnv(c);
 console.log('Checking procedural physics scenes.');
 checked(c.godot,['--headless','--path',path.join(root,'domino'),'--script','res://lab/study.gd','--check-only'],{env});
 for(const test of fs.readdirSync(path.join(root,'studio','tests')).filter(f=>f.endsWith('.mjs')))checked(process.execPath,[path.join(root,'studio','tests',test)],{env});
 checked(process.execPath,[path.join(root,'updates','update-regression.mjs')],{env});
 fs.writeFileSync(config,JSON.stringify(c,null,2));
 console.log('Setup finished. Close this window and run Start-Video-Studio.cmd.');
}catch(e){console.error('\nSETUP STOPPED: '+e.message);process.exitCode=1;}finally{rl.close();}

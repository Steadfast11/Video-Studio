import fs from 'node:fs';import path from 'node:path';import {spawnSync} from 'node:child_process';
import {root,config,where,chrome,godot,checked} from './runtime.mjs';
const refresh=()=>{const r=spawnSync('powershell.exe',['-NoProfile','-Command',"[Environment]::GetEnvironmentVariable('Path','Machine')+';'+[Environment]::GetEnvironmentVariable('Path','User')"],{encoding:'utf8'});if(r.status===0)process.env.PATH=r.stdout.trim()+';'+process.env.PATH+';'+path.join(process.env.LOCALAPPDATA||'','Microsoft','WinGet','Links');};
function install(id){if(!where('winget.exe'))throw Error('Install Microsoft App Installer (WinGet) from the Microsoft Store and rerun; Windows 10 build 17763+ is required for automatic dependencies.');console.log('Installing '+id+' — approve any normal Windows prompts.');checked('winget.exe',['install','--id',id,'--exact','--source','winget']);refresh();}
function pythonOK(){const py=where('py.exe');return py?spawnSync(py,['-3.12','-c','import sys'],{stdio:'ignore'}).status===0:!!where('python.exe');}
if(process.platform!=='win32')throw Error('Windows only.');
refresh();
if(!fs.existsSync(config)){
 console.log('First launch: setting up Video Studio automatically.');
 if(!pythonOK())install('Python.Python.3.12');
 if(!where('ffmpeg.exe')||!where('ffprobe.exe'))install('Gyan.FFmpeg');
 if(!godot())install('GodotEngine.GodotEngine');
 if(!chrome())install('Google.Chrome');
 checked(process.execPath,[path.join(root,'windows','setup.mjs')],{cwd:root});
}
checked(process.execPath,[path.join(root,'windows','start.mjs')],{cwd:root});

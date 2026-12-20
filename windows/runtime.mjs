import fs from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {spawnSync} from 'node:child_process';
export const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
export const config=path.join(root,'windows','runtime.local.json');
export function where(name){
 const r=spawnSync('where.exe',[name],{encoding:'utf8',windowsHide:true});
 return r.status===0?r.stdout.trim().split(/\r?\n/).find(x=>fs.existsSync(x.trim()))?.trim():undefined;
}
export const exists=(...p)=>p.find(x=>x&&fs.existsSync(x));
export function chrome(){
 const p=process.env;return exists(p.CHROME, ...[p.ProgramFiles,p['ProgramFiles(x86)'],p.LOCALAPPDATA].filter(Boolean).flatMap(x=>[path.join(x,'Google','Chrome','Application','chrome.exe'),path.join(x,'Microsoft','Edge','Application','msedge.exe')]),where('chrome.exe'),where('msedge.exe'));
}
export function godot(){return exists(process.env.GODOT,where('godot_console.exe'),where('godot.exe'),where('Godot_v4.8-stable_win64_console.exe'),where('Godot_v4.8-stable_win64.exe'));}
export function consoleGodot(file){if(!file)return file; return exists(file.replace(/\.exe$/i,'_console.exe'),file);}
export function checked(command,args,options={}){
 const r=spawnSync(command,args,{stdio:'inherit',...options});
 if(r.error||r.status!==0) throw Error(command+' exited with '+(r.error?.message||r.status));
}
export function runtimeEnv(c){
 const env={...process.env,PORT:'4777',HOST:'127.0.0.1',STUDIO_DATA:path.join(root,'studio','data'),STUDIO_LIBRARY:path.join(root,'studio','library'),STUDIO_PYTHON:path.join(root,'.venv','Scripts','python.exe'),GODOT:c.godot,FFMPEG:c.ffmpeg,FFPROBE:c.ffprobe,CHROME:c.chrome};
 delete env.STUDIO_KEY; delete env.STUDIO_URL;
 if(c.claude)env.CLAUDE_BIN=c.claude; else delete env.CLAUDE_BIN;
 return env;
}

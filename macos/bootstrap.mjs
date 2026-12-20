import fs from 'node:fs';import path from 'node:path';import {spawnSync} from 'node:child_process';import {fileURLToPath} from 'node:url';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..'),cfg=path.join(root,'macos','runtime.local.json');
const which=n=>{const r=spawnSync('/usr/bin/which',[n],{encoding:'utf8'});return r.status===0?r.stdout.trim():null;},exists=(...v)=>v.find(x=>x&&fs.existsSync(x)),brew=exists('/opt/homebrew/bin/brew','/usr/local/bin/brew',which('brew'));
function run(cmd,args){const r=spawnSync(cmd,args,{stdio:'inherit',cwd:root});if(r.error||r.status!==0)throw Error(cmd+' failed: '+(r.error?.message||r.status));}
function install(...args){if(!brew)throw Error('Please install Homebrew from https://brew.sh and restart.');console.log('Installing '+args.join(' ')+' through Homebrew. Approve normal system prompts.');run(brew,['install',...args]);}
if(process.platform!=='darwin')throw Error('macOS only.');
if(!fs.existsSync(cfg)){
 if(!exists('/Library/Frameworks/Python.framework/Versions/3.12/bin/python3',which('python3.12')))install('python@3.12');
 if(!which('ffmpeg')||!which('ffprobe'))install('ffmpeg');
 if(!exists('/Applications/Godot.app/Contents/MacOS/Godot',which('godot')))install('--cask','godot');
 if(!exists('/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'))install('--cask','google-chrome');
 run(process.execPath,[path.join(root,'macos','setup.mjs')]);
}
run(process.execPath,[path.join(root,'macos','start.mjs')]);

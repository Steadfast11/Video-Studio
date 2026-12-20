// Local, pinned Windows prerequisites. No WinGet or Microsoft Store required.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import crypto from 'node:crypto';
import {spawnSync} from 'node:child_process';
import {root,where,chrome,godot,exists,checked,python312} from './runtime.mjs';

const tools=path.join(root,'.tools');
const packages={
 python:{url:'https://www.python.org/ftp/python/3.12.10/python-3.12.10-amd64.exe',sha:'67b5635e80ea51072b87941312d00ec8927c4db9ba18938f7ad2d27b328b95fb'},
 ffmpeg:{url:'https://github.com/GyanD/codexffmpeg/releases/download/9.1/ffmpeg-9.1-essentials_build.zip',sha:'b9bbbb3acece000cbeec994f856649354e52c773807841e78908374b24d658fd'},
 godot:{url:'https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_win64.exe.zip',sha:'a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001'}
};
function download(url,dest,sha){
 console.log('Downloading '+path.basename(dest)+' ...');
 checked('curl.exe',['-fL','--retry','3','--connect-timeout','30',url,'-o',dest]);
 if(sha&&crypto.createHash('sha256').update(fs.readFileSync(dest)).digest('hex')!==sha)throw Error('Checksum mismatch for '+path.basename(dest));
}
function ps(script,vars){
 checked('powershell.exe',['-NoProfile','-NonInteractive','-Command',"$ErrorActionPreference='Stop'; "+script],{env:{...process.env,...vars}});
}
function expand(zip,dest){ps('Expand-Archive -LiteralPath $env:VS_ZIP -DestinationPath $env:VS_DEST -Force',{VS_ZIP:zip,VS_DEST:dest});}
function verify(exe,args){try{return fs.existsSync(exe)&&spawnSync(exe,args,{stdio:'ignore',windowsHide:true}).status===0;}catch{return false;}}
function unpack(name,filename,findExe){
 const dest=path.join(tools,name),tmp=fs.mkdtempSync(path.join(tools,name+'-'));
 try{
  const z=path.join(tmp,filename),out=path.join(tmp,'out');
  download(packages[name].url,z,packages[name].sha);expand(z,out);
  const source=findExe(out);if(!source||!verify(source,name==='godot'?['--version']:['-version']))throw Error(name+' binary verification failed');
  if(fs.existsSync(dest))fs.renameSync(dest,path.join(tools,name+'-old-'+crypto.randomUUID()));
  fs.renameSync(out,dest);
 }finally{fs.rmSync(tmp,{recursive:true,force:true});}
}
function findFfmpeg(dir){for(const n of fs.readdirSync(dir)){const e=path.join(dir,n,'bin','ffmpeg.exe');if(fs.existsSync(e))return e;}return null;}
function findGodot(dir){return path.join(dir,'Godot_v4.8-stable_win64_console.exe');}
function pythonInstall(){
 const tmp=fs.mkdtempSync(path.join(tools,'python-'));
 try{
  const exe=path.join(tmp,'python-3.12.10-amd64.exe');
  download(packages.python.url,exe,packages.python.sha);
  console.log('Installing Python 3.12 locally...');
  checked(exe,['/quiet','InstallAllUsers=0','TargetDir='+path.join(tools,'python312'),'Include_launcher=0','Include_test=0','Include_doc=0','Include_pip=1','PrependPath=0']);
 }finally{fs.rmSync(tmp,{recursive:true,force:true});}
}
function installChrome(){
 const tmp=fs.mkdtempSync(path.join(tools,'chrome-'));
 try{
  const msi=path.join(tmp,'Chrome.msi');
  download('https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi',msi);
  ps("$sig=Get-AuthenticodeSignature -LiteralPath $env:VS_MSI; if($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Google LLC'){throw 'Chrome signature verification failed'}",{VS_MSI:msi});
  console.log('Installing Google Chrome; approve the normal Windows prompt if shown.');
  const result=spawnSync('msiexec.exe',['/i',msi,'/passive','/norestart'],{stdio:'inherit'});if(![0,3010].includes(result.status))throw Error('Chrome installer failed: '+(result.error?.message||result.status));
 }finally{fs.rmSync(tmp,{recursive:true,force:true});}
}
export function ensureDependencies({forcePortable=false}={}){
 if(process.platform!=='win32')throw Error('Windows only.');
 fs.mkdirSync(tools,{recursive:true});
 if(!python312()||forcePortable){ if(!verify(path.join(tools,'python312','python.exe'),['--version']))pythonInstall(); }
 const ffdir=path.join(tools,'ffmpeg');
 if(forcePortable||!where('ffmpeg.exe')||!where('ffprobe.exe')){
  let ff=fs.existsSync(ffdir)&&findFfmpeg(ffdir);
  if(!ff||!verify(ff,['-version'])||!verify(path.join(path.dirname(ff),'ffprobe.exe'),['-version'])){unpack('ffmpeg','ffmpeg.zip',findFfmpeg);ff=findFfmpeg(ffdir);}
  process.env.PATH=path.dirname(ff)+';'+process.env.PATH;
 }
 if(forcePortable||!godot()){
  const gd=path.join(tools,'godot','Godot_v4.8-stable_win64_console.exe');
  if(!verify(gd,['--version']))unpack('godot','godot.zip',findGodot);
  process.env.GODOT=gd;
 }
 if(!chrome())installChrome();
 if(!python312()||!where('ffmpeg.exe')||!where('ffprobe.exe')||!godot()||!chrome())throw Error('Prerequisite verification failed. See the previous installer message and retry.');
 console.log('All Windows prerequisites detected.');
}

// Automatic release updates for clean installations. User data, credentials, dependencies and assets are never replaced.
import fs from 'node:fs';import path from 'node:path';import crypto from 'node:crypto';import {fileURLToPath} from 'node:url';
const defaultRoot=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..');
export const repo='Steadfast11/Video-Studio';
const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
export const versionOK=v=>/^v?\d+\.\d+\.\d+$/.test(v);
export function newer(a,b){if(!versionOK(a)||!versionOK(b))return false;let x=a.replace(/^v/,'').split('.').map(Number),y=b.replace(/^v/,'').split('.').map(Number);return x.findIndex((n,i)=>n!==y[i])<0?false:x[x.findIndex((n,i)=>n!==y[i])]>y[x.findIndex((n,i)=>n!==y[i])];}
export function managed(p){
 if(typeof p!=='string'||p.length>240||p.includes('\\')||p.includes(':')||p.startsWith('/')||p.split('/').some(s=>!s||s==='.'||s==='..'||s.startsWith('.')))return false;
 if(['version.json','README.md','README-WINDOWS.md','Setup-Windows.cmd','Start-Video-Studio.cmd','Setup-macOS.command','Start-Video-Studio.command','THIRD-PARTY-NOTICES.md'].includes(p))return true;
 if(/^(studio\/(lib|ui|tests)\/|windows\/|macos\/|updates\/)/.test(p))return /\.(mjs|js|py|css|html|json|md|svg|jpg|png)$/.test(p)&&!/(runtime\.local|credential|token|secret|\.pending|backup|db\.json)/i.test(p);
 if(/^studio\/(server|import|mcp)\.mjs$/.test(p))return true;
 if(/^domino\/(assets|lab\/sfx\/bank)\/credits\.json$/.test(p))return true;
 if(/^domino\/(?!assets\/|sounds\/|out\/|lab\/sfx\/)(?:.*\/)?[^/]+\.(gd|uid|tscn|godot|mjs|py|json)$/.test(p))return true;
 if(/^plate-asmr\/(auto\/(generate\.mjs|package(-lock)?\.json)|web\/(plate-asmr\.html|bank\.json|studio\.hdr\.b64|package\.json|src\/[^.][\w./-]+))$/.test(p))return true;
 return false;
}
export function verifyPackage(bytes,manifest,current){
 if(bytes.length>80*1024*1024||!versionOK(manifest.version)||sha(bytes)!==manifest.sha256||!newer(manifest.version,current))throw Error('Invalid, stale or corrupt update');
 const pkg=JSON.parse(bytes);if(pkg.version!==manifest.version||pkg.repository!==repo||!Array.isArray(pkg.files)||pkg.files.length>1000)throw Error('Unexpected package metadata');
 const paths=new Set(),files=pkg.files.map(f=>{if(!managed(f.path)||paths.has(f.path.toLowerCase()))throw Error('Unsafe or duplicate update path: '+f.path);paths.add(f.path.toLowerCase());const data=Buffer.from(f.data,'base64');if(sha(data)!==f.sha256)throw Error('Corrupt file '+f.path);return {path:f.path,data};});
 const v=files.find(f=>f.path==='version.json');if(!v||JSON.parse(v.data).version!==manifest.version)throw Error('Missing version marker');
 return files;
}
function realSafe(root,relative){
 if(!managed(relative))throw Error('Protected path');
 let target=root;for(const part of relative.split('/')){target=path.join(target,part);if(fs.existsSync(target)&&fs.lstatSync(target).isSymbolicLink())throw Error('Update path is a symlink');}
 return target;
}
export function applyVerified(root,bytes,manifest){
 const current=JSON.parse(fs.readFileSync(path.join(root,'version.json'))).version;
 const files=verifyPackage(bytes,manifest,current).sort((a,b)=>(a.path==='version.json')-(b.path==='version.json'));
 const backup=path.join(root,'updates','.rollback-'+Date.now()),done=[];
 fs.mkdirSync(backup,{recursive:true});
 try{for(const f of files){const dest=realSafe(root,f.path),old=path.join(backup,f.path),exists=fs.existsSync(dest);fs.mkdirSync(path.dirname(dest),{recursive:true});if(exists){if(!fs.statSync(dest).isFile())throw Error('Not a regular file '+f.path);fs.mkdirSync(path.dirname(old),{recursive:true});fs.copyFileSync(dest,old);}
 const temp=dest+'.update-'+crypto.randomUUID();done.push({dest,old,exists,temp});fs.writeFileSync(temp,f.data);if(f.path.endsWith('.command'))fs.chmodSync(temp,0o755);fs.renameSync(temp,dest);}
 }catch(e){for(const d of done.reverse()){try{fs.rmSync(d.temp,{force:true});if(d.exists)fs.copyFileSync(d.old,d.dest);else fs.rmSync(d.dest,{force:true});}catch{}}throw e;}
 return manifest.version;
}
function active(root){try{const d=JSON.parse(fs.readFileSync(path.join(root,'studio','data','db.json')));return d.jobs?.some(j=>['queued','waiting','running'].includes(j.status))||d.videos?.some(v=>v.uploading);}catch(e){if(e.code==='ENOENT')return false;return true;}}
function pendingPath(root){return path.join(root,'updates','.pending');}
const fetchJSON=async url=>{const r=await fetch(url,{headers:{'Accept':'application/json','User-Agent':'Video-Studio-Updater'},signal:AbortSignal.timeout(10000)});if(!r.ok)throw Error('Release service '+r.status);return r.json();};
let checking=false;
export async function stageRelease(root=defaultRoot){
 if(process.env.STUDIO_NO_UPDATE==='1'||checking)return null;checking=true;
 try{const current=JSON.parse(fs.readFileSync(path.join(root,'version.json'))).version;
 const r=await fetchJSON('https://api.github.com/repos/'+repo+'/releases/latest');
 const v=r.tag_name?.replace(/^v/,'');if(r.draft||r.prerelease||!versionOK(v)||!newer(v,current))return null;
 if(!r.assets?.some(a=>a.name==='Video-Studio-update.json')||!r.assets?.some(a=>a.name==='Video-Studio-update-manifest.json'))return null;
 const dir=pendingPath(root);try{const m=JSON.parse(fs.readFileSync(path.join(dir,'manifest.json')));if(m.version===v){verifyPackage(fs.readFileSync(path.join(dir,'package.json')),m,current);return v;}}catch{}
 const base='https://github.com/'+repo+'/releases/download/'+encodeURIComponent(r.tag_name)+'/';
 const m=await fetchJSON(base+'Video-Studio-update-manifest.json');if(m.version!==v||!Number.isSafeInteger(m.size)||m.size<1||m.size>80*1024*1024)throw Error('Invalid release manifest');
 const res=await fetch(base+'Video-Studio-update.json',{signal:AbortSignal.timeout(120000)});if(!res.ok)throw Error('Update download '+res.status);
 const reader=res.body.getReader(),chunks=[];let count=0;for(;;){const{done,value}=await reader.read();if(done)break;count+=value.length;if(count>m.size){await reader.cancel();throw Error('Oversized update');}chunks.push(Buffer.from(value));}
 const bytes=Buffer.concat(chunks);if(bytes.length!==m.size)throw Error('Incomplete update');verifyPackage(bytes,m,current);
 fs.mkdirSync(dir,{recursive:true});fs.writeFileSync(path.join(dir,'package.json.tmp'),bytes);fs.renameSync(path.join(dir,'package.json.tmp'),path.join(dir,'package.json'));fs.writeFileSync(path.join(dir,'manifest.json.tmp'),JSON.stringify(m));fs.renameSync(path.join(dir,'manifest.json.tmp'),path.join(dir,'manifest.json'));
 console.log('Video Studio update '+v+' ready; it will install on next launch.');return v;
 }catch(e){console.log('Update check skipped: '+e.message);return null;}finally{checking=false;}
}
export function applyStaged(root=defaultRoot){if(process.env.STUDIO_NO_UPDATE==='1'||active(root))return null;const dir=pendingPath(root);try{const m=JSON.parse(fs.readFileSync(path.join(dir,'manifest.json'))),bytes=fs.readFileSync(path.join(dir,'package.json')),v=applyVerified(root,bytes,m);fs.rmSync(dir,{recursive:true,force:true});console.log('Updated Video Studio to '+v);return v;}catch(e){if(e.code!=='ENOENT')console.log('Update not installed: '+e.message);return null;}}
export async function beforeLaunch(root=defaultRoot){applyStaged(root);await stageRelease(root);applyStaged(root);const t=setInterval(()=>{void stageRelease(root);},30*60*1000);t.unref();return t;}
export function acquireLock(root=defaultRoot){const lock=path.join(root,'updates','.running');fs.mkdirSync(path.dirname(lock),{recursive:true});for(let tries=0;tries<2;tries++){try{fs.writeFileSync(lock,JSON.stringify({pid:process.pid}),{flag:'wx'});const release=()=>{try{if(JSON.parse(fs.readFileSync(lock)).pid===process.pid)fs.unlinkSync(lock);}catch{}};process.once('exit',release);return release;}catch(e){if(e.code!=='EEXIST')throw e;let pid;try{pid=JSON.parse(fs.readFileSync(lock)).pid;}catch{}if(Number.isInteger(pid)&&pid>0){try{process.kill(pid,0);throw Error('Video Studio is already running; close it before opening again.');}catch(e){if(e.code!=='ESRCH')throw e;}}fs.rmSync(lock,{force:true});}}throw Error('Could not acquire studio launcher lock');}

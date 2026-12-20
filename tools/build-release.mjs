import fs from 'node:fs';import path from 'node:path';import crypto from 'node:crypto';import {fileURLToPath} from 'node:url';import {managed,repo,versionOK} from '../updates/update.mjs';
const root=path.resolve(path.dirname(fileURLToPath(import.meta.url)),'..'),out=path.join(root,'release-output'),ver=(process.argv[2]||JSON.parse(fs.readFileSync(path.join(root,'version.json'))).version).replace(/^v/,'');
if(!versionOK(ver))throw Error('Expected semantic release version');
const hash=b=>crypto.createHash('sha256').update(b).digest('hex'),files=[];
function walk(dir){for(const e of fs.readdirSync(dir,{withFileTypes:true})){if(e.name.startsWith('.')||['node_modules','release-output','data','library','export','agent','videos','sounds','assets','raw','bank','__pycache__'].includes(e.name))continue;const f=path.join(dir,e.name);if(e.isSymbolicLink())throw Error('Symlink in release source: '+f);if(e.isDirectory())walk(f);else{const rel=path.relative(root,f).split(path.sep).join('/');if(!managed(rel)||rel==='version.json')continue;const b=fs.readFileSync(f);files.push({path:rel,sha256:hash(b),data:b.toString('base64')});}}}
walk(root);
for(const rel of ['domino/assets/credits.json','domino/lab/sfx/bank/credits.json']){const f=path.join(root,rel);if(fs.existsSync(f)){const b=fs.readFileSync(f);files.push({path:rel,sha256:hash(b),data:b.toString('base64')});}}
const marker=Buffer.from(JSON.stringify({repository:repo,version:ver})+'\n');files.push({path:'version.json',sha256:hash(marker),data:marker.toString('base64')});
files.sort((a,b)=>a.path.localeCompare(b.path));
const pkg=Buffer.from(JSON.stringify({repository:repo,version:ver,files}));fs.mkdirSync(out,{recursive:true});fs.writeFileSync(path.join(out,'Video-Studio-update.json'),pkg);fs.writeFileSync(path.join(out,'Video-Studio-update-manifest.json'),JSON.stringify({version:ver,sha256:hash(pkg),size:pkg.length},null,2));console.log('Packaged '+files.length+' managed files, '+pkg.length+' bytes, version '+ver);

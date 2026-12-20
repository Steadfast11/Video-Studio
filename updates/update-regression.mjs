import assert from 'node:assert/strict';import fs from 'node:fs';import path from 'node:path';import os from 'node:os';import crypto from 'node:crypto';import {managed,verifyPackage,applyVerified,newer,repo} from './update.mjs';
const root=fs.mkdtempSync(path.join(os.tmpdir(),'vs-update-'));const sha=b=>crypto.createHash('sha256').update(b).digest('hex');
const version='1.0.1';const file=(path,data)=>({path,sha256:sha(Buffer.from(data)),data:Buffer.from(data).toString('base64')});
const pack=files=>{const b=Buffer.from(JSON.stringify({repository:repo,version,files}));return [b,{version,sha256:sha(b),size:b.length}];};
try{fs.mkdirSync(path.join(root,'studio','data'),{recursive:true});fs.writeFileSync(path.join(root,'studio','data','db.json'),'PRIVATE');fs.writeFileSync(path.join(root,'studio','data','youtube-token.json'),'TOKEN');fs.writeFileSync(path.join(root,'version.json'),JSON.stringify({version:'1.0.0'}));
assert(newer('1.2.0','1.1.9'));assert(!newer('1.0.0','1.0.0'));assert(!managed('../secret'));assert(!managed('studio/data/youtube-token.json'));assert(!managed('windows/runtime.local.json'));assert(!managed('studio/library/video.mp4'));
const marker=file('version.json',JSON.stringify({repository:repo,version}));const [b,m]=pack([file('studio/ui/test.js','new'),marker]);assert.equal(verifyPackage(b,m,'1.0.0').length,2);assert.throws(()=>verifyPackage(b,{...m,sha256:'bad'},'1.0.0'));assert.throws(()=>verifyPackage(...pack([file('studio/data/db.json','bad'),marker]),'1.0.0'));assert.equal(applyVerified(root,b,m),version);assert.equal(fs.readFileSync(path.join(root,'studio','data','db.json'),'utf8'),'PRIVATE');assert.equal(fs.readFileSync(path.join(root,'studio','data','youtube-token.json'),'utf8'),'TOKEN');assert.equal(fs.readFileSync(path.join(root,'studio','ui','test.js'),'utf8'),'new');assert.throws(()=>applyVerified(root,b,m));console.log('PASS integrity, path traversal, credentials isolation, version gating and verified install');}finally{fs.rmSync(root,{recursive:true,force:true});}

// Simulate GitHub REST returning 403: direct release downloads must still stage/apply.
const {stageRelease,applyStaged}=await import('./update.mjs');
const offlineAPI=fs.mkdtempSync(path.join(os.tmpdir(),'vs-direct-update-'));
const originalFetch=globalThis.fetch;
try{
 fs.writeFileSync(path.join(offlineAPI,'version.json'),JSON.stringify({version:'1.0.0'}));
 const [bytes,manifest]=pack([file('version.json',JSON.stringify({repository:repo,version})),file('studio/ui/test.js','direct')]);
 const seen=[];
 globalThis.fetch=async url=>{
  seen.push(url);
  if(url.startsWith('https://api.github.com/'))return new Response('Rate limited',{status:403});
  if(url.endsWith('/releases/latest/download/Video-Studio-update-manifest.json'))return Response.json(manifest);
  if(url.endsWith('/releases/download/v'+version+'/Video-Studio-update.json'))return new Response(bytes);
  throw Error('Unexpected URL '+url);
 };
 assert.equal(await stageRelease(offlineAPI),version);
 assert.equal(applyStaged(offlineAPI),version);
 assert.equal(fs.readFileSync(path.join(offlineAPI,'studio/ui/test.js'),'utf8'),'direct');
 assert.equal(seen.length,2);assert(!seen.some(u=>u.includes('api.github.com')));
 globalThis.fetch=async()=>new Response('Forbidden',{status:403});
 assert.equal(await stageRelease(offlineAPI),null);
 assert.equal(JSON.parse(fs.readFileSync(path.join(offlineAPI,'version.json'))).version,version);
 console.log('PASS direct release assets, REST API independence, nonfatal failed update check');
}finally{globalThis.fetch=originalFetch;fs.rmSync(offlineAPI,{recursive:true,force:true});}

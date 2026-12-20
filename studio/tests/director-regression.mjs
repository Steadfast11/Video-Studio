import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
const root=fs.mkdtempSync(path.join(os.tmpdir(),'director-'));
process.env.STUDIO_DATA=root+'/data';
process.env.STUDIO_LIBRARY=root+'/library';
globalThis.fetch=async()=>{throw Error('Offline test')};
const {db,flush}=await import('../lib/store.mjs');
const {evaluate,storyWarnings}=await import('../lib/director.mjs');
const {slowSpans}=await import('../lib/pacing.mjs');
const {capture}=await import('../lib/feedback.mjs');
const {call}=await import('../lib/actions.mjs');
try {
 const race=gap=>evaluate('race',{dur:17,events:[{t:1,v:.5}],facts:{winner:'Red',finishes:[15],passes:[4],margins:[gap],recoveries:0}});
 assert(race(.05)>race(-1));
 assert(storyWarnings({engine:'race',recipe:{heats:1},facts:{winner:'Red',finishes:[18]},dur:32}).length);
 const still=Buffer.alloc(96*160*30);
 assert.equal(slowSpans(still,5).length,1);
 assert.equal(slowSpans(still,5,[{v:.5,t:2}]).length,0);
 const v={id:'one',yt:{id:'two'}};
 const row={id:'two',views:10,status:'processed',privacy:'public',publishedAt:1};
 assert(!capture(v,row,12*3600000));
 assert(capture(v,row,49*3600000));
 db.videos.push({id:'new',status:'new'},{id:'old',status:'planned',planAt:Date.now()});
 await assert.rejects(call('plan_set',{id:'new',time:new Date(Date.now()+3600000).toISOString()}),/approved/);
 assert.match((await call('post',{ids:['old']})).results[0].error,/new time/);
 console.log('PASS director, pacing, feedback, approval and schedule guards');
} finally {flush();fs.rmSync(root,{recursive:true,force:true});}

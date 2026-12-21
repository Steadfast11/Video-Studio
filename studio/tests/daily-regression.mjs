import {ids} from '../lib/studies.mjs';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
const root=fs.mkdtempSync(path.join(os.tmpdir(),'daily-test-'));
const dir=process.env.STUDIO_DATA=root+'/data';
process.env.STUDIO_LIBRARY=root+'/library';
const {db,flush,vdir}=await import('../lib/store.mjs');
const {call}=await import('../lib/actions.mjs');
const {switchDaily,dailyTick,dailyStatus}=await import('../lib/daily.mjs');
fs.writeFileSync(dir+'/youtube-client.json','{"installed":{"client_id":"fake"}}');
fs.writeFileSync(dir+'/youtube-token.json',JSON.stringify({access_token:'FAKE',refresh_token:'FAKE',exp:Date.now()+1e7,channel:{id:'test'}}));
const now=Date.now()+86400000;
let sends=0,limit=true;
globalThis.fetch=async(url,opt)=>{
 if(opt.method==='POST'){
   const {status}=JSON.parse(opt.body);
   assert.equal(status.privacyStatus,'private');
   assert(status.publishAt);
   if(limit){limit=false;return Response.json({error:{errors:[{reason:'uploadLimitExceeded'}]}},{status:400});}
   return new Response(null,{headers:{location:'https://mock.invalid/upload'}});
 }
 assert.equal(url,'https://mock.invalid/upload');
 return Response.json({id:'fake'+(++sends),status:{privacyStatus:'private'}});
};
try {
 assert(!dailyStatus().on);
 switchDaily(true,false,now);
 const d=db.settings.daily;
 assert.deepEqual(d.slots.map(s=>s.kind),['short','short','short','short','long']);
 assert.equal(new Set(d.slots.map(s=>s.engine)).size,5);
 assert(d.slots.every(s=>ids.includes(s.engine)));
 switchDaily(true,false,now);
 assert.equal(d,db.settings.daily);
 for(const [i,s] of d.slots.entries()){
   const id='test'+i;
   fs.mkdirSync(vdir(id)); fs.writeFileSync(path.join(vdir(id),'source.mp4'),'mock');
   db.videos.push({id,kind:s.kind,engine:s.engine,attempt:0,daily:s.key,status:'new',dur:s.kind==='short'?20:480,facts:{winner:'Gold'},text:{title:id},check:{warnings:[]}});
 }
 const start=d.slots[0].at-4*3600000;
 await dailyTick(call,start);
 await dailyTick(call,start+3600000);
 assert.equal(sends,0);
 for(let i=0;i<6;i++) await dailyTick(call,start+7200001);
 assert.equal(sends,5);assert(!dailyStatus().on);
 switchDaily(true,true,start);
 assert(dailyStatus().repeat);
 const next=db.settings.daily;
 db.jobs.push({status:'running'});
 await dailyTick(call,next.slots[4].at+86400000);
 assert.notEqual(next.day,d.day);
 switchDaily(false);
 assert(!dailyStatus().on);
 console.log('PASS Daily 5, quota cooldown, no duplicates, repeat and stop');
} finally {flush();fs.rmSync(root,{recursive:true,force:true});}

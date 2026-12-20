import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

const root = fs.mkdtempSync(path.join(os.tmpdir(), 'studio-channel-'));
const data = process.env.STUDIO_DATA = path.join(root,'data');
process.env.STUDIO_LIBRARY = path.join(root,'library');
const { db, subscribe, vdir, flush } = await import('../lib/store.mjs');
const { channelReport } = await import('../lib/channel.mjs');
const { call, transfers } = await import('../lib/actions.mjs');
const grant = { access_token:'FAKE', refresh_token:'FAKE', exp: Date.now()+3600000, channel:{id:'mine'} };
const connect = () => fs.writeFileSync(path.join(data,'youtube-token.json'), JSON.stringify(grant));
fs.writeFileSync(path.join(data,'youtube-client.json'), '{"installed":{"client_id":"fake"}}');
connect();
const stages = [], requests = [];
subscribe((event,x)=>{ if (event==='transfer') stages.push({...x}); });
const ready = {id:'sample',status:'ready',text:{title:'test'}};
db.videos.push(ready);
fs.mkdirSync(vdir(ready.id));
const size = 1200000;
fs.writeFileSync(path.join(vdir(ready.id),'source.mp4'),Buffer.alloc(size));
globalThis.fetch = async (url,opt) => {
  requests.push(url);
  if (url.startsWith('https://www.googleapis.com/upload/')) return new Response(null,{headers:{location:'https://mock.invalid/upload'}});
  if (url==='https://mock.invalid/upload') {
    assert(transfers.has('sample'));
    if (opt.headers['content-range'].startsWith('bytes 0-')) return new Response(null,{status:308,headers:{range:'bytes=0-1048575'}});
    assert.equal(opt.headers['content-range'],'bytes 1048576-1199999/1200000');
    return Response.json({id:'one',status:{privacyStatus:'private',uploadStatus:'uploaded'}});
  }
  if (url.startsWith('https://www.googleapis.com/youtube/v3/videos?')) return Response.json({items:[
    {id:'one',snippet:{channelId:'mine'},status:{uploadStatus:'processed',privacyStatus:'private',publishAt:'2031-03-02T12:00:00Z'},statistics:{viewCount:'0',likeCount:'17'}},
    {id:'two',snippet:{channelId:'other'},statistics:{viewCount:'999'}}
  ]});
  if (url.startsWith('https://youtubeanalytics.googleapis.com/')) return Response.json({rows:[['one',6]]});
  throw Error('Unexpected request');
};
try {
  const result = await call('post',{ids:['sample']});
  assert.equal(result.posted,1);
  assert.deepEqual(stages.map(x=>x.stage),['access','session','sending','sending']);
  assert.equal(stages.at(-1).bytes,1048576);
  assert.equal(stages.at(-1).size,size);
  assert.equal(transfers.size,0);
  assert.equal(ready.uploading,0);
  db.videos.push({id:'second',yt:{id:'two'}});
  await assert.rejects(channelReport(['other']),/Unknown/);
  const ids = ['one','two'];
  const [r] = await Promise.all([channelReport(ids),channelReport(ids)]);
  assert.equal(requests.length,4);
  assert.equal(r.videos.length,1);
  const [v] = r.videos;
  assert.equal(v.views,0);
  assert.equal(v.likes,17);
  assert.equal(v.comments,null);
  assert.equal(v.subs,null);
  assert.equal(v.publishAt,Date.parse('2031-03-02T12:00:00Z'));
  assert.equal(r.analytics,'permission');
  grant.scope='https://www.googleapis.com/auth/yt-analytics.readonly';
  connect();
  assert.equal((await channelReport(ids)).videos[0].subs,6);
  assert.equal(ready.stats,undefined);
  globalThis.fetch=async()=>new Response('private detail',{status:403});
  await assert.rejects(channelReport(['one']),/YouTube denied/);
  const fail={id:'fail',status:'ready',text:{title:'test'}};
  db.videos.push(fail);
  fs.mkdirSync(vdir('fail'));
  fs.writeFileSync(path.join(vdir('fail'),'source.mp4'),'fake');
  await call('post',{ids:['fail']});
  assert(!fail.error.includes('private detail'));
  assert.equal(transfers.size,0);
  assert.equal(fail.uploading,0);
  console.log('PASS acknowledged upload, scheduling, missing metrics, account isolation, permissions, cache and failure cleanup');
} finally {
  flush();
  fs.rmSync(root,{recursive:true,force:true});
}

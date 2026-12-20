// Compare equivalent public exposure. Never infer watch time from public views.
import { db, save } from './store.mjs';
import { channelReport } from './channel.mjs';
import { status } from './youtube.mjs';

const hour = 3600000;
let nextRead = 0;
export function capture(v, row, now) {
  if (!v.yt?.id || row?.id !== v.yt.id || row.privacy !== 'public' ||
      row.status !== 'processed' || row.views == null || !row.publishedAt) return false;
  const age = now-row.publishedAt;
  if (age < 48*hour || age > 72*hour || v.stats?.views != null) return false;
  v.stats={views:row.views, likes:row.likes, comments:row.comments,
    publishedAt:row.publishedAt, measuredAt:now, ageHours:age/hour};
  return true;
}

export async function learn(now=Date.now()) {
  if (!db.settings.autopilot.on || now<nextRead || !status().connected) return;
  nextRead=now+3*hour;
  const pending=db.videos.filter(v=>v.status==='posted' && v.yt?.id && v.stats?.views==null &&
    now-(v.yt.publishAt || v.planAt || v.yt.at)>=48*hour &&
    now-(v.yt.publishAt || v.planAt || v.yt.at)<=72*hour);
  for (let i=0;i<pending.length;i+=50) {
    const batch=pending.slice(i,i+50);
    const report=await channelReport(batch.map(v=>v.yt.id));
    for(const v of batch) {
      const row=report.videos.find(x=>x.id===v.yt.id);
      if(capture(v,row,report.checked)) save('video',v);
    }
  }
}

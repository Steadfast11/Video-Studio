// Read-only YouTube snapshots. Never feed incomplete metrics into autopilot scoring.
import { db } from './store.mjs';
import { status, token } from './youtube.mjs';

const count = x => x != null && /^\d+$/.test(String(x)) && Number.isSafeInteger(+x) ? +x : null;
const date = ms => new Date(ms).toISOString().slice(0, 10);
const cache = new Map();
async function read(endpoint, params, tk) {
  const res = await fetch(endpoint + '?' + new URLSearchParams(params), {
    headers: { authorization: 'Bearer ' + tk }, signal: AbortSignal.timeout(12000)
  });
  if (res.status === 401) throw Error('Sign in to YouTube again to refresh this report.');
  if (res.status === 403 || res.status === 429) throw Error('YouTube denied this request. Check access and API quota.');
  if (!res.ok) throw Error('YouTube did not return a report. Try again later.');
  return res.json();
}

async function snapshot(ids, account, since) {
  let tk;
  try { tk = await token(); } catch { throw Error('Could not refresh YouTube access. Check your connection or sign in again.'); }
  const data = await read('https://www.googleapis.com/youtube/v3/videos', {
    id: ids.join(','), part: 'snippet,status,statistics',
    fields: 'items(id,snippet(channelId,title,publishedAt),status(uploadStatus,privacyStatus,publishAt,failureReason,rejectionReason),statistics(viewCount,likeCount,commentCount))'
  }, tk);
  const videos = [];
  for (const item of data.items || []) {
    if (!ids.includes(item.id) || (account.channel?.id && item.snippet?.channelId !== account.channel.id)) continue;
    const s = item.status || {}, m = item.statistics || {};
    videos.push({
      id: item.id, publishedAt:Date.parse(item.snippet?.publishedAt)||null, title: item.snippet?.title, status: s.uploadStatus, privacy: s.privacyStatus,
      publishAt: Date.parse(s.publishAt) || null, reason: s.failureReason || s.rejectionReason,
      views: count(m.viewCount), likes: count(m.likeCount), comments: count(m.commentCount), subs: null
    });
  }
  let analytics = 'permission';
  if (account.analytics && videos.length) {
    try {
      const report = await read('https://youtubeanalytics.googleapis.com/v2/reports', {
        ids: 'channel==MINE', metrics: 'subscribersGained', dimensions: 'video',
        filters: 'video==' + videos.map(v => v.id).join(','), startDate: date(since - 86400000),
        endDate: date(Date.now()), maxResults: '50', sort: '-subscribersGained'
      }, tk);
      const rows = new Map(report.rows || []);
      for (const v of videos) v.subs = count(rows.get(v.id));
      analytics = 'available';
    } catch { analytics = 'unavailable'; }
  }
  return { videos, analytics, checked: Date.now() };
}

// Only local uploads are eligible. Coalesce browser tabs and throttle manual refreshes.
export async function channelReport(ids, refresh = false) {
  const account = status();
  if (!account.connected) throw Error('Connect YouTube first.');
  if (!Array.isArray(ids) || !ids.length || ids.length > 50) throw Error('Choose 1–50 videos.');
  const known = new Map(db.videos.filter(v => v.yt?.id).map(v => [v.yt.id, v.yt.at]));
  if (ids.some(id => !known.has(id) || !/^[\w-]+$/.test(id))) throw Error('Unknown upload.');
  const key = JSON.stringify([account.channel?.id, account.analytics, [...ids].sort()]);
  const last = cache.get(key);
  if (last && (last.pending || Date.now() - last.time < (refresh ? 15000 : 60000))) return last.result;
  const since = Math.min(...ids.map(id => known.get(id) || Date.UTC(2005, 0, 1)));
  const entry = { pending: true, result: snapshot(ids, account, since) };
  cache.set(key, entry);
  if (cache.size > 64) cache.delete(cache.keys().next().value);
  try { return await entry.result; }
  catch (e) {
    cache.delete(key);
    throw e;
  } finally { entry.time = Date.now(); entry.pending = false; }
}

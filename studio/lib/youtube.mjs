// YouTube slot. Needs data/youtube-client.json (OAuth "Desktop app" client) and one sign-in by the owner. The channel report uses the existing read grant.
import fs from 'node:fs'; import http from 'node:http'; import path from 'node:path'; import crypto from 'node:crypto'; import { DATA } from './store.mjs';
const C = path.join(DATA, 'youtube-client.json'), T = path.join(DATA, 'youtube-token.json'), rd = (f) => { try { return JSON.parse(fs.readFileSync(f, 'utf8')); } catch { return null; } }, client = () => { const j = rd(C); return j && (j.installed || j.web || j); };
export const status = () => { const t = rd(T); return { client: !!client(), connected: !!t?.refresh_token, analytics: !!t?.scope?.split(" ").includes("https://www.googleapis.com/auth/yt-analytics.readonly"), channel: t?.channel || null }; };
const post = async (u, b) => { const r = await fetch(u, { method: 'POST', body: new URLSearchParams(b) }), j = await r.json(); if (!r.ok) throw new Error('Google said: ' + (j.error_description || j.error)); return j; };
let pending = null;
export function connect() {   // returns the Google sign-in link; the owner opens it and signs in
  const c = client(); if (!c) throw new Error('First put the Google client file at studio/data/youtube-client.json'); pending?.close(); const state = crypto.randomBytes(16).toString('hex'), ver = crypto.randomBytes(48).toString('base64url');
  return new Promise((ok, no) => { const s = http.createServer(async (q, r) => { const u = new URL(q.url, 'http://127.0.0.1'); if (u.searchParams.get('state') !== state) return r.writeHead(400).end('Wrong request'); try { const t = await post('https://oauth2.googleapis.com/token', { code: u.searchParams.get('code'), client_id: c.client_id, client_secret: c.client_secret || '', redirect_uri: redirect, grant_type: 'authorization_code', code_verifier: ver }); t.exp = Date.now() + t.expires_in * 1000; const ch = await (await fetch('https://www.googleapis.com/youtube/v3/channels?part=snippet&mine=true', { headers: { authorization: 'Bearer ' + t.access_token } })).json(); t.channel = ch.items?.[0] ? { id: ch.items[0].id, title: ch.items[0].snippet.title } : null; fs.writeFileSync(T, JSON.stringify(t), { mode: 0o600 }); r.end('Connected. You can close this tab.'); } catch (e) { r.writeHead(500).end(e.message); } s.close(); pending = null; }); let redirect; s.on('error', no); s.listen(0, '127.0.0.1', () => { pending = s; redirect = `http://127.0.0.1:${s.address().port}`; setTimeout(() => s.close(), 6e5).unref(); ok('https://accounts.google.com/o/oauth2/v2/auth?' + new URLSearchParams({ client_id: c.client_id, redirect_uri: redirect, response_type: 'code', scope: 'https://www.googleapis.com/auth/youtube.upload https://www.googleapis.com/auth/youtube.readonly', access_type: 'offline', prompt: 'consent', state, code_challenge: crypto.createHash('sha256').update(ver).digest('base64url'), code_challenge_method: 'S256' })); }); });
}
async function getToken() { const t = rd(T), c = client(); if (!t || !c) throw new Error('YouTube is not connected yet'); if (Date.now() < t.exp - 6e4) return t.access_token; const n = await post('https://oauth2.googleapis.com/token', { client_id: c.client_id, client_secret: c.client_secret || '', refresh_token: t.refresh_token, grant_type: 'refresh_token' }); Object.assign(t, n, { exp: Date.now() + n.expires_in * 1000 }); fs.writeFileSync(T, JSON.stringify(t), { mode: 0o600 }); return t.access_token; }
let refreshing;
export function token() {
  return refreshing ??= getToken().finally(() => { refreshing = null; });
}
export const body = (v, privacy, at) => ({ snippet: { title: v.text.title, description: v.text.desc, tags: v.text.tags, categoryId: '24', defaultLanguage: 'en' }, status: { privacyStatus: at && at > Date.now() + 6e5 ? 'private' : privacy, ...(at && at > Date.now() + 6e5 ? { publishAt: new Date(at).toISOString() } : {}), selfDeclaredMadeForKids: false } });
async function uploadError(label, response) {
  let reason;
  try { reason = (await response.json()).error?.errors?.[0]?.reason; } catch {}
  return Error(label + ' (HTTP ' + response.status + (/^[a-zA-Z0-9_]+$/.test(reason || '') ? ', ' + reason : '') + ')');
}
export async function upload(v, file, { privacy = 'private', at, p, progress = () => {} }) {
  const size = fs.statSync(file).size;
  if (!size) throw Error('The video file is empty.');
  progress('access', 0, size);
  const tk = await token();
  progress('session', 0, size);
  if (at && !(at>Date.now()+600000)) throw Error('Schedule too close. Choose a new time.');
  const r = await fetch('https://www.googleapis.com/upload/youtube/v3/videos?uploadType=resumable&part=snippet,status', {
    method: 'POST', body: JSON.stringify(body(v, privacy, at)),
    headers: { authorization: 'Bearer ' + tk, 'content-type': 'application/json',
      'x-upload-content-type': 'video/mp4', 'x-upload-content-length': String(size) }
  });
  if (!r.ok) throw await uploadError('YouTube refused', r);
  const url = r.headers.get('location');
  if (!url) throw Error('YouTube did not open an upload session.');
  const chunk = (size < 8 * 2 ** 20 ? 1 : 8) * 2 ** 20;
  const fd = fs.openSync(file, 'r');
  try {
    for (let offset = 0; offset < size;) {
      const n = Math.min(chunk, size - offset), b = Buffer.alloc(n);
      if (fs.readSync(fd, b, 0, n, offset) !== n) throw Error('The video file changed during upload.');
      progress('sending', offset, size);
      const q = await fetch(url, { method: 'PUT', headers: {
        'content-range': `bytes ${offset}-${offset + n - 1}/${size}`
      }, body: b });
      if (q.status === 308) {
        const next = Number(q.headers.get('range')?.match(/^bytes=0-(\d+)$/)?.[1]) + 1;
        if (!(next > offset && next <= offset + n)) throw Error('YouTube did not confirm the next chunk. Check Studio before retrying.');
        offset = next;
        p?.(offset / size);
        continue;
      }
      if (!q.ok) throw await uploadError('Upload stopped', q);
      const j = await q.json();
      if (!j.id) throw Error('No video ID returned. Check YouTube Studio before retrying.');
      return { id: j.id, url: 'https://youtu.be/' + j.id, at: Date.now(), privacy: j.status?.privacyStatus,
        publishAt: Date.parse(j.status?.publishAt) || null, status: j.status?.uploadStatus };
    }
  } finally { fs.closeSync(fd); }
  throw Error('Upload ended without an answer. Check YouTube Studio before retrying.');
}

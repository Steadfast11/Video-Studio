// Shared posting eligibility for the server and the UI. Never approve a video merely by posting it.
export const approved = v => !!v && !v.yt?.id && ['ready', 'planned'].includes(v.status);
export const postable = v => approved(v) && !v.uploading;
export function postSkip(v) {
  if (v.status === 'posted' || v.yt?.id) return 'already posted';
  if (v.status === 'trash') return 'in trash';
  if (v.uploading) return 'already uploading';
  return approved(v) ? null : 'needs review';
}
export const autoCandidates = (videos) => videos.filter(v => v.status === 'planned' && postable(v) && !v.error).sort((a,b)=>(a.planAt||0)-(b.planAt||0));
export function postSummary(r) {
  const results = r.results || [], skips = new Map(), errors = results.filter(x => x.error);
  for (const x of results) if (x.skipped) skips.set(x.skipped, (skips.get(x.skipped)||0)+1);
  const parts = [r.posted ? r.posted+' video'+(r.posted===1?'':'s')+' uploaded' : '', r.message||'',
    ...Array.from(skips, ([why,c]) => why==='needs review' ? c+' video'+(c===1?' needs':'s need')+' review first (open Review)' : c+' '+why),
    ...errors.slice(0,3).map(x=>x.error), errors.length>3 ? (errors.length-3)+' more upload errors' : ''].filter(Boolean);
  return {text:parts.join(' · ')||'Nothing to post', bad:errors.length>0};
}

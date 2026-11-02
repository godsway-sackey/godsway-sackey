// Cloudflare Pages Function; stores user-submitted drafts as private KV records.
// No public list/read endpoint. Set SOOS_SUBMISSIONS KV binding in Pages.
export async function onRequestPost({request, env}) {
  const headers = {'content-type':'application/json; charset=utf-8','cache-control':'no-store','x-content-type-options':'nosniff'};
  const respond=(status,data)=>new Response(JSON.stringify(data),{status,headers});
  if (!env.SOOS_SUBMISSIONS) return respond(503,{error:'SUBMISSIONS_NOT_CONFIGURED'});
  const url=new URL(request.url);
  const origin=request.headers.get('Origin');
  if (origin && origin!==url.origin) return respond(403,{error:'ORIGIN_DENIED'});
  if ((request.headers.get('content-type')||'').split(';')[0].trim().toLowerCase()!=='application/json') return respond(415,{error:'JSON_REQUIRED'});
  let raw; try {raw=await request.text()} catch {return respond(400,{error:'INVALID_BODY'})}
  if(raw.length>5000) return respond(413,{error:'BODY_TOO_LARGE'});
  let body;try{body=JSON.parse(raw)}catch{return respond(400,{error:'INVALID_JSON'})}
  if(!body||typeof body!=='object'||Array.isArray(body)||body.kind!=='app_request') return respond(400,{error:'INVALID_SUBMISSION'});
  const allowed=new Set(['kind','problem','who','tried','contact','website']);
  if(Object.keys(body).some(key=>!allowed.has(key)))return respond(400,{error:'INVALID_FIELDS'});
  // Invisible honeypot: do not store spam payloads.
  if(body.website) return respond(202,{received:true});
  const text=(key,max)=>typeof body[key]==='string'&&body[key].trim().length<=max?body[key].trim():null;
  const problem=text('problem',2000),who=text('who',700),tried=text('tried',700),contact=text('contact',200);
  if(!problem||problem.length<15||who===null||tried===null||contact===null)return respond(400,{error:'INVALID_FIELDS'});
  const id=crypto.randomUUID();
  const record={schemaVersion:1,id,kind:'app_request',submittedAt:new Date().toISOString(),status:'received',problem,who,tried,contact};
  try{await env.SOOS_SUBMISSIONS.put('submissions/app_request/'+id,JSON.stringify(record))}catch{return respond(503,{error:'STORAGE_UNAVAILABLE'})}
  return respond(201,{received:true,reference:id});
}
export function onRequestGet(){return new Response('Method Not Allowed',{status:405,headers:{'allow':'POST','cache-control':'no-store'}})}

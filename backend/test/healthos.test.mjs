import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { DatabaseSync } from "node:sqlite";
import { fileURLToPath } from "node:url";
import { handleGsApiRequest } from "../dist/index.js";

const dir = path.dirname(fileURLToPath(import.meta.url));
const migrations = ["0001_init.sql","0002_healthos_admin.sql","0003_healthos_activation_codes.sql"]
  .map(name => fs.readFileSync(path.join(dir,"../migrations",name),"utf8"));

function database() {
  const db = new DatabaseSync(":memory:");
  for (const sql of migrations) db.exec(sql);
  function stmt(sql, args=[]) {
    return {
      bind(...values){return stmt(sql,values);},
      async first(col) {
        const row=db.prepare(sql).get(...args)??null;
        return col?(row?.[col]??null):row;
      },
      async all(){return {results:db.prepare(sql).all(...args)};},
      async run(){
        const r=db.prepare(sql).run(...args);
        return {success:true,meta:{changes:Number(r.changes??0)}};
      }
    };
  }
  return {
    sqlite:db,
    prepare(sql){return stmt(sql);},
    async batch(statements) {
      db.exec("BEGIN");
      try{
        const out=[];
        for(const statement of statements)out.push(await statement.run());
        db.exec("COMMIT");
        return out;
      }catch(e){db.exec("ROLLBACK");throw e;}
    }
  };
}
const principals = {
  alice: {uid:"alice",email:"alice@example.com",emailVerified:true,claims:{}},
  bob: {uid:"bob",email:"bob@example.com",emailVerified:true,claims:{}},
  carol: {uid:"carol",email:"carol@example.com",emailVerified:true,claims:{}},
  unverified:{uid:"unverified",email:"no@example.com",emailVerified:false,claims:{}},
  owner:{uid:"owner-uid",email:"owner@example.com",emailVerified:true,claims:{gs_owner:true}}
};
const verifier=async(token, projectId)=>{
  assert.equal(projectId,"geesackey-2");
  if(!principals[token])throw new Error("bad token");
  return principals[token];
};
function app(db) {
  const env={DB:db,FIREBASE_PROJECT_ID:"geesackey-2",OWNER_UID:"owner-uid"};
  return async(method,route,user=null,data=null,headers={})=>{
    const req=new Request("https://gs-api.example"+route,{
      method,headers:{
        Origin:"https://apps.godsway-sackey.org",
        ...(user?{Authorization:"Bearer "+user}:{}),
        ...(data?{"content-type":"application/json"}:{}),
        ...headers
      },
      ...(data?{body:JSON.stringify(data)}:{})
    });
    const res=await handleGsApiRequest(req,env,{verifier});
    const json=await res.json();
    return {status:res.status,json,headers:res.headers};
  };
}
function base64url(bytes) {
  return Buffer.from(bytes).toString("base64url");
}

test("HealthOS real D1 registry persists, isolates tenants, and requires verified Firebase identity",async()=>{
  const db=database(),call=app(db);
  let r=await call("GET","/v1/onboarding/status"); assert.equal(r.status,401);
  r=await call("GET","/v1/onboarding/status","unverified");assert.equal(r.status,403);
  const data={display_name:"Demo CHPS",facility_type:"CHPS_COMPOUND",region:"Eastern",district:"Achiase",location:{country:"Ghana",community:"Test community"}};
  r=await call("POST","/v1/facilities/self-onboarding","alice",data,{"Idempotency-Key":"test-creation-0001"});
  assert.equal(r.status,201);assert.equal(r.json.facility.official_identifier,null);
  assert.equal(r.json.facility.state,"provisional");
  const id=r.json.facility.id;assert.match(id,/^fac_/);
  assert.equal(db.sqlite.prepare("SELECT COUNT(*) AS n FROM ho_facilities").get().n,1);
  r=await call("POST","/v1/facilities/self-onboarding","alice",data,{"Idempotency-Key":"test-creation-0001"});
  assert.equal(r.status,200);assert.equal(r.json.facility.id,id);
  r=await call("GET","/v1/onboarding/status","alice");
  assert.equal(r.json.facilities.length,1);
  assert.equal(r.json.facilities[0].id,id);
  r=await call("GET","/v1/onboarding/status","bob");assert.deepEqual(r.json.facilities,[]);
  r=await call("GET","/v1/facilities/"+id,"bob");assert.equal(r.status,404);
  r=await call("GET","/v1/facilities/"+id+"/devices","alice");
  assert.deepEqual(r.json.items,[]); // No synthetic primary tablet
  r=await call("POST","/v1/facilities/"+id+"/invitations","alice",{email:"bob@example.com"});
  assert.equal(r.status,409); // Cannot invite into unapproved real facility
  r=await call("POST","/v1/healthos/owner/facilities/"+id+"/approve","alice");assert.equal(r.status,403);
  r=await call("POST","/v1/healthos/owner/facilities/"+id+"/approve","owner");assert.equal(r.status,200);
  assert.equal(r.json.state,"active");
  r=await call("GET","/v1/onboarding/status","alice");
  assert.equal(r.json.facilities[0].state,"active");
});
test("Invitations are random, hashed, single-use and bound to verified email",async()=>{
  const db=database(),call=app(db);
  const signup=await call("POST","/v1/facilities/self-onboarding","alice",
    {display_name:"Clinic",facility_type:"CLINIC",region:"Eastern",district:"Achiase"},
    {"Idempotency-Key":"create-clinic-00002"});
  const fac=signup.json.facility.id;
  await call("POST","/v1/healthos/owner/facilities/"+fac+"/approve","owner");
  let r=await call("POST","/v1/facilities/"+fac+"/invitations","alice",
    {email:"bob@example.com",role:"clinical_staff"});
  assert.equal(r.status,201);const token=r.json.token;
  assert.ok(token.length>30);
  assert.equal(db.sqlite.prepare("SELECT token_hash FROM ho_invitations").get().token_hash.length,64);
  assert.ok(!JSON.stringify(db.sqlite.prepare("SELECT * FROM ho_invitations").all()).includes(token));
  r=await call("POST","/v1/facility-invitations/redeem","carol",{token});
  assert.equal(r.status,403);
  r=await call("POST","/v1/facility-invitations/redeem","bob",{token});
  assert.equal(r.status,200);
  r=await call("POST","/v1/facility-invitations/redeem","bob",{token});
  assert.notEqual(r.status,200);
  r=await call("GET","/v1/facilities/"+fac+"/staff","bob");
  assert.equal(r.status,403);
  r=await call("GET","/v1/facilities/"+fac+"/staff","alice");
  assert.equal(r.status,200);assert.equal(r.json.items.length,2);
  r=await call("PUT","/v1/facilities/"+fac+"/modules/opd","bob",{enabled:true});
  assert.equal(r.status,403);
});
test("Real device enrollment verifies signed P-256 challenge; remains pending until admin approval",async()=>{
  const db=database(),call=app(db);
  const signup=await call("POST","/v1/facilities/self-onboarding","alice",
    {display_name:"Demo",facility_type:"CHPS_COMPOUND",region:"Eastern",district:"Achiase"},
    {"Idempotency-Key":"create-device-0003"});
  const fac=signup.json.facility.id;
  await call("POST","/v1/healthos/owner/facilities/"+fac+"/approve","owner");
  let r=await call("POST","/v1/facilities/"+fac+"/devices/challenge","alice",{});
  assert.equal(r.status,201);const challenge=r.json;
  const kp=await crypto.subtle.generateKey({name:"ECDSA",namedCurve:"P-256"},true,["sign","verify"]);
  const spki=base64url(await crypto.subtle.exportKey("spki",kp.publicKey));
  const msg="healthos-device-enrollment:v1:"+challenge.challenge_id+":"+challenge.nonce+":"+fac+":alice";
  const sig=base64url(await crypto.subtle.sign({name:"ECDSA",hash:"SHA-256"},kp.privateKey,new TextEncoder().encode(msg)));
  const payload={challenge_id:challenge.challenge_id,public_key_spki:spki,signature:sig,display_name:"Test Tablet",platform:"Web"};
  const wrong=await call("POST","/v1/facilities/"+fac+"/devices","alice",{...payload,signature:base64url(new Uint8Array(64))});
  assert.equal(wrong.status,403);
  r=await call("POST","/v1/facilities/"+fac+"/devices","alice",payload);assert.equal(r.status,202);
  assert.equal(r.json.state,"pending");assert.match(r.json.public_key_fingerprint,/^[a-f0-9]{64}$/);
  const device=r.json.id;
  r=await call("POST","/v1/facilities/"+fac+"/devices","alice",payload);assert.notEqual(r.status,202);
  r=await call("GET","/v1/facilities/"+fac+"/devices","alice");assert.equal(r.json.items.length,1);
  r=await call("POST","/v1/facilities/"+fac+"/devices/"+device+"/approve","alice");assert.equal(r.status,200);
  r=await call("POST","/v1/facilities/"+fac+"/devices/"+device+"/revoke","alice");assert.equal(r.status,200);
  r=await call("GET","/v1/facilities/"+fac+"/devices","alice");assert.equal(r.json.items[0].state,"revoked");
});
test("Community modules require facility enablement and staff assignment; premium grants cannot be self-issued",async()=>{
  const db=database(),call=app(db);
  const signup=await call("POST","/v1/facilities/self-onboarding","alice",
    {display_name:"Clinic",facility_type:"CLINIC",region:"Eastern",district:"Achiase"},
    {"Idempotency-Key":"create-modules-004"});
  const fac=signup.json.facility.id;
  await call("POST","/v1/healthos/owner/facilities/"+fac+"/approve","owner");
  const invite=await call("POST","/v1/facilities/"+fac+"/invitations","alice",{email:"bob@example.com"});
  await call("POST","/v1/facility-invitations/redeem","bob",{token:invite.json.token});
  let r=await call("GET","/v1/facilities/"+fac+"/effective-modules","bob");
  assert.deepEqual(r.json.modules,[]);
  r=await call("PUT","/v1/facilities/"+fac+"/modules/opd","alice",{enabled:true});assert.equal(r.status,200);
  r=await call("PUT","/v1/facilities/"+fac+"/staff/bob/modules/opd","alice",{allowed:true});assert.equal(r.status,200);
  r=await call("GET","/v1/facilities/"+fac+"/effective-modules","bob");
  assert.equal(r.json.modules.length,0); // No unreviewed clinical capability
  r=await call("POST","/v1/facilities/"+fac+"/capabilities/opd/request","alice",{});
  assert.equal(r.status,202);
  r=await call("POST","/v1/healthos/owner/facilities/"+fac+"/capabilities/opd/approve","bob",{});
  assert.equal(r.status,403);
  r=await call("POST","/v1/healthos/owner/facilities/"+fac+"/capabilities/opd/approve","owner",{});
  assert.equal(r.status,200);
  r=await call("GET","/v1/facilities/"+fac+"/effective-modules","bob");
  assert.equal(r.json.modules.length,1);assert.equal(r.json.modules[0].code,"opd");
  r=await call("PUT","/v1/facilities/"+fac+"/modules/advanced_analytics","alice",{enabled:true});
  assert.equal(r.status,403);
  r=await call("GET","/v1/facilities/"+fac+"/modules","alice");
  assert.ok(r.json.modules.some(x=>x.code==="advanced_analytics"&&x.tier==="premium"));
  r=await call("POST","/v1/healthos/owner/facilities/"+fac+"/modules/advanced_analytics/grant","owner",{});
  assert.equal(r.status,200);
  r=await call("PUT","/v1/facilities/"+fac+"/modules/advanced_analytics","alice",{enabled:true});
  assert.equal(r.status,200);
  r=await call("POST","/v1/facilities/"+fac+"/staff/bob/revoke","alice",{});
  assert.equal(r.status,200);
  r=await call("GET","/v1/facilities/"+fac+"/effective-modules","bob");
  assert.equal(r.status,404);
});
test("Universal 16-character activation code issued by GS Console allows facility module activation online", async () => {
  const db = database(), call = app(db);
  const signup = await call("POST", "/v1/facilities/self-onboarding", "alice",
    { display_name: "Activation Facility", facility_type: "HEALTH_CENTRE", region: "Volta", district: "Ho" },
    { "Idempotency-Key": "create-activation-001" });
  const fac = signup.json.facility.id;
  await call("POST", "/v1/healthos/owner/facilities/" + fac + "/approve", "owner");

  // Non-owner cannot issue activation code
  let r = await call("POST", "/v1/owner/facilities/" + fac + "/activation-codes", "alice", { module_id: "advanced_analytics" });
  assert.equal(r.status, 403);

  // Owner issues activation code
  r = await call("POST", "/v1/owner/facilities/" + fac + "/activation-codes", "owner", { module_id: "advanced_analytics" });
  assert.equal(r.status, 201);
  const codeRaw = r.json.activation_code;
  assert.match(codeRaw, /^HO[A-Z0-9]{2}-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}$/);
  assert.equal(codeRaw.replace(/-/g, "").length, 16);

  // List codes for facility
  r = await call("GET", "/v1/owner/facilities/" + fac + "/activation-codes", "owner");
  assert.equal(r.json.items.length, 1);
  assert.equal(r.json.items[0].activation_code, codeRaw);
  assert.equal(r.json.items[0].state, "active");

  // Invalid activation code rejected
  r = await call("POST", "/v1/facilities/" + fac + "/activate-module", "alice", {
    activation_code: "HO99-XXXX-YYYY-ZZZZ",
    module_code: "advanced_analytics"
  });
  assert.equal(r.status, 404);

  // Mismatched module rejected
  r = await call("POST", "/v1/facilities/" + fac + "/activate-module", "alice", {
    activation_code: codeRaw,
    module_code: "opd"
  });
  assert.equal(r.status, 404);

  // Correct activation code succeeds
  r = await call("POST", "/v1/facilities/" + fac + "/activate-module", "alice", {
    activation_code: codeRaw,
    module_code: "advanced_analytics"
  });
  assert.equal(r.status, 200);
  assert.equal(r.json.ok, true);
  assert.equal(r.json.enabled, true);

  // Duplicate redemption rejected (single-use)
  r = await call("POST", "/v1/facilities/" + fac + "/activate-module", "alice", {
    activation_code: codeRaw,
    module_code: "advanced_analytics"
  });
  assert.equal(r.status, 409);

  // Effective module reflects activation grant
  r = await call("GET", "/v1/facilities/" + fac + "/modules", "alice");
  const mod = r.json.modules.find(x => x.code === "advanced_analytics");
  assert.ok(mod);
  assert.equal(Boolean(mod.enabled), true);
});

import { requireOwner, verifyBearerUser, AuthError } from "./auth.js";
import { jsonResponse } from "./cors.js";
import type { GsApiEnv, TokenVerifierFn, VerifiedPrincipal } from "./types.js";

/** HealthOS management only. Never use this Worker for patient records. */
class HoError extends Error {
  constructor(readonly status: number, readonly code: string, message: string) {
    super(message);
  }
}
type Row = Record<string, unknown>;
type Scope = { facility: Row; role: string };
const iso = () => new Date().toISOString();
const uuid = () => crypto.randomUUID();
const seconds = () => Math.floor(Date.now() / 1000);
const isAdmin = (role: string) => role === "facility_admin" || role === "organisation_admin";
const b64url = (bytes: Uint8Array) => btoa(String.fromCharCode(...bytes))
  .replace(/\+/g, "-").replace(/\//g, "_").replace(/=/g, "");
const randomToken = () => b64url(crypto.getRandomValues(new Uint8Array(32)));
async function sha256hex(text: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text));
  return Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2, "0")).join("");
}
function str(value: unknown, max = 160): string {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}
function needed(value: unknown, name: string, max = 160): string {
  const v = str(value, max);
  if (!v) throw new HoError(400, "missing_field", name + " is required.");
  return v;
}
function email(value: unknown): string {
  const v = needed(value, "email", 254).toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(v)) throw new HoError(400, "invalid_email", "A valid email address is required.");
  return v;
}
async function bodyOf(req: Request): Promise<Row> {
  if (!req.headers.get("content-type")?.toLowerCase().includes("application/json")) {
    throw new HoError(415, "json_required", "A JSON request body is required.");
  }
  const raw = await req.text();
  if (!raw || raw.length > 16_384) throw new HoError(413, "invalid_body_size", "Request body must be smaller than 16 KB.");
  let v: unknown;
  try { v = JSON.parse(raw); } catch { throw new HoError(400, "invalid_json", "Invalid JSON."); }
  if (!v || typeof v !== "object" || Array.isArray(v)) throw new HoError(400, "invalid_json", "Expected an object.");
  return v as Row;
}
async function first(env: GsApiEnv, sql: string, ...vals: unknown[]): Promise<Row | null> {
  return env.DB.prepare(sql).bind(...vals).first<Row>();
}
async function rows(env: GsApiEnv, sql: string, ...vals: unknown[]): Promise<Row[]> {
  return (await env.DB.prepare(sql).bind(...vals).all<Row>()).results;
}
async function run(env: GsApiEnv, sql: string, ...vals: unknown[]): Promise<number> {
  const result = await env.DB.prepare(sql).bind(...vals).run();
  return result.meta?.changes ?? 0;
}
async function audit(env: GsApiEnv, actor: string, fac: string | null, action: string, subject: string | null) {
  await run(env, "INSERT INTO ho_admin_audit(id,actor_uid,facility_id,action,subject_id,created_at) VALUES(?,?,?,?,?,?)",
    uuid(), actor, fac, action, subject, iso());
}
async function access(env: GsApiEnv, uid: string, facId: string, adminOnly = false): Promise<Scope> {
  const permission = await first(env,
    "SELECT target.id,target.organisation_id,target.display_name,target.state,m.role " +
    "FROM ho_facilities target JOIN ho_facilities own ON own.organisation_id=target.organisation_id " +
    "JOIN ho_memberships m ON m.facility_id=own.id " +
    "WHERE target.id=? AND m.uid=? AND m.state='active' " +
    "AND (m.facility_id=target.id OR m.role='organisation_admin') " +
    "ORDER BY CASE m.role WHEN 'organisation_admin' THEN 0 WHEN 'facility_admin' THEN 1 ELSE 2 END LIMIT 1",
    facId, uid);
  if (!permission) throw new HoError(404, "facility_not_found", "Facility unavailable to this account.");
  if (adminOnly && !isAdmin(String(permission.role))) {
    throw new HoError(403, "facility_admin_required", "Facility administrator permission required.");
  }
  return { facility: permission, role: String(permission.role) };
}
function active(scope: Scope) {
  if (scope.facility.state !== "active") throw new HoError(409, "facility_pending_approval",
    "Facility is not yet approved for staff provisioning or clinical operation.");
}
async function count(env: GsApiEnv, sql: string, ...vals: unknown[]): Promise<number> {
  const row = await first(env, sql, ...vals);
  return Number(row?.n ?? 0);
}
async function knownModule(env: GsApiEnv, code: string): Promise<Row> {
  const clean = code.startsWith("healthos_") ? code.substring("healthos_".length) : code;
  let mod = await first(env, "SELECT * FROM ho_module_catalog WHERE code=?", code);
  if (!mod && clean !== code) {
    mod = await first(env, "SELECT * FROM ho_module_catalog WHERE code=?", clean);
  }
  if (!mod) {
    mod = await first(env, "SELECT * FROM ho_module_catalog WHERE code=?", "healthos_" + code);
  }
  if (!mod) throw new HoError(404, "module_not_found", "Unknown module.");
  return mod;
}
async function availableFacilities(env: GsApiEnv, uid: string): Promise<Row[]> {
  return rows(env, "SELECT DISTINCT f.* FROM ho_facilities f " +
    "JOIN ho_facilities origin ON origin.organisation_id=f.organisation_id " +
    "JOIN ho_memberships m ON m.facility_id=origin.id " +
    "WHERE m.uid=? AND m.state='active' AND (m.role='organisation_admin' OR m.facility_id=f.id) " +
    "ORDER BY f.created_at DESC", uid);
}
async function adminFacilities(env: GsApiEnv, uid: string): Promise<Row[]> {
  return rows(env,
    "SELECT DISTINCT f.* FROM ho_facilities f JOIN ho_facilities scope ON scope.organisation_id=f.organisation_id " +
    "JOIN ho_memberships m ON m.facility_id=scope.id " +
    "WHERE m.uid=? AND m.state='active' AND " +
    "((m.role='organisation_admin') OR (m.role='facility_admin' AND m.facility_id=f.id)) ORDER BY f.created_at DESC",
    uid);
}
function parseUid(raw: string): string {
  if (!/^[A-Za-z0-9_-]{1,128}$/.test(raw)) throw new HoError(400, "invalid_uid", "Invalid Firebase UID.");
  return raw;
}
function parseId(raw: string): string {
  if (!/^[a-zA-Z0-9_-]{5,100}$/.test(raw)) throw new HoError(400, "invalid_id", "Invalid resource ID.");
  return raw;
}
async function writeFacility(req: Request, env: GsApiEnv, me: VerifiedPrincipal) {
  const payload = await bodyOf(req);
  const display = needed(payload.display_name, "display_name", 160);
  const type = needed(payload.facility_type, "facility_type", 60);
  const region = needed(payload.region, "region", 100);
  const district = needed(payload.district, "district", 100);
  const officialId = str(payload.facility_identifier, 80) || null;
  const where = (payload.location && typeof payload.location === "object" && !Array.isArray(payload.location))
    ? payload.location as Row : {};
  const community = str(where.community ?? payload.community, 100);
  const country = str(where.country ?? payload.country, 80) || "Ghana";
  const subdistrict = str(payload.subdistrict, 100);
  const requestKey = str(req.headers.get("idempotency-key"), 100);
  if (!requestKey || !/^[\w-]{8,100}$/.test(requestKey)) {
    throw new HoError(400, "idempotency_key_required", "Supply a unique Idempotency-Key header.");
  }
  const prior = await first(env, "SELECT facility_id FROM ho_creation_keys WHERE uid=? AND request_key=?", me.uid, requestKey);
  if (prior) {
    const facility = await first(env, "SELECT * FROM ho_facilities WHERE id=? AND created_by_uid=?", prior.facility_id, me.uid);
    return { status: 200, payload: { facility, already_created: true } };
  }
  const orgId = "org_" + uuid(), id = "fac_" + uuid(), now = iso();
  try {
    await env.DB.batch([
      env.DB.prepare("INSERT INTO ho_organisations(id,display_name,owner_uid,created_at) VALUES(?,?,?,?)")
        .bind(orgId, display, me.uid, now),
      env.DB.prepare("INSERT INTO ho_facilities(id,organisation_id,display_name,facility_type,country,region,district,subdistrict,community,official_identifier,state,created_by_uid,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)")
        .bind(id, orgId, display, type, country, region, district, subdistrict, community, officialId, "provisional", me.uid, now, now),
      env.DB.prepare("INSERT INTO ho_memberships(id,facility_id,uid,email,role,state,created_at) VALUES(?,?,?,?,?,?,?)")
        .bind(uuid(), id, me.uid, me.email, "organisation_admin", "active", now),
      env.DB.prepare("INSERT INTO ho_creation_keys(uid,request_key,facility_id) VALUES(?,?,?)")
        .bind(me.uid, requestKey, id),
      env.DB.prepare("INSERT INTO ho_admin_audit(id,actor_uid,facility_id,action,subject_id,created_at) VALUES(?,?,?,?,?,?)")
        .bind(uuid(), me.uid, id, "facility.created.provisional", id, now),
    ]);
  } catch (err) {
    const replay = await first(env, "SELECT facility_id FROM ho_creation_keys WHERE uid=? AND request_key=?", me.uid, requestKey);
    if (replay) {
      const facility = await first(env, "SELECT * FROM ho_facilities WHERE id=? AND created_by_uid=?", replay.facility_id, me.uid);
      return { status: 200, payload: { facility, already_created: true } };
    }
    if (String(err).includes("UNIQUE")) throw new HoError(409, "facility_identifier_conflict", "This official identifier is already registered in your organisation.");
    throw err;
  }
  return { status: 201, payload: { facility: await first(env, "SELECT * FROM ho_facilities WHERE id=?", id) } };
}
async function invitation(req: Request, env: GsApiEnv, me: VerifiedPrincipal, facId: string) {
  const scope = await access(env, me.uid, facId, true); active(scope);
  const p = await bodyOf(req);
  const invited = email(p.email);
  const role = str(p.role) || "clinical_staff";
  if (role !== "clinical_staff" && role !== "facility_admin") throw new HoError(400, "invalid_role", "Invalid invitation role.");
  const token = randomToken();
  const expires = seconds() + 48 * 3600;
  const id = "inv_" + uuid();
  await run(env, "INSERT INTO ho_invitations(id,facility_id,invited_email,role,token_hash,created_by_uid,expires_at,created_at) VALUES(?,?,?,?,?,?,?,?)",
    id, facId, invited, role, await sha256hex(token), me.uid, expires, iso());
  await audit(env, me.uid, facId, "invitation.issued", id);
  return { token, invitation_id: id, expires_at: new Date(expires * 1000).toISOString(), email: invited, role };
}
async function redeem(req: Request, env: GsApiEnv, me: VerifiedPrincipal) {
  const p = await bodyOf(req);
  const token = needed(p.token, "token", 160);
  if (!me.email) throw new HoError(403, "verified_email_required", "Verified email address required.");
  const digest = await sha256hex(token);
  const inv = await first(env, "SELECT i.*,f.state AS facility_state FROM ho_invitations i JOIN ho_facilities f ON f.id=i.facility_id WHERE i.token_hash=?", digest);
  if (!inv || inv.redeemed_at || inv.revoked_at || Number(inv.expires_at) <= seconds() || inv.invited_email !== me.email.toLowerCase()) {
    throw new HoError(403, "invalid_invitation", "Invitation invalid, expired, used or bound to another email.");
  }
  if (inv.facility_state !== "active") throw new HoError(409, "facility_pending_approval", "Facility is awaiting approval.");
  const exists = await first(env, "SELECT id FROM ho_memberships WHERE facility_id=? AND uid=?", inv.facility_id, me.uid);
  if (exists) throw new HoError(409, "membership_exists", "Membership exists; ask administrator to update access.");
  const now = iso();
  const insert = env.DB.prepare("INSERT INTO ho_memberships(id,facility_id,uid,email,role,state,created_at) " +
    "SELECT ?,facility_id,?,?,role,'active',? FROM ho_invitations " +
    "WHERE token_hash=? AND invited_email=? AND redeemed_at IS NULL AND revoked_at IS NULL AND expires_at>?")
    .bind(uuid(), me.uid, me.email.toLowerCase(), now, digest, me.email.toLowerCase(), seconds());
  const consume = env.DB.prepare("UPDATE ho_invitations SET redeemed_at=?,redeemed_by_uid=? " +
    "WHERE token_hash=? AND invited_email=? AND redeemed_at IS NULL AND revoked_at IS NULL AND expires_at>?")
    .bind(now, me.uid, digest, me.email.toLowerCase(), seconds());
  const results = await env.DB.batch([insert, consume]);
  const changes = (results as {meta?: {changes?:number}}[])[0]?.meta?.changes ?? 0;
  if (changes !== 1) throw new HoError(409, "invitation_already_claimed", "Invitation already claimed.");
  await audit(env, me.uid, String(inv.facility_id), "invitation.redeemed", String(inv.id));
  return { facility_id: inv.facility_id, role: inv.role, state: "active" };
}
function decodeUrl(s: string): Uint8Array<ArrayBuffer> {
  if (!/^[A-Za-z0-9_-]+$/.test(s) || s.length > 4096) throw new HoError(400, "invalid_key_encoding", "Invalid base64url encoding.");
  const bytes = atob(s.replace(/-/g, "+").replace(/_/g, "/") + "=".repeat((4 - s.length % 4) % 4));
  const data = new Uint8Array(bytes.length);
  for (let i=0;i<bytes.length;i++) data[i] = bytes.charCodeAt(i);
  return data;
}
async function enroll(req: Request, env: GsApiEnv, me: VerifiedPrincipal, facId: string) {
  const scope = await access(env, me.uid, facId); active(scope);
  const p = await bodyOf(req);
  const challengeId = needed(p.challenge_id, "challenge_id", 100);
  const publicKey = needed(p.public_key_spki, "public_key_spki", 3000);
  const sig = needed(p.signature, "signature", 400);
  const label = needed(p.display_name, "display_name", 90);
  const platform = str(p.platform, 40) || "unknown";
  const challenge = await first(env, "SELECT * FROM ho_device_challenges WHERE id=? AND facility_id=? AND uid=?",
    challengeId, facId, me.uid);
  if (!challenge || challenge.consumed_at || Number(challenge.expires_at) <= seconds()) {
    throw new HoError(403, "challenge_expired", "Enrollment challenge expired or used.");
  }
  let verified = false;
  try {
    const key = await crypto.subtle.importKey("spki", decodeUrl(publicKey), {name: "ECDSA", namedCurve: "P-256"}, false, ["verify"]);
    const statement = "healthos-device-enrollment:v1:" + challengeId + ":" + challenge.nonce + ":" + facId + ":" + me.uid;
    verified = await crypto.subtle.verify({name: "ECDSA", hash: "SHA-256"}, key, decodeUrl(sig), new TextEncoder().encode(statement));
  } catch { verified = false; }
  if (!verified) throw new HoError(403, "device_proof_invalid", "Invalid device cryptographic enrollment proof.");
  const fp = await sha256hex(publicKey);
  const id = "dev_" + uuid(), now = iso();
  const entries = await env.DB.batch([
    env.DB.prepare("INSERT INTO ho_devices(id,facility_id,uid,display_name,platform,public_key_spki,public_key_fingerprint,state,created_at) " +
      "SELECT ?,?,?,?,?,?,?,'pending',? FROM ho_device_challenges WHERE id=? AND facility_id=? AND uid=? AND consumed_at IS NULL AND expires_at>?")
      .bind(id, facId, me.uid, label, platform, publicKey, fp, now, challengeId, facId, me.uid, seconds()),
    env.DB.prepare("UPDATE ho_device_challenges SET consumed_at=? WHERE id=? AND facility_id=? AND uid=? AND consumed_at IS NULL")
      .bind(now, challengeId, facId, me.uid)
  ]);
  const changes = (entries as {meta?:{changes?:number}}[])[0]?.meta?.changes ?? 0;
  if (changes !== 1) throw new HoError(409, "challenge_already_used", "Enrollment challenge already used.");
  await audit(env, me.uid, facId, "device.pending", id);
  return { id, state: "pending", public_key_fingerprint: fp, display_name: label };
}
async function listModules(env: GsApiEnv, facId: string, uid: string, adminView: boolean) {
  const result = await rows(env,
    "SELECT c.code,c.display_name,c.tier,c.requires_capability,COALESCE(s.enabled,0) enabled, " +
    "CASE WHEN g.revoked_at IS NULL AND g.facility_id IS NOT NULL THEN 1 ELSE 0 END premium_granted, " +
    "COALESCE(a.allowed,0) staff_allowed, COALESCE(cap.state,'not_configured') capability_state " +
    "FROM ho_module_catalog c LEFT JOIN ho_module_settings s ON s.module_code=c.code AND s.facility_id=? " +
    "LEFT JOIN ho_premium_grants g ON g.module_code=c.code AND g.facility_id=? " +
    "LEFT JOIN ho_staff_modules a ON a.module_code=c.code AND a.facility_id=? AND a.uid=? LEFT JOIN ho_facility_capabilities cap ON cap.module_code=c.code AND cap.facility_id=? ORDER BY c.code",
    facId, facId, facId, uid, facId);
  return result.filter(m => adminView || (
    Number(m.enabled) === 1 && Number(m.staff_allowed) === 1 &&
    (Number(m.requires_capability)===0 || m.capability_state==='approved') &&
    (m.tier === "community" || Number(m.premium_granted) === 1)));
}

export async function handleHealthOsAdminRequest(
  req: Request, env: GsApiEnv, origin: string | null, path: string,
  verifier: TokenVerifierFn
): Promise<Response> {
  const respond = (status: number, data: Row) => jsonResponse(status, data, origin);
  try {
    const me = await verifyBearerUser(req, env, verifier);
    if (!me.emailVerified || !me.email) throw new HoError(403, "email_not_verified", "Verified Firebase email required.");
    const method = req.method;
    if (method === "GET" && path === "/v1/organisations") {
      const permitted=await first(env,"SELECT id FROM ho_memberships WHERE uid=? AND state='active' AND role IN ('organisation_admin','facility_admin') LIMIT 1",me.uid);
      if (!permitted) throw new HoError(403,"admin_required","HealthOS administrator access required.");
      return respond(200, { items: await rows(env, "SELECT DISTINCT o.* FROM ho_organisations o " +
        "JOIN ho_facilities f ON f.organisation_id=o.id JOIN ho_facilities scope ON scope.organisation_id=o.id " +
        "JOIN ho_memberships m ON m.facility_id=scope.id WHERE m.uid=? AND m.state='active' " +
        "AND (m.role='organisation_admin' OR m.facility_id=f.id) ORDER BY o.created_at DESC", me.uid) });
    }
    if (method === "GET" && path === "/v1/onboarding/status") return respond(200, { facilities: await availableFacilities(env, me.uid) });
    if (method === "POST" && path === "/v1/facilities/self-onboarding") {
      const created = await writeFacility(req, env, me);
      return respond(created.status, created.payload);
    }
    if (method === "POST" && path === "/v1/facility-invitations/redeem") {
      return respond(200, await redeem(req, env, me));
    }
    if (method === "GET" && path === "/v1/healthos/admin/overview") {
      const allowed = await first(env, "SELECT id FROM ho_memberships WHERE uid=? AND state='active' AND role IN ('organisation_admin','facility_admin') LIMIT 1",me.uid);
      if (!allowed) throw new HoError(403,"admin_required","HealthOS administrator access required.");
      const fs = await adminFacilities(env, me.uid);
      const ids = fs.map(f => String(f.id));
      let staff = 0, devices = 0, active = 0;
      for (const id of ids) {
        staff += await count(env, "SELECT COUNT(*) n FROM ho_memberships WHERE facility_id=? AND state='active'", id);
        devices += await count(env, "SELECT COUNT(*) n FROM ho_devices WHERE facility_id=? AND state='approved'", id);
        if (fs.find(f=>f.id===id)?.state === "active") active++;
      }
      return respond(200, { facilities: fs.length, active_facilities: active,
        provisional_facilities: fs.length-active, active_memberships: staff, approved_devices: devices });
    }
    const ownerApproval = /^\/v1\/healthos\/owner\/facilities\/([^/]+)\/approve$/.exec(path);
    if (method === "POST" && ownerApproval) {
      // Owner role is NOT a facility management role unless separately granted.
      await requireOwner(req, env, verifier);
      const id = parseId(ownerApproval[1]!);
      const changed = await run(env, "UPDATE ho_facilities SET state='active',updated_at=? WHERE id=? AND state='provisional'", iso(), id);
      if (changed !== 1) throw new HoError(404, "approval_unavailable", "Provisional facility not found.");
      await audit(env, me.uid, id, "facility.approved", id);
      return respond(200, {facility_id:id, state:"active"});
    }
    const ownerGrant = /^\/v1\/healthos\/owner\/facilities\/([^/]+)\/modules\/([a-z_]+)\/(grant|revoke)$/.exec(path);
    if (method === "POST" && ownerGrant) {
      await requireOwner(req, env, verifier);
      const id=parseId(ownerGrant[1]!), code=ownerGrant[2]!, action=ownerGrant[3]!;
      const facility=await first(env,"SELECT id FROM ho_facilities WHERE id=? AND state='active'",id);
      if (!facility) throw new HoError(404,"facility_not_found","Approved facility not found.");
      const mod=await knownModule(env,code);
      if (mod.tier!=="premium") throw new HoError(400,"not_premium","Core Community modules do not require grants.");
      if (action==="grant") {
        await run(env,"INSERT INTO ho_premium_grants(facility_id,module_code,issued_by,issued_at,revoked_at) VALUES(?,?,?,?,NULL) " +
          "ON CONFLICT(facility_id,module_code) DO UPDATE SET issued_by=excluded.issued_by,issued_at=excluded.issued_at,revoked_at=NULL",
          id,code,me.uid,iso());
      } else {
        await run(env,"UPDATE ho_premium_grants SET revoked_at=? WHERE facility_id=? AND module_code=? AND revoked_at IS NULL",iso(),id,code);
      }
      await audit(env,me.uid,id,"premium."+action,code);
      return respond(200,{facility_id:id,module_code:code,granted:action==="grant"});
    }
    const ownerCapability=/^\/v1\/healthos\/owner\/facilities\/([^/]+)\/capabilities\/([a-z_]+)\/approve$/.exec(path);
    if (method==="POST" && ownerCapability) {
      await requireOwner(req,env,verifier);
      const facId=parseId(ownerCapability[1]!),code=ownerCapability[2]!;
      const fac=await first(env,"SELECT id,state FROM ho_facilities WHERE id=?",facId);
      if (!fac || fac.state!=="active") throw new HoError(404,"facility_unavailable","Approved facility not found.");
      const module=await knownModule(env,code);
      if (Number(module.requires_capability)===0) throw new HoError(400,"capability_not_required","No clinical capability review required.");
      const changed=await run(env,
        "UPDATE ho_facility_capabilities SET state='approved',approved_by=?,updated_at=? WHERE facility_id=? AND module_code=? AND state='pending'",
        me.uid,iso(),facId,code);
      if (changed!==1) throw new HoError(409,"capability_not_requested","Facility has no pending capability request.");
      await audit(env,me.uid,facId,"capability.approved",code);
      return respond(200,{facility_id:facId,module:code,state:"approved"});
    }
    const ownerActivationCodes = /^\/v1\/(?:healthos\/)?owner\/facilities\/([^/]+)\/activation-codes(?:\/([^/]+))?$/.exec(path);
    if (ownerActivationCodes) {
      await requireOwner(req, env, verifier);
      const facId = parseId(ownerActivationCodes[1]!);
      const codeId = ownerActivationCodes[2];

      if (method === "GET") {
        const rowsList = await rows(
          env,
          "SELECT id, facility_id, module_code, code_raw as activation_code, state, created_at, redeemed_at, expires_at " +
          "FROM ho_activation_codes WHERE facility_id=? ORDER BY created_at DESC",
          facId
        );
        return respond(200, { items: rowsList });
      }

      if (method === "POST" && !codeId) {
        const p = await bodyOf(req);
        const moduleCode = String(p.module_id || p.module_code || "").trim();
        await knownModule(env, moduleCode);

        const chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        const randomChunk = (len: number) => {
          let s = "";
          for (let i = 0; i < len; i++) {
            s += chars[Math.floor(Math.random() * chars.length)];
          }
          return s;
        };
        const codeRaw = `HO${randomChunk(2)}-${randomChunk(4)}-${randomChunk(4)}-${randomChunk(4)}`;
        const normalized = codeRaw.replace(/-/g, "");
        const id = `code_${Date.now()}_${randomChunk(4).toLowerCase()}`;
        const expiresAt = Math.floor(Date.now() / 1000) + 30 * 86400; // 30 days

        await run(
          env,
          "INSERT INTO ho_activation_codes(id, facility_id, module_code, code_hash, code_raw, state, created_at, expires_at) " +
          "VALUES(?,?,?,?,?,'active',?,?)",
          id, facId, moduleCode, normalized, codeRaw, iso(), expiresAt
        );

        await audit(env, me.uid, facId, "activation_code.issued", `${moduleCode}:${id}`);

        return respond(201, {
          id,
          facility_id: facId,
          module_id: moduleCode,
          activation_code: codeRaw,
          state: "active",
          created_at: iso(),
          expires_at: expiresAt,
        });
      }

      if (method === "DELETE" && codeId) {
        await run(
          env,
          "UPDATE ho_activation_codes SET state='revoked' WHERE id=? AND facility_id=?",
          codeId, facId
        );
        await audit(env, me.uid, facId, "activation_code.revoked", codeId);
        return respond(200, { revoked: true, id: codeId });
      }
    }
    if (method === "GET" && path === "/v1/activities") {
      const allowed = await first(env, "SELECT id FROM ho_memberships WHERE uid=? AND state='active' AND role IN ('organisation_admin','facility_admin') LIMIT 1",me.uid);
      if (!allowed) throw new HoError(403,"admin_required","HealthOS administrator access required.");
      const fs = await adminFacilities(env, me.uid);
      const events: Row[] = [];
      for (const f of fs) events.push(...await rows(env, "SELECT id,action,subject_id,created_at FROM ho_admin_audit WHERE facility_id=? ORDER BY created_at DESC LIMIT 15", f.id));
      events.sort((a,b) => String(b.created_at).localeCompare(String(a.created_at)));
      return respond(200, {items:events.slice(0,40)});
    }
    const m = /^\/v1\/facilities\/([^/]+)(?:\/(.*))?$/.exec(path);
    if (!m) return respond(404, {error:{code:"not_found",message:"Unknown HealthOS route."}});
    const facId = parseId(m[1]!);
    const suffix = m[2] ?? "";
    const adminOnly = suffix !== "effective-modules" && suffix !== "devices/challenge" && suffix !== "devices";
    const scope = await access(env, me.uid, facId, adminOnly);
    if (!suffix && method === "GET") return respond(200, { facility: await first(env, "SELECT * FROM ho_facilities WHERE id=?", facId) });
    if (!suffix && method === "PATCH") {
      const p = await bodyOf(req);
      const fields: string[] = [], values: unknown[] = [];
      for (const [from,to,max] of [["display_name","display_name",160],["region","region",100],
        ["district","district",100],["subdistrict","subdistrict",100],["community","community",100],
        ["facility_identifier","official_identifier",80]] as const) {
        if (!(from in p)) continue;
        const v = str(p[from], max);
        if (!v && from !== "facility_identifier" && from !== "subdistrict" && from !== "community") {
          throw new HoError(400,"missing_field", from + " cannot be empty.");
        }
        fields.push(to + "=?"); values.push(v || null);
      }
      if (fields.length === 0) throw new HoError(400,"no_changes","No editable fields supplied.");
      await run(env, "UPDATE ho_facilities SET " + fields.join(",") + ",updated_at=? WHERE id=?", ...values,iso(),facId);
      await audit(env,me.uid,facId,"facility.updated",facId);
      return respond(200,{facility:await first(env,"SELECT * FROM ho_facilities WHERE id=?",facId)});
    }
    if (suffix === "staff" && method === "GET") {
      return respond(200,{items:await rows(env,"SELECT uid,email,role,state,created_at,revoked_at FROM ho_memberships WHERE facility_id=? ORDER BY created_at",facId)});
    }
    const staffChange=/^staff\/([^/]+)\/(role|revoke)$/.exec(suffix);
    if (staffChange && method==="POST") {
      const targetUid=parseUid(staffChange[1]!), action=staffChange[2]!;
      if (targetUid===me.uid) throw new HoError(409,"self_management_forbidden","Cannot change your own administrator role or revoke yourself.");
      const target=await first(env,"SELECT role,state FROM ho_memberships WHERE facility_id=? AND uid=?",facId,targetUid);
      if (!target || target.state!=="active") throw new HoError(404,"staff_unavailable","No active staff membership.");
      if (target.role==="organisation_admin" && scope.role!=="organisation_admin") {
        throw new HoError(403,"organisation_admin_required","Only organisation administrators may manage organisation administrators.");
      }
      if (action==="role") {
        const p=await bodyOf(req), role=str(p.role,40);
        if (!["organisation_admin","facility_admin","clinical_staff"].includes(role)) throw new HoError(400,"invalid_role","Unsupported facility role.");
        if (role==="organisation_admin" && scope.role!=="organisation_admin") {
          throw new HoError(403,"organisation_admin_required","Organisation administrator delegation is restricted.");
        }
        await run(env,"UPDATE ho_memberships SET role=? WHERE facility_id=? AND uid=? AND state='active'",role,facId,targetUid);
        await audit(env,me.uid,facId,"staff.role_changed",targetUid);
        return respond(200,{uid:targetUid,role});
      }
      const now=iso();
      const results=await env.DB.batch([
        env.DB.prepare("UPDATE ho_memberships SET state='revoked',revoked_at=? WHERE facility_id=? AND uid=? AND state='active'")
          .bind(now,facId,targetUid),
        env.DB.prepare("UPDATE ho_devices SET state='revoked',revoked_at=? WHERE facility_id=? AND uid=? AND state IN ('pending','approved')")
          .bind(now,facId,targetUid)
      ]);
      const countChanged=(results as {meta?:{changes?:number}}[])[0]?.meta?.changes??0;
      if (countChanged!==1) throw new HoError(409,"membership_state_changed","Staff membership already changed.");
      await audit(env,me.uid,facId,"staff.revoked",targetUid);
      return respond(200,{uid:targetUid,state:"revoked"});
    }
    if (suffix === "invitations" && method === "POST") return respond(201,await invitation(req,env,me,facId));
    if (suffix === "invitations" && method === "GET") {
      return respond(200,{items:await rows(env,"SELECT id,invited_email,role,expires_at,redeemed_at,revoked_at,created_at FROM ho_invitations WHERE facility_id=? ORDER BY created_at DESC LIMIT 100",facId)});
    }
    if (suffix === "devices" && method === "GET") {
      const admin = isAdmin(scope.role);
      return respond(200,{items:await rows(env,
        "SELECT id,display_name,platform,public_key_fingerprint,state,created_at,approved_at,revoked_at FROM ho_devices WHERE facility_id=? " +
        (admin?"":"AND uid=? ") + "ORDER BY created_at DESC", ...(admin?[facId]:[facId,me.uid]))});
    }
    if (suffix === "devices/challenge" && method === "POST") {
      active(scope);
      const id="ch_"+uuid(), nonce=randomToken(), exp=seconds()+300;
      await run(env,"INSERT INTO ho_device_challenges(id,facility_id,uid,nonce,expires_at) VALUES(?,?,?,?,?)",id,facId,me.uid,nonce,exp);
      return respond(201,{challenge_id:id,nonce,expires_at:new Date(exp*1000).toISOString(),algorithm:"ECDSA-P256-SHA256"});
    }
    if (suffix === "devices" && method === "POST") return respond(202,await enroll(req,env,me,facId));
    const devAction = /^devices\/([^/]+)\/(approve|revoke)$/.exec(suffix);
    if (method === "POST" && devAction) {
      const devId=parseId(devAction[1]!), action=devAction[2]!, now=iso();
      const changed = action==="approve"
        ? await run(env,"UPDATE ho_devices SET state='approved',approved_by_uid=?,approved_at=? WHERE id=? AND facility_id=? AND state='pending'",me.uid,now,devId,facId)
        : await run(env,"UPDATE ho_devices SET state='revoked',revoked_at=? WHERE id=? AND facility_id=? AND state IN ('pending','approved')",now,devId,facId);
      if (changed!==1) throw new HoError(404,"device_unavailable","Device not found in an actionable state.");
      await audit(env,me.uid,facId,"device."+action,devId);
      return respond(200,{id:devId,state:action==="approve"?"approved":"revoked"});
    }
    const capRequest=/^capabilities\/([a-z_]+)\/request$/.exec(suffix);
    if (capRequest && method==="POST") {
      active(scope);
      const code=capRequest[1]!,module=await knownModule(env,code);
      if (Number(module.requires_capability)===0) throw new HoError(400,"capability_not_required","Module does not require clinical capability approval.");
      await run(env,"INSERT INTO ho_facility_capabilities(facility_id,module_code,state,requested_by,updated_at) VALUES(?,?,'pending',?,?) "+
        "ON CONFLICT(facility_id,module_code) DO UPDATE SET state='pending',requested_by=excluded.requested_by,approved_by=NULL,updated_at=excluded.updated_at",
        facId,code,me.uid,iso());
      await audit(env,me.uid,facId,"capability.requested",code);
      return respond(202,{facility_id:facId,module:code,state:"pending"});
    }
    if (suffix==="modules" && method==="GET") {
      const mods = await listModules(env,facId,me.uid,true);
      return respond(200,{modules:mods, items:mods});
    }
    if (suffix==="effective-modules" && method==="GET") {
      active(scope);
      const mods = await listModules(env,facId,me.uid,false);
      return respond(200,{modules:mods, items:mods});
    }
    if (suffix==="activate-module" && method==="POST") {
      active(scope);
      const p = await bodyOf(req);
      const rawCode = String(p.activation_code || "").trim();
      const moduleCode = String(p.module_code || p.module_id || "").trim();
      if (!rawCode || !moduleCode) {
        throw new HoError(400, "missing_fields", "activation_code and module_code are required.");
      }
      await knownModule(env, moduleCode);

      const normalized = rawCode.replace(/[\s-]/g, "").toUpperCase();
      if (normalized.length !== 16) {
        throw new HoError(400, "invalid_code_format", "Activation code must be 16 alphanumeric characters.");
      }

      const codeRecord = await first(
        env,
        "SELECT id, facility_id, module_code, state, expires_at FROM ho_activation_codes " +
        "WHERE facility_id=? AND module_code=? AND (code_hash=? OR code_raw=? OR replace(code_raw,'-','')=?)",
        facId, moduleCode, normalized, rawCode, normalized
      );

      if (!codeRecord) {
        throw new HoError(404, "code_not_found", "Activation code does not exist for this facility and module. Please check the code in GS Console.");
      }

      if (codeRecord.state === "redeemed") {
        throw new HoError(409, "code_already_redeemed", "This activation code has already been redeemed.");
      }

      if (codeRecord.state !== "active") {
        throw new HoError(400, "code_inactive", `This activation code is ${codeRecord.state}.`);
      }

      const nowSec = Math.floor(Date.now() / 1000);
      if (Number(codeRecord.expires_at) < nowSec) {
        throw new HoError(410, "code_expired", "This activation code has expired.");
      }

      await run(
        env,
        "UPDATE ho_activation_codes SET state='redeemed', redeemed_at=?, redeemed_by_uid=? WHERE id=?",
        iso(), me.uid, codeRecord.id
      );

      await run(
        env,
        "INSERT INTO ho_premium_grants(facility_id, module_code, issued_by, issued_at, revoked_at) VALUES(?,?,?,?,NULL) " +
        "ON CONFLICT(facility_id, module_code) DO UPDATE SET issued_by=excluded.issued_by, issued_at=excluded.issued_at, revoked_at=NULL",
        facId, moduleCode, me.uid, iso()
      );

      await run(
        env,
        "INSERT INTO ho_module_settings(facility_id, module_code, enabled, updated_by, updated_at) VALUES(?,?,1,?,?) " +
        "ON CONFLICT(facility_id, module_code) DO UPDATE SET enabled=1, updated_by=excluded.updated_by, updated_at=excluded.updated_at",
        facId, moduleCode, me.uid, iso()
      );

      await audit(env, me.uid, facId, "module.activated_by_code", `${moduleCode}:${codeRecord.id}`);

      return respond(200, {
        ok: true,
        facility_id: facId,
        module_code: moduleCode,
        enabled: true,
        redeemed_at: iso(),
      });
    }
    const moduleAction=/^modules\/([a-z_]+)$/.exec(suffix);
    if (moduleAction && method==="PUT") {
      const code=moduleAction[1]!, mod=await knownModule(env,code);
      if (mod.tier!=="community") {
        const grant=await first(env,"SELECT module_code FROM ho_premium_grants WHERE facility_id=? AND module_code=? AND revoked_at IS NULL",facId,code);
        if (!grant) throw new HoError(403,"owner_grant_required","Premium entitlement requires platform owner approval.");
      }
      const p=await bodyOf(req);
      if (typeof p.enabled!=="boolean") throw new HoError(400,"invalid_enabled","enabled must be boolean.");
      await run(env,"INSERT INTO ho_module_settings(facility_id,module_code,enabled,updated_by,updated_at) VALUES(?,?,?,?,?) " +
        "ON CONFLICT(facility_id,module_code) DO UPDATE SET enabled=excluded.enabled,updated_by=excluded.updated_by,updated_at=excluded.updated_at",
        facId,code,p.enabled?1:0,me.uid,iso());
      await audit(env,me.uid,facId,"module.settings",code);
      return respond(200,{code,enabled:p.enabled});
    }
    const assign=/^staff\/([^/]+)\/modules\/([a-z_]+)$/.exec(suffix);
    if (assign && method==="PUT") {
      const staffUid=parseUid(assign[1]!), code=assign[2]!, p=await bodyOf(req);
      await knownModule(env,code);
      if (typeof p.allowed!=="boolean") throw new HoError(400,"invalid_allowed","allowed must be boolean.");
      const staff=await first(env,"SELECT id FROM ho_memberships WHERE facility_id=? AND uid=? AND state='active'",facId,staffUid);
      if (!staff) throw new HoError(404,"staff_unavailable","No active staff membership.");
      await run(env,"INSERT INTO ho_staff_modules(facility_id,uid,module_code,allowed,updated_by,updated_at) VALUES(?,?,?,?,?,?) " +
        "ON CONFLICT(facility_id,uid,module_code) DO UPDATE SET allowed=excluded.allowed,updated_by=excluded.updated_by,updated_at=excluded.updated_at",
        facId,staffUid,code,p.allowed?1:0,me.uid,iso());
      await audit(env,me.uid,facId,"staff.module_assigned",staffUid);
      return respond(200,{uid:staffUid,module:code,allowed:p.allowed});
    }
    if (suffix==="backup-settings" && method==="GET") {
      const row=await first(env,"SELECT policy_json,updated_at FROM ho_backup_policies WHERE facility_id=?",facId);
      return respond(200,row?{...JSON.parse(String(row.policy_json)),updated_at:row.updated_at}:{enabled:false,status:"not_configured"});
    }
    if (suffix==="backup-settings" && method==="PUT") {
      const p=await bodyOf(req);
      if (typeof p.enabled!=="boolean") throw new HoError(400,"invalid_enabled","enabled must be boolean.");
      const retention=Number(p.retention_days);
      if (!Number.isInteger(retention)||retention<1||retention>365) throw new HoError(400,"invalid_retention","Retention must be 1–365 days.");
      const policy=JSON.stringify({enabled:p.enabled,retention_days:retention,status:"policy_only"});
      await run(env,"INSERT INTO ho_backup_policies(facility_id,policy_json,updated_by,updated_at) VALUES(?,?,?,?) " +
        "ON CONFLICT(facility_id) DO UPDATE SET policy_json=excluded.policy_json,updated_by=excluded.updated_by,updated_at=excluded.updated_at",
        facId,policy,me.uid,iso());
      await audit(env,me.uid,facId,"backup.policy_updated",facId);
      return respond(200,{enabled:p.enabled,retention_days:retention,status:"policy_only"});
    }
    if (suffix==="local-access" && method==="GET") {
      return respond(200,{available:false,reason:"no_verified_native_hub"});
    }
    return respond(404,{error:{code:"not_found",message:"Unknown HealthOS route."}});
  } catch (err) {
    if (err instanceof HoError || err instanceof AuthError) {
      return respond(err.status,{error:{code:err.code,message:err.message}});
    }
    return respond(500,{error:{code:"internal_error",message:"HealthOS control plane error."}});
  }
}

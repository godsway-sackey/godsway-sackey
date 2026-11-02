import {
  AuthError,
  defaultFirebaseTokenVerifier,
  extractBearerToken,
  requireOwner,
  verifyBearerUser,
} from "./auth.js";
import { buildCorsHeaders, jsonResponse } from "./cors.js";
import { handleHealthOsAdminRequest } from "./healthos_admin.js";
import {
  checkPublicRateLimit,
  inspectDailyWriteQuota,
  recordDailyWriteUsage,
} from "./quota.js";
import {
  normalizeAppId,
  type GsApiEnv,
  type TokenVerifierFn,
} from "./types.js";

const MAX_BODY_BYTES = 512 * 1024; // 512 KB hard ceiling per request
const MAX_BATCH_MUTATIONS = 50;

export interface HandleOptions {
  verifier?: TokenVerifierFn;
}

export async function handleGsApiRequest(
  request: Request,
  env: GsApiEnv,
  options: HandleOptions = {}
): Promise<Response> {
  const origin = request.headers.get("origin");
  const verifier = options.verifier ?? defaultFirebaseTokenVerifier;

  if (request.method === "OPTIONS") {
    return new Response(null, { status: 204, headers: buildCorsHeaders(origin) });
  }

  const url = new URL(request.url);
  const path = url.pathname.replace(/\/+$/, "") || "/";

  try {
    // 1. Lightweight health endpoint (0 D1 reads, 0 D1 writes)
    if (request.method === "GET" && (path === "/health" || path === "/v1/health")) {
      return jsonResponse(
        200,
        {
          ok: true,
          service: "gs-api",
          version: "1.0.0",
          firebaseProjectId: (env.FIREBASE_PROJECT_ID ?? "geesackey-2").trim(),
        },
        origin
      );
    }

    // HealthOS administration uses gs-core D1 but never stores clinical records.
    // Firebase verified identity + per-facility RBAC are enforced in its handler.
    if (path === "/v1/organisations" || path === "/v1/onboarding/status" ||
        path === "/v1/activities" || path.startsWith("/v1/facilities/") ||
        path.startsWith("/v1/facility-invitations/") || path.startsWith("/v1/healthos/") ||
        path.startsWith("/v1/owner/facilities/")) {
      return handleHealthOsAdminRequest(request, env, origin, path, verifier);
    }

    // 2. Public idempotent onboarding intake (`POST /v1/intake/onboarding`)
    if (request.method === "POST" && path === "/v1/intake/onboarding") {
      return await handleOnboardingIntake(request, env, origin);
    }

    // 3. Real support and trustee referral intake for gs-wealth (`POST /v1/wealth/referrals` & `/v1/wealth/support`)
    if (request.method === "POST" && (path === "/v1/wealth/referrals" || path === "/v1/wealth/support")) {
      return await handleWealthReferral(request, env, origin, verifier);
    }

    // 4. Owner-only gs-console routes (`/v1/owner/*`)
    if (path.startsWith("/v1/owner/")) {
      return await handleOwnerRoutes(request, env, origin, path, url, verifier);
    }

    // 5. Application-scoped authenticated routes (`/v1/:app/...`)
    const appMatch = /^\/v1\/([a-z0-9-]+)\/(me|sync\/push|sync\/pull)$/.exec(path);
    if (appMatch) {
      const appId = normalizeAppId(appMatch[1]);
      const action = appMatch[2];
      if (!appId) {
        return jsonResponse(
          404,
          { error: { code: "unknown_application", message: "Unknown application identifier." } },
          origin
        );
      }
      const principal = await verifyBearerUser(request, env, verifier);

      if (request.method === "GET" && action === "me") {
        return jsonResponse(
          200,
          {
            ok: true,
            appId,
            uid: principal.uid,
            email: principal.email,
            emailVerified: principal.emailVerified,
          },
          origin
        );
      }

      if (request.method === "POST" && action === "sync/push") {
        return await handleSyncPush(request, env, origin, appId, principal.uid);
      }

      if (request.method === "GET" && action === "sync/pull") {
        return await handleSyncPull(env, origin, url, appId, principal.uid);
      }
    }

    return jsonResponse(
      404,
      { error: { code: "not_found", message: "Endpoint not found." } },
      origin
    );
  } catch (err) {
    if (err instanceof AuthError) {
      return jsonResponse(
        err.status,
        { error: { code: err.code, message: err.message } },
        origin
      );
    }
    if (err instanceof PayloadError) {
      return jsonResponse(
        err.status,
        { error: { code: err.code, message: err.message } },
        origin
      );
    }
    return jsonResponse(
      500,
      { error: { code: "internal_error", message: "Unexpected server error." } },
      origin
    );
  }
}

class PayloadError extends Error {
  readonly status: number;
  readonly code: string;
  constructor(status: number, code: string, message: string) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

async function readJsonBody(request: Request): Promise<Record<string, unknown>> {
  const contentLength = Number.parseInt(
    request.headers.get("content-length") ?? "0",
    10
  );
  if (contentLength > MAX_BODY_BYTES) {
    throw new PayloadError(413, "payload_too_large", "Request body exceeds 512 KB limit.");
  }
  const text = await request.text();
  if (text.length > MAX_BODY_BYTES) {
    throw new PayloadError(413, "payload_too_large", "Request body exceeds 512 KB limit.");
  }
  if (!text.trim()) {
    throw new PayloadError(400, "empty_body", "JSON request body is required.");
  }
  let parsed: unknown;
  try {
    parsed = JSON.parse(text);
  } catch {
    throw new PayloadError(400, "invalid_json", "Malformed JSON request body.");
  }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
    throw new PayloadError(400, "invalid_object", "JSON body must be an object.");
  }
  return parsed as Record<string, unknown>;
}

function clientIpKey(request: Request): string {
  return (
    request.headers.get("cf-connecting-ip") ??
    request.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ??
    "local"
  );
}

function cleanString(value: unknown, maxLen: number): string {
  if (typeof value !== "string") return "";
  return value.trim().slice(0, maxLen);
}

async function handleOnboardingIntake(
  request: Request,
  env: GsApiEnv,
  origin: string | null
): Promise<Response> {
  if (!checkPublicRateLimit(`onboarding:${clientIpKey(request)}`, 15)) {
    return jsonResponse(
      429,
      { error: { code: "rate_limited", message: "Too many onboarding requests. Try later." } },
      origin
    );
  }

  const body = await readJsonBody(request);
  const appId = normalizeAppId(cleanString(body["appId"], 40));
  if (!appId) {
    throw new PayloadError(400, "invalid_app_id", "Valid canonical appId is required.");
  }

  // Consent must be an explicit boolean — never silently defaulted to true.
  if (typeof body["marketingConsent"] !== "boolean") {
    throw new PayloadError(
      400,
      "invalid_consent",
      "marketingConsent must be an explicit boolean value."
    );
  }
  if (typeof body["isGhanaUser"] !== "boolean") {
    throw new PayloadError(
      400,
      "invalid_region_flag",
      "isGhanaUser must be an explicit boolean value."
    );
  }

  const username = cleanString(body["username"], 120);
  if (!username) {
    throw new PayloadError(400, "missing_username", "Administrator display name is required.");
  }

  const installId =
    cleanString(body["installId"], 120) ||
    cleanString(request.headers.get("idempotency-key"), 120) ||
    cleanString(body["id"], 120);
  if (!installId) {
    throw new PayloadError(400, "missing_install_id", "installId or Idempotency-Key is required.");
  }

  const quota = await inspectDailyWriteQuota(env.DB, env, false);
  const extraHeaders = quota.warningHeader
    ? { "X-GS-Quota-Warning": quota.warningHeader }
    : undefined;
  if (!quota.allowed) {
    return jsonResponse(
      429,
      {
        error: {
          code: "quota_circuit_breaker",
          message: "Daily free-tier write protection active; local app setup remains unaffected.",
        },
      },
      origin,
      extraHeaders
    );
  }

  const isGhana = body["isGhanaUser"] === true;
  // Marketing / advisory follow-up applies strictly to Ghana users with explicit consent.
  const marketingConsent = isGhana && body["marketingConsent"] === true ? 1 : 0;
  const country = cleanString(body["country"], 64) || (isGhana ? "Ghana" : "International");
  const enrolledCompany = cleanString(body["enrolledCompany"], 120) || null;
  const clientTimestamp =
    cleanString(body["timestamp"], 48) || new Date().toISOString();
  const nowIso = new Date().toISOString();
  const leadId = `${appId}:${installId}`;

  const result = await env.DB.prepare(
    `INSERT INTO leads (
       id, app_id, install_id, username, country, is_ghana_user,
       marketing_consent, enrolled_company, client_timestamp, created_at
     ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10)
     ON CONFLICT (app_id, install_id) DO NOTHING`
  )
    .bind(
      leadId,
      appId,
      installId,
      username,
      country,
      isGhana ? 1 : 0,
      marketingConsent,
      enrolledCompany,
      clientTimestamp,
      nowIso
    )
    .run();

  const inserted = (result.meta?.changes ?? 0) > 0;
  if (inserted) {
    await recordDailyWriteUsage(env.DB, 1, "intake");
  }

  return jsonResponse(
    inserted ? 201 : 200,
    {
      ok: true,
      appId,
      installId,
      deduplicated: !inserted,
    },
    origin,
    extraHeaders
  );
}

async function handleWealthReferral(
  request: Request,
  env: GsApiEnv,
  origin: string | null,
  verifier: TokenVerifierFn
): Promise<Response> {
  if (!checkPublicRateLimit(`referral:${clientIpKey(request)}`, 10)) {
    return jsonResponse(
      429,
      { error: { code: "rate_limited", message: "Too many referral submissions. Try later." } },
      origin
    );
  }

  const body = await readJsonBody(request);
  if (body["consentGiven"] !== true) {
    throw new PayloadError(
      400,
      "consent_required",
      "Explicit referral contact consent is required before submitting."
    );
  }

  const fullName = cleanString(body["fullName"], 120);
  const phone = cleanString(body["phone"], 32);
  const preferredTrustee = cleanString(body["preferredTrustee"], 120) || "SmartSusu Support";
  const tierInterest = cleanString(body["tierInterest"], 80) || "SmartSusu Support Request";
  const notes = cleanString(body["notes"], 500) || null;
  const isGhanaResident = body["isGhanaResident"] !== false;

  if (fullName.length < 2) {
    throw new PayloadError(400, "invalid_name", "Full name is required.");
  }
  const digitsOnly = phone.replace(/[^0-9+]/g, "");
  if (digitsOnly.length < 9) {
    throw new PayloadError(400, "invalid_phone", "A valid contact telephone number is required.");
  }

  const idempotencyKey =
    cleanString(request.headers.get("idempotency-key"), 120) ||
    cleanString(body["idempotencyKey"], 120);
  if (!idempotencyKey) {
    throw new PayloadError(400, "missing_idempotency_key", "Idempotency-Key is required.");
  }

  // Check existing referral by idempotencyKey so network retries return exact same reference
  const existing = await env.DB.prepare(
    "SELECT referral_ref, status, created_at FROM wealth_referrals WHERE idempotency_key = ?1"
  )
    .bind(idempotencyKey)
    .first<{ referral_ref: string; status: string; created_at: string }>();

  if (existing) {
    return jsonResponse(
      200,
      {
        ok: true,
        referralRef: existing.referral_ref,
        status: existing.status,
        storedAt: existing.created_at,
        deduplicated: true,
      },
      origin
    );
  }

  const quota = await inspectDailyWriteQuota(env.DB, env, false);
  const extraHeaders = quota.warningHeader
    ? { "X-GS-Quota-Warning": quota.warningHeader }
    : undefined;
  if (!quota.allowed) {
    return jsonResponse(
      429,
      {
        error: {
          code: "quota_circuit_breaker",
          message: "Daily write limit reached; referral remains queued locally in your app.",
        },
      },
      origin,
      extraHeaders
    );
  }

  let ownerUid: string | null = null;
  if (extractBearerToken(request)) {
    try {
      const principal = await verifyBearerUser(request, env, verifier);
      ownerUid = principal.uid;
    } catch {
      // Optional auth on referral submission; keep null if unauthenticated
    }
  }

  const nowIso = new Date().toISOString();
  const suffix = idempotencyKey
    .replace(/[^a-zA-Z0-9]/g, "")
    .slice(-8)
    .toUpperCase()
    .padStart(6, "0");
  const referralRef = `GS-WLT-${nowIso.slice(0, 10).replace(/-/g, "")}-${suffix}`;
  const id = `ref_${Date.now()}_${suffix}`;

  await env.DB.prepare(
    `INSERT INTO wealth_referrals (
       id, referral_ref, idempotency_key, owner_uid, full_name, phone,
       preferred_trustee, tier_interest, notes, is_ghana_resident,
       consent_given, status, created_at
     ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9, ?10, 1, 'received', ?11)`
  )
    .bind(
      id,
      referralRef,
      idempotencyKey,
      ownerUid,
      fullName,
      phone,
      preferredTrustee,
      tierInterest,
      notes,
      isGhanaResident ? 1 : 0,
      nowIso
    )
    .run();

  await recordDailyWriteUsage(env.DB, 1, "intake");

  return jsonResponse(
    201,
    {
      ok: true,
      referralRef,
      status: "received",
      storedAt: nowIso,
      deduplicated: false,
    },
    origin,
    extraHeaders
  );
}

async function handleSyncPush(
  request: Request,
  env: GsApiEnv,
  origin: string | null,
  appId: string,
  ownerUid: string
): Promise<Response> {
  const body = await readJsonBody(request);
  const rawMutations = body["mutations"];
  if (!Array.isArray(rawMutations) || rawMutations.length === 0) {
    throw new PayloadError(400, "invalid_mutations", "mutations must be a non-empty array.");
  }
  if (rawMutations.length > MAX_BATCH_MUTATIONS) {
    throw new PayloadError(
      400,
      "batch_too_large",
      `Maximum ${MAX_BATCH_MUTATIONS} mutations per batch.`
    );
  }

  const quota = await inspectDailyWriteQuota(env.DB, env, true);
  const extraHeaders = quota.warningHeader
    ? { "X-GS-Quota-Warning": quota.warningHeader }
    : undefined;
  if (!quota.allowed) {
    return jsonResponse(
      429,
      {
        error: {
          code: "quota_circuit_breaker",
          message: "Daily sync write quota reached; changes stay safely queued on device.",
        },
      },
      origin,
      extraHeaders
    );
  }

  const acknowledged: string[] = [];
  const conflicts: Array<Record<string, unknown>> = [];
  let writesApplied = 0;

  for (const item of rawMutations) {
    if (!item || typeof item !== "object" || Array.isArray(item)) continue;
    const m = item as Record<string, unknown>;
    const idempotencyKey = cleanString(m["idempotencyKey"], 140);
    const collection = cleanString(m["collection"], 80);
    const recordId = cleanString(m["recordId"], 120);
    const operation = cleanString(m["operation"], 24) || "upsert";
    const baseVersion =
      typeof m["baseVersion"] === "number" && Number.isInteger(m["baseVersion"])
        ? (m["baseVersion"] as number)
        : 0;
    const delta =
      m["delta"] && typeof m["delta"] === "object" && !Array.isArray(m["delta"])
        ? (m["delta"] as Record<string, unknown>)
        : {};

    if (!idempotencyKey || !collection || !recordId) {
      throw new PayloadError(
        400,
        "invalid_mutation_item",
        "Each mutation requires idempotencyKey, collection, and recordId."
      );
    }

    // 1. Check idempotency ledger
    const alreadyApplied = await env.DB.prepare(
      `SELECT result_version FROM sync_idempotency
       WHERE app_id = ?1 AND owner_uid = ?2 AND idempotency_key = ?3`
    )
      .bind(appId, ownerUid, idempotencyKey)
      .first<{ result_version: number }>();

    if (alreadyApplied) {
      acknowledged.push(idempotencyKey);
      continue;
    }

    // 2. Check existing server record strictly scoped to (appId, ownerUid)
    const current = await env.DB.prepare(
      `SELECT version, deleted, payload_json, updated_at
       FROM sync_records
       WHERE app_id = ?1 AND owner_uid = ?2 AND collection = ?3 AND record_id = ?4`
    )
      .bind(appId, ownerUid, collection, recordId)
      .first<{
        version: number;
        deleted: number;
        payload_json: string;
        updated_at: string;
      }>();

    if (current && current.version !== baseVersion) {
      let parsedServerRecord: Record<string, unknown> = {};
      try {
        parsedServerRecord = JSON.parse(current.payload_json) as Record<string, unknown>;
      } catch {
        parsedServerRecord = {};
      }
      conflicts.push({
        idempotencyKey,
        collection,
        recordId,
        clientBaseVersion: baseVersion,
        serverVersion: current.version,
        serverRecord: parsedServerRecord,
      });
      continue;
    }

    const nextVersion = (current?.version ?? 0) + 1;
    const isDelete = operation === "delete" ? 1 : 0;
    const nowIso = new Date().toISOString();
    const payloadJson = JSON.stringify(delta);

    await env.DB.batch([
      env.DB.prepare(
        `INSERT INTO sync_records (
           app_id, owner_uid, collection, record_id, version, deleted, payload_json, updated_at
         ) VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)
         ON CONFLICT (app_id, owner_uid, collection, record_id) DO UPDATE SET
           version = excluded.version,
           deleted = excluded.deleted,
           payload_json = excluded.payload_json,
           updated_at = excluded.updated_at`
      ).bind(
        appId,
        ownerUid,
        collection,
        recordId,
        nextVersion,
        isDelete,
        payloadJson,
        nowIso
      ),
      env.DB.prepare(
        `INSERT INTO sync_idempotency (app_id, owner_uid, idempotency_key, result_version, created_at)
         VALUES (?1, ?2, ?3, ?4, ?5)`
      ).bind(appId, ownerUid, idempotencyKey, nextVersion, nowIso),
    ]);

    acknowledged.push(idempotencyKey);
    writesApplied += 2;
  }

  if (writesApplied > 0) {
    await recordDailyWriteUsage(env.DB, writesApplied, "sync");
  }

  return jsonResponse(
    200,
    {
      ok: true,
      appId,
      acknowledged,
      conflicts,
    },
    origin,
    extraHeaders
  );
}

async function handleSyncPull(
  env: GsApiEnv,
  origin: string | null,
  url: URL,
  appId: string,
  ownerUid: string
): Promise<Response> {
  const sinceRaw = Number.parseInt(url.searchParams.get("sinceVersion") ?? "0", 10);
  const sinceVersion = Number.isFinite(sinceRaw) && sinceRaw >= 0 ? sinceRaw : 0;
  const collectionFilter = cleanString(url.searchParams.get("collection"), 80);

  const query = collectionFilter
    ? env.DB.prepare(
        `SELECT collection, record_id, version, deleted, payload_json, updated_at
         FROM sync_records
         WHERE app_id = ?1 AND owner_uid = ?2 AND version > ?3 AND collection = ?4
         ORDER BY version ASC LIMIT 200`
      ).bind(appId, ownerUid, sinceVersion, collectionFilter)
    : env.DB.prepare(
        `SELECT collection, record_id, version, deleted, payload_json, updated_at
         FROM sync_records
         WHERE app_id = ?1 AND owner_uid = ?2 AND version > ?3
         ORDER BY version ASC LIMIT 200`
      ).bind(appId, ownerUid, sinceVersion);

  const { results } = await query.all<{
    collection: string;
    record_id: string;
    version: number;
    deleted: number;
    payload_json: string;
    updated_at: string;
  }>();

  let maxVersion = sinceVersion;
  const records = results.map((row) => {
    if (row.version > maxVersion) maxVersion = row.version;
    let payload: Record<string, unknown> = {};
    try {
      payload = JSON.parse(row.payload_json) as Record<string, unknown>;
    } catch {
      payload = {};
    }
    return {
      collection: row.collection,
      recordId: row.record_id,
      version: row.version,
      deleted: row.deleted === 1,
      payload,
      updatedAt: row.updated_at,
    };
  });

  return jsonResponse(
    200,
    {
      ok: true,
      appId,
      sinceVersion,
      maxVersion,
      records,
    },
    origin
  );
}

async function handleOwnerRoutes(
  request: Request,
  env: GsApiEnv,
  origin: string | null,
  path: string,
  url: URL,
  verifier: TokenVerifierFn
): Promise<Response> {
  const owner = await requireOwner(request, env, verifier);

  const logAudit = async (action: string, detail: string) => {
    const nowIso = new Date().toISOString();
    await env.DB.prepare(
      `INSERT INTO owner_audit (id, actor_uid, actor_email, action, detail, ip_hash, created_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7)`
    )
      .bind(
        `aud_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
        owner.uid,
        owner.email,
        action,
        detail,
        null,
        nowIso
      )
      .run();
  };

  if (request.method === "GET" && path === "/v1/owner/overview") {
    const leadsCountRow = await env.DB.prepare(
      "SELECT COUNT(*) AS total FROM leads"
    ).first<{ total: number }>();
    const referralsCountRow = await env.DB.prepare(
      "SELECT COUNT(*) AS total FROM wealth_referrals"
    ).first<{ total: number }>();
    const usageRows = await env.DB.prepare(
      "SELECT day_utc, d1_writes, intake_writes, sync_writes, updated_at FROM daily_usage ORDER BY day_utc DESC LIMIT 7"
    ).all();

    await logAudit("owner.overview", "Viewed owner console overview metrics.");

    return jsonResponse(
      200,
      {
        ok: true,
        ownerUid: owner.uid,
        ownerEmail: owner.email,
        totals: {
          leads: leadsCountRow?.total ?? 0,
          wealthReferrals: referralsCountRow?.total ?? 0,
        },
        recentDailyUsage: usageRows.results,
      },
      origin
    );
  }

  if (request.method === "GET" && path === "/v1/owner/leads") {
    const appFilter = normalizeAppId(url.searchParams.get("appId"));
    const stmt = appFilter
      ? env.DB.prepare(
          `SELECT id, app_id, username, country, is_ghana_user, marketing_consent,
                  enrolled_company, created_at
           FROM leads WHERE app_id = ?1 ORDER BY created_at DESC LIMIT 100`
        ).bind(appFilter)
      : env.DB.prepare(
          `SELECT id, app_id, username, country, is_ghana_user, marketing_consent,
                  enrolled_company, created_at
           FROM leads ORDER BY created_at DESC LIMIT 100`
        );
    const { results } = await stmt.all();
    await logAudit("owner.leads", `Listed leads (app=${appFilter ?? "all"}).`);
    return jsonResponse(200, { ok: true, leads: results }, origin);
  }

  if (request.method === "GET" && path === "/v1/owner/referrals") {
    const { results } = await env.DB.prepare(
      `SELECT id, referral_ref, full_name, phone, preferred_trustee, tier_interest,
              notes, is_ghana_resident, status, created_at
       FROM wealth_referrals ORDER BY created_at DESC LIMIT 100`
    ).all();
    await logAudit("owner.referrals", "Listed wealth trustee referrals.");
    return jsonResponse(200, { ok: true, referrals: results }, origin);
  }

  if (request.method === "GET" && path === "/v1/owner/audit") {
    const { results } = await env.DB.prepare(
      `SELECT id, actor_uid, actor_email, action, detail, created_at
       FROM owner_audit ORDER BY created_at DESC LIMIT 100`
    ).all();
    return jsonResponse(200, { ok: true, audit: results }, origin);
  }

  return jsonResponse(
    404,
    { error: { code: "not_found", message: "Unknown owner endpoint." } },
    origin
  );
}


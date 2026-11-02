import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { DatabaseSync } from "node:sqlite";
import test from "node:test";
import { fileURLToPath } from "node:url";
import { SignJWT, generateKeyPair, jwtVerify } from "jose";
import { handleGsApiRequest } from "../dist/index.js";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const migrationSql = fs.readFileSync(
  path.join(__dirname, "../migrations/0001_init.sql"),
  "utf8"
);

function createSqliteD1() {
  const sqlite = new DatabaseSync(":memory:");
  sqlite.exec(migrationSql);

  function makeStmt(sql, boundValues = []) {
    return {
      bind(...vals) {
        return makeStmt(sql, vals);
      },
      async first(colName) {
        const stmt = sqlite.prepare(sql);
        const row = stmt.get(...boundValues) ?? null;
        if (!row) return null;
        if (colName) return row[colName] ?? null;
        return row;
      },
      async all() {
        const stmt = sqlite.prepare(sql);
        const results = stmt.all(...boundValues);
        return { results };
      },
      async run() {
        const stmt = sqlite.prepare(sql);
        const res = stmt.run(...boundValues);
        return { success: true, meta: { changes: Number(res.changes ?? 0) } };
      },
    };
  }

  return {
    sqlite,
    prepare(query) {
      return makeStmt(query);
    },
    async batch(statements) {
      sqlite.exec("BEGIN");
      try {
        const out = [];
        for (const s of statements) {
          out.push(await s.run());
        }
        sqlite.exec("COMMIT");
        return out;
      } catch (err) {
        sqlite.exec("ROLLBACK");
        throw err;
      }
    },
  };
}

test("gs-api end-to-end security, isolation, idempotency, and quota guards", async (t) => {
  const { publicKey, privateKey } = await generateKeyPair("RS256");

  const localRs256Verifier = async (token, expectedProjectId) => {
    const { payload } = await jwtVerify(token, publicKey, {
      algorithms: ["RS256"],
      issuer: `https://securetoken.google.com/${expectedProjectId}`,
      audience: expectedProjectId,
    });
    if (typeof payload.sub !== "string" || !payload.sub) {
      throw new Error("missing sub");
    }
    return {
      uid: payload.sub,
      email: typeof payload.email === "string" ? payload.email : null,
      emailVerified: payload.email_verified === true,
      claims: payload,
    };
  };

  async function mintToken({
    uid,
    email = "user@example.com",
    emailVerified = true,
    aud = "geesackey-2",
    iss = "https://securetoken.google.com/geesackey-2",
    expSecondsFromNow = 3600,
    extraClaims = {},
  }) {
    const nowSec = Math.floor(Date.now() / 1000);
    return new SignJWT({
      email,
      email_verified: emailVerified,
      ...extraClaims,
    })
      .setProtectedHeader({ alg: "RS256" })
      .setSubject(uid)
      .setAudience(aud)
      .setIssuer(iss)
      .setIssuedAt(nowSec - 5)
      .setExpirationTime(nowSec + expSecondsFromNow)
      .sign(privateKey);
  }

  await t.test("health check and strict CORS origin allowlist", async () => {
    const db = createSqliteD1();
    const env = { DB: db, FIREBASE_PROJECT_ID: "geesackey-2" };

    const allowedRes = await handleGsApiRequest(
      new Request("https://gs-api.example/health", {
        headers: { Origin: "https://gs-church.pages.dev" },
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(allowedRes.status, 200);
    assert.equal(
      allowedRes.headers.get("access-control-allow-origin"),
      "https://gs-church.pages.dev"
    );

    const untrustedRes = await handleGsApiRequest(
      new Request("https://gs-api.example/health", {
        headers: { Origin: "https://evil.example.com" },
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(untrustedRes.status, 200);
    assert.equal(untrustedRes.headers.get("access-control-allow-origin"), null);
  });

  await t.test("onboarding intake enforces explicit boolean consent and deduplicates installs", async () => {
    const db = createSqliteD1();
    const env = { DB: db, FIREBASE_PROJECT_ID: "geesackey-2" };

    // Missing marketingConsent must be rejected (never silently defaulted to true)
    const missingConsent = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/intake/onboarding", {
        method: "POST",
        headers: { "Content-Type": "application/json", "CF-Connecting-IP": "10.0.0.1" },
        body: JSON.stringify({
          appId: "gs-church",
          installId: "inst-1",
          username: "Elder Kofi",
          isGhanaUser: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(missingConsent.status, 400);

    // First valid onboarding write -> 201
    const first = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/intake/onboarding", {
        method: "POST",
        headers: { "Content-Type": "application/json", "CF-Connecting-IP": "10.0.0.1" },
        body: JSON.stringify({
          appId: "gs-church",
          installId: "inst-1",
          username: "Elder Kofi",
          isGhanaUser: true,
          marketingConsent: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(first.status, 201);

    // Duplicate retry -> 200 deduplicated
    const dup = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/intake/onboarding", {
        method: "POST",
        headers: { "Content-Type": "application/json", "CF-Connecting-IP": "10.0.0.1" },
        body: JSON.stringify({
          appId: "gs-church",
          installId: "inst-1",
          username: "Elder Kofi",
          isGhanaUser: true,
          marketingConsent: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(dup.status, 200);
    const dupBody = await dup.json();
    assert.equal(dupBody.deduplicated, true);

    // Non-Ghana user never stores marketing_consent = 1 even if true sent
    const intl = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/intake/onboarding", {
        method: "POST",
        headers: { "Content-Type": "application/json", "CF-Connecting-IP": "10.0.0.1" },
        body: JSON.stringify({
          appId: "gs-store",
          installId: "inst-intl",
          username: "Test Shop",
          isGhanaUser: false,
          marketingConsent: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(intl.status, 201);
    const row = db.sqlite
      .prepare("SELECT marketing_consent FROM leads WHERE install_id = 'inst-intl'")
      .get();
    assert.equal(row.marketing_consent, 0);
  });

  await t.test("wealth trustee referrals validate consent and deduplicate by Idempotency-Key", async () => {
    const db = createSqliteD1();
    const env = { DB: db, FIREBASE_PROJECT_ID: "geesackey-2" };

    const noConsent = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/wealth/referrals", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Idempotency-Key": "wlt-ref-1",
          "CF-Connecting-IP": "10.0.0.2",
        },
        body: JSON.stringify({
          fullName: "Ama Mensah",
          phone: "024 478 9900",
          preferredTrustee: "Petra Trust",
          consentGiven: false,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(noConsent.status, 400);

    const created = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/wealth/referrals", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Idempotency-Key": "wlt-ref-1",
          "CF-Connecting-IP": "10.0.0.2",
        },
        body: JSON.stringify({
          fullName: "Ama Mensah",
          phone: "024 478 9900",
          preferredTrustee: "Petra Trust",
          tierInterest: "Tier 3 Personal Pension",
          consentGiven: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(created.status, 201);
    const createdJson = await created.json();
    assert.match(createdJson.referralRef, /^GS-WLT-/);

    const retry = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/wealth/referrals", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Idempotency-Key": "wlt-ref-1",
          "CF-Connecting-IP": "10.0.0.2",
        },
        body: JSON.stringify({
          fullName: "Ama Mensah",
          phone: "024 478 9900",
          preferredTrustee: "Petra Trust",
          consentGiven: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(retry.status, 200);
    const retryJson = await retry.json();
    assert.equal(retryJson.referralRef, createdJson.referralRef);
    assert.equal(retryJson.deduplicated, true);

    // Support endpoint without preferredTrustee
    const supportRes = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/wealth/support", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Idempotency-Key": "wlt-supp-1",
          "CF-Connecting-IP": "10.0.0.3",
        },
        body: JSON.stringify({
          fullName: "Kofi Boateng",
          phone: "020 111 2233",
          consentGiven: true,
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(supportRes.status, 201);
    const supportJson = await supportRes.json();
    assert.match(supportJson.referralRef, /^GS-WLT-/);
  });

  await t.test("Firebase JWT validation, per-app/per-UID sync isolation, and conflict detection", async () => {
    const db = createSqliteD1();
    const env = { DB: db, FIREBASE_PROJECT_ID: "geesackey-2" };

    const expiredToken = await mintToken({ uid: "uid-a", expSecondsFromNow: -120 });
    const wrongAudToken = await mintToken({ uid: "uid-a", aud: "other-project" });
    const userAToken = await mintToken({ uid: "uid-a", email: "a@example.com" });
    const userBToken = await mintToken({ uid: "uid-b", email: "b@example.com" });

    for (const bad of [expiredToken, wrongAudToken]) {
      const res = await handleGsApiRequest(
        new Request("https://gs-api.example/v1/gs-church/me", {
          headers: { Authorization: `Bearer ${bad}` },
        }),
        env,
        { verifier: localRs256Verifier }
      );
      assert.equal(res.status, 401);
    }

    // User A pushes encrypted workspace snapshot to gs-church
    const pushA = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/gs-church/sync/push", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${userAToken}`,
        },
        body: JSON.stringify({
          mutations: [
            {
              idempotencyKey: "mut-a-1",
              collection: "encrypted_snapshots",
              recordId: "workspace",
              baseVersion: 0,
              operation: "upsert",
              delta: { cipher: "AES-256-GCM", ciphertext: "abc123" },
            },
          ],
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(pushA.status, 200);
    const pushAJson = await pushA.json();
    assert.deepEqual(pushAJson.acknowledged, ["mut-a-1"]);
    assert.deepEqual(pushAJson.conflicts, []);

    // User B pulling gs-church sees ZERO records of User A
    const pullB = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/gs-church/sync/pull?sinceVersion=0", {
        headers: { Authorization: `Bearer ${userBToken}` },
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(pullB.status, 200);
    assert.deepEqual((await pullB.json()).records, []);

    // User A pulling gs-store sees ZERO records from gs-church (strict cross-app boundary)
    const pullAStore = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/gs-store/sync/pull?sinceVersion=0", {
        headers: { Authorization: `Bearer ${userAToken}` },
      }),
      env,
      { verifier: localRs256Verifier }
    );
    assert.equal(pullAStore.status, 200);
    assert.deepEqual((await pullAStore.json()).records, []);

    // User A pulling gs-church sees their record at version 1
    const pullAChurch = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/gs-church/sync/pull?sinceVersion=0", {
        headers: { Authorization: `Bearer ${userAToken}` },
      }),
      env,
      { verifier: localRs256Verifier }
    );
    const pullAChurchJson = await pullAChurch.json();
    assert.equal(pullAChurchJson.records.length, 1);
    assert.equal(pullAChurchJson.records[0].version, 1);

    // Stale baseVersion=0 mutation with new idempotencyKey triggers explicit conflict (no silent overwrite)
    const conflictPush = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/gs-church/sync/push", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${userAToken}`,
        },
        body: JSON.stringify({
          mutations: [
            {
              idempotencyKey: "mut-a-stale",
              collection: "encrypted_snapshots",
              recordId: "workspace",
              baseVersion: 0,
              operation: "upsert",
              delta: { cipher: "AES-256-GCM", ciphertext: "stale" },
            },
          ],
        }),
      }),
      env,
      { verifier: localRs256Verifier }
    );
    const conflictJson = await conflictPush.json();
    assert.equal(conflictJson.acknowledged.length, 0);
    assert.equal(conflictJson.conflicts.length, 1);
    assert.equal(conflictJson.conflicts[0].serverVersion, 1);
  });

  await t.test("owner routes fail closed when OWNER_UID unset or gs_owner claim missing", async () => {
    const db = createSqliteD1();
    const normalToken = await mintToken({ uid: "owner-123", email: "info@godsway-sackey.org" });
    const ownerToken = await mintToken({
      uid: "owner-123",
      email: "info@godsway-sackey.org",
      extraClaims: { gs_owner: true },
    });

    // 1. OWNER_UID not configured -> 403 fail-closed even with gs_owner claim
    const unconfiguredRes = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/owner/overview", {
        headers: { Authorization: `Bearer ${ownerToken}` },
      }),
      { DB: db, FIREBASE_PROJECT_ID: "geesackey-2" },
      { verifier: localRs256Verifier }
    );
    assert.equal(unconfiguredRes.status, 403);

    // 2. OWNER_UID configured, but token lacks gs_owner custom claim -> 403
    const noClaimRes = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/owner/overview", {
        headers: { Authorization: `Bearer ${normalToken}` },
      }),
      { DB: db, FIREBASE_PROJECT_ID: "geesackey-2", OWNER_UID: "owner-123" },
      { verifier: localRs256Verifier }
    );
    assert.equal(noClaimRes.status, 403);

    // 3. OWNER_UID + gs_owner: true + verified email -> 200 and audited
    const okRes = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/owner/overview", {
        headers: { Authorization: `Bearer ${ownerToken}` },
      }),
      { DB: db, FIREBASE_PROJECT_ID: "geesackey-2", OWNER_UID: "owner-123" },
      { verifier: localRs256Verifier }
    );
    assert.equal(okRes.status, 200);
    const auditCount = db.sqlite
      .prepare("SELECT COUNT(*) AS c FROM owner_audit")
      .get();
    assert.equal(auditCount.c, 1);
  });

  await t.test("daily free-tier write circuit breaker protects D1 budget at 90%", async () => {
    const db = createSqliteD1();
    const today = new Date().toISOString().slice(0, 10);
    db.sqlite
      .prepare(
        "INSERT INTO daily_usage (day_utc, d1_writes, intake_writes, sync_writes, updated_at) VALUES (?, 91, 91, 0, ?)"
      )
      .run(today, new Date().toISOString());

    const res = await handleGsApiRequest(
      new Request("https://gs-api.example/v1/intake/onboarding", {
        method: "POST",
        headers: { "Content-Type": "application/json", "CF-Connecting-IP": "10.0.0.9" },
        body: JSON.stringify({
          appId: "gs-church",
          installId: "inst-over-quota",
          username: "Admin",
          isGhanaUser: true,
          marketingConsent: false,
        }),
      }),
      {
        DB: db,
        FIREBASE_PROJECT_ID: "geesackey-2",
        DAILY_D1_WRITE_LIMIT: "100",
      },
      { verifier: localRs256Verifier }
    );
    assert.equal(res.status, 429);
    assert.match(res.headers.get("x-gs-quota-warning") ?? "", /approaching-free-tier/);
  });
});


# Backend Plan — `gs-api`

**Status:** Plan (nothing in this document is deployed yet) · **Updated:** November 2026

## 1. Audit of the current backend

| # | Finding | Location | Severity |
|---|---|---|---|
| 1 | **Onboarding leads are being lost.** Apps post to `https://identity.godsway-sackey.org/v1/intake/onboarding`, but that host does not exist. Nothing deploys `identity-api` (it is local-only by design), so every lead stays in an in-memory list and disappears when the app closes. | `gs_admin/telemetry_service.dart`, `services/identity-api` | High (business) |
| 2 | **Consent defaults to "yes".** The intake records `marketing_consent = 1` when the field is missing, and the DB column defaults to 1. Consent must be explicit, never assumed. | `identity-api/src/index.ts` L112-139, migration 0006 | High (privacy/legal) |
| 3 | **Intake can be forged.** It is unauthenticated, has no rate limit and no `appId` allowlist, and the client supplies the row `id` that `INSERT OR REPLACE` uses. Anyone can overwrite or flood records. | same | High |
| 4 | **Firebase tokens would always be rejected.** `verifyAccessToken` requires the `soos.api` scope and a 15-minute token age. Firebase ID tokens have no scope claim and last 60 minutes. | `identity-api/src/auth.ts` | High (blocks auth) |
| 5 | **Only one browser origin is allowed.** `ALLOWED_ORIGIN` is a single value, so six app origins plus the console cannot all call one API. | `index.ts` `reply()` | Medium |
| 6 | **The console has no backend.** `gs-console` calls `/v1/owner/*` (licences, renewals, activation codes, facilities). None of those routes exist. | `gs-console/lib/data/console_store.dart` | Blocks console |
| 7 | **Website submissions use KV.** The KV free plan allows only **1,000 writes/day**; D1 allows 100,000. | `functions/api/submissions.js` | Medium (cost ceiling) |
| 8 | Weak telemetry ids (`<millis>_<appId>`) can collide, and the debug logs still use the `Soos` prefix. | `telemetry_service.dart` | Low |
| 9 | Leftover SoOS scope: the wallet, openCoins, barter and community-tasks modules conflict with "no central wallet" in AGENTS.md. | `services/README.md`, migrations 0004-0005 | Cleanup |

What is worth keeping from `identity-api`: strict JSON/size checks, security headers, the
`jose` JWT verification and the audit-event table pattern.

## 2. Target architecture

```mermaid
flowchart LR
  subgraph Browser["User devices (data stays local)"]
    A1["gs-church PWA"]
    A2["gs-store PWA"]
    A3["other gs-* PWAs"]
    C["gs-console (owner)"]
  end
  FB["Firebase Auth (geesackey-2)"]
  ACC["Cloudflare Access (owner email only)"]
  API["Worker gs-api (api.godsway-sackey.org)"]
  D1[("D1 gs-core")]
  R2[("R2 gs-backups: encrypted blobs, paid tier")]
  A1 -- "setup lead (1 write)" --> API
  A2 --> API
  A3 --> API
  C --> ACC --> API
  A1 -. "sign in (paid cloud)" .-> FB
  C -- "sign in" --> FB
  API -- "verify ID token (cached JWKS)" --> FB
  API --> D1
  API --> R2
```

**One Worker, modular routes:**

| Module | Routes | Auth |
|---|---|---|
| `intake` | `POST /v1/intake/onboarding`, `POST /v1/intake/app-request` | public, app-origin allowlist, rate-limited, Turnstile on website form |
| `owner` | `/v1/owner/leads`, `/v1/owner/licences`, `/v1/owner/renewals`, `/v1/owner/activation-codes`, `/v1/owner/apps` | Access JWT **and** Firebase ID token with `sub == OWNER_UID` and the `gs_owner` claim |
| `licence` | `POST /v1/licence/activate`, `GET /v1/licence/status` | activation code + device id; signed licence the app verifies offline |
| `backup` (paid) | `PUT/GET /v1/backup/{app}` | Firebase user + active entitlement; client-side encrypted blob in R2 |
| `health` | `GET /health` | public |

**Firebase verification:** issuer `https://securetoken.google.com/geesackey-2`, audience
`geesackey-2`, Google securetoken JWKS. Keys are cached in module memory using the
`Cache-Control` max-age, so there are no KV reads per request.

## 3. Staying inside the free allowance

Reference free-plan limits (re-check the Cloudflare pricing pages before launch):
Workers 100k requests/day · D1 5M rows read and 100k rows written per day, 5 GB ·
KV 100k reads and 1k writes per day · R2 10 GB, 1M Class A and 10M Class B per month ·
Pages static requests unlimited · Access free up to 50 users.

| Rule | Effect |
|---|---|
| PWAs are static on Pages, and app data lives on the device | Zero backend calls during normal use |
| One onboarding write per install: the client sets a local `lead_sent` flag and retries with backoff only until it succeeds | ~1 D1 write per new user |
| Server-generated UUID plus a unique `(app_id, install_id)` constraint with `INSERT … ON CONFLICT DO NOTHING` | Retries never create duplicate rows |
| No KV anywhere on the hot path; rate limiting via the Workers Rate Limiting binding | No 1k/day KV write ceiling |
| Console reads paginate (`LIMIT 50`), are indexed by `(app_id, created_at)`, and dashboard counts come from a nightly Cron-built `daily_stats` table | A full console session reads hundreds of rows, not millions |
| Cloud backup is opt-in and paid: one R2 PUT per manual or daily backup, debounced client side | Storage cost tracks paying users only |

At 1,000 new installs/day the API uses ~1,000 requests and ~1,000 D1 writes, about 1%
of the free allowance.

## 4. Data model (`gs-core` D1, new migrations)

```sql
CREATE TABLE leads (
  id TEXT PRIMARY KEY,                -- server UUID
  app_id TEXT NOT NULL,               -- allowlisted: church, store, qualicode, extract, emr, wealth
  install_id TEXT NOT NULL,           -- random per install, generated on device
  display_name TEXT NOT NULL,
  country TEXT NOT NULL,              -- 'GH' or ISO code; Ghana-only programme flag below
  ghana_programme INTEGER NOT NULL,   -- 1 only if the user chose Ghana
  terms_version TEXT NOT NULL,        -- which Terms/Privacy text was accepted
  marketing_consent INTEGER NOT NULL CHECK (marketing_consent IN (0,1)),  -- no default
  enrolled_company TEXT,
  created_at INTEGER NOT NULL DEFAULT (unixepoch()),
  UNIQUE (app_id, install_id)
);
CREATE INDEX leads_by_app_time ON leads(app_id, created_at);
CREATE TABLE owner_audit (id TEXT PRIMARY KEY, actor_uid TEXT NOT NULL, action TEXT NOT NULL,
  target TEXT, created_at INTEGER NOT NULL DEFAULT (unixepoch()));
CREATE TABLE daily_stats (day TEXT, app_id TEXT, installs INTEGER, consents INTEGER,
  PRIMARY KEY (day, app_id));
-- licences, activation_codes, renewals, entitlements: added with the licence module.
```

## 5. Delivery phases

| Phase | Scope | Exit criteria |
|---|---|---|
| **B1: Intake that works** | New `services/gs-api` (TypeScript Worker, `jose`), D1 `gs-core`, `leads` table, origin allowlist from `cloudflare/apps.json`, rate limit, explicit consent, server ids; point `GsTelemetryService` at `api.godsway-sackey.org` with send-once and retry | Leads from a deployed PWA land in D1; forged ids or a missing consent are rejected; tests pass |
| **B2: Owner console** | Firebase verification, `OWNER_UID` secret, `gs_owner` claim script, Cloudflare Access app, `/v1/owner/leads` with paging and CSV export, audit log; console renamed and deployed to `gs-console` | Only the owner reaches data; tests cover token, claim, UID and Access failures |
| **B3: Licences** | Activation codes, renewals and entitlements the console already models; offline-verifiable signed licence | Console licence screens work end to end |
| **B4: Paid cloud backup** | R2 bucket, client-side AES-GCM encryption (key never leaves the device), entitlement check, restore preflight | Opt-in only; the server never sees plaintext |
| **B5: Automation** | GitHub Actions: test → build → `deploy_apps.py deploy` and `wrangler deploy` on tagged releases (repo secrets, read-only by default); D1 migrations in CI; Cron for `daily_stats` | One tag deploys everything reproducibly |

Retire `services/identity-api` (SoOS identity broker, wallet, community tasks) once
B1-B2 replace the parts still needed. Keep its tests as reference until then.


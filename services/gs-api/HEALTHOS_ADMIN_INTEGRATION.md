# HealthOS control plane — real gs-api D1 implementation

**Implementation branch:** `feat/healthos-admin-control-plane-contract` (draft PR #2).
**Live state:** NOT MIGRATED / NOT DEPLOYED. Existing Flutter localStorage administration fallback must be removed separately.

This service deliberately reuses the **existing Cloudflare Worker `gs-api` and its existing D1 binding `gs-core`** to avoid a second incompatible identity/database. New HealthOS-only tables use prefix `ho_`. Clinical patient records, lab data, local PINs, credentials, backup archives and staff clinical files MUST NOT be stored in `gs-core`.

The existing `geesackey-2` Firebase bearer-token verifier is reused; only verified accounts can call these routes. Every facility request additionally verifies server-side membership and role.

## Migration and safety

New migration: `services/gs-api/migrations/0002_healthos_admin.sql`.

Run the existing project's test suite **before** touching remote D1:

```sh
cd /Users/gee/Projects/godsway-sackey/services/gs-api
npm install
npm run check
npm test
npx wrangler d1 migrations apply gs-core --local
```

When the owner has reviewed the existing remote D1 schema, backups, Cloudflare account/project binding, permissions and all integration tests, the migration can be staged for remote deployment using the existing Wrangler configuration. **Do not apply remote migrations or deploy while Gemini is independently editing the Flutter screens or until the deployment has an approved rollback and actual test users.**

Only use real origin returned by the existing deployed `gs-api` Worker. Flutter must set `HEALTHOS_API_ORIGIN` to that verified HTTPS origin during the consolidated build. Do not guess the Worker address or use the unrelated main website Pages domain. The API has added CORS support for `https://apps.godsway-sackey.org` and `https://apps-godsway-sackey.pages.dev`.

## API contract for Gemini

All administrative requests need `Authorization: Bearer <verified Firebase ID token>`; never share raw user passwords with Worker.

| Route (under /v1) | Method | Scope / behavior |
| --- | --- | --- |
| `/organisations` | GET | Existing admin-visible organisations |
| `/onboarding/status` | GET | Registered facilities accessible to current verified user |
| `/facilities/self-onboarding` | POST | Creates a **provisional**, not approved, facility. Requires a stable `Idempotency-Key` header; official `facility_identifier` optional |
| `/healthos/owner/facilities/{id}/approve` | POST | Explicit `gs_owner` + `OWNER_UID` verification required; approves provisional facility |
| `/healthos/admin/overview` | GET | Real admin-scope counts, no placeholder device |
| `/facilities/{id}` | GET, PATCH | Facility details/profile, server-authorised |
| `/facilities/{id}/staff` | GET | Actual verified memberships |
| `/facilities/{id}/staff/{uid}/role` | POST | Delegated role management; cannot self-elevate |
| `/facilities/{id}/staff/{uid}/revoke` | POST | Revoke membership and pending/approved device credentials |
| `/facilities/{id}/invitations` | POST, GET | Single-use email-bound 48-hour invitations; plaintext token returned only at issue time |
| `/facility-invitations/redeem` | POST | Verified email must match invitation recipient; replay denied |
| `/facilities/{id}/devices` | GET | Real devices only; empty array before enrollment |
| `/facilities/{id}/devices/challenge` | POST | 5-minute cryptographic challenge scoped to verified member and facility |
| `/facilities/{id}/devices` | POST | Submit P-256 public key/signature; returns pending device; **not automatically approved** |
| `/facilities/{id}/devices/{deviceId}/approve` | POST | Admin approval |
| `/facilities/{id}/devices/{deviceId}/revoke` | POST | Admin revocation |
| `/facilities/{id}/modules` | GET | Admin catalogue + real facility/role/capability/grant status |
| `/facilities/{id}/modules/{code}` | PUT | Enable/disable already entitled Community or owner-granted Premium module |
| `/facilities/{id}/staff/{uid}/modules/{code}` | PUT | Assign staff to granted module |
| `/facilities/{id}/capabilities/{code}/request` | POST | Facility admin requests clinical operational approval |
| `/healthos/owner/facilities/{id}/capabilities/{code}/approve` | POST | Owner approves pending clinical capability after external checks |
| `/healthos/owner/facilities/{id}/modules/{code}/grant` | POST | Owner-issued optional premium grant |
| `/healthos/owner/facilities/{id}/modules/{code}/revoke` | POST | Owner revokes optional premium grant |
| `/facilities/{id}/effective-modules` | GET | Enabled AND staff-assigned AND capable/approved AND entitled modules only; **not** a clinical patient-data authorisation token |
| `/facilities/{id}/backup-settings` | GET, PUT | Backup **policy metadata only**, never claims an actual backup ran |
| `/facilities/{id}/local-access` | GET | Explicitly unavailable until real authenticated native hub discovery is implemented |
| `/activities` | GET | Real admin-accessible activity records |

`/facilities/self-onboarding` example request body: `{"display_name":"Training CHPS","facility_type":"CHPS_COMPOUND","region":"Eastern","district":"Achiase","location":{"country":"Ghana","community":"Training Community"}}`. A staff-member's facility invitation must not be passed around as a default PIN or proof of device enrollment.

The device client must create and securely store its **own** P-256 signing key pair. For the server-issued `challenge_id` and `nonce`, sign the UTF-8 string:

`healthos-device-enrollment:v1:{challenge_id}:{nonce}:{facility_id}:{Firebase UID}`

Send unpadded base64url-encoded SPKI public key and ECDSA/SHA-256 signature with `challenge_id`, `display_name` and `platform`. Never claim browser hardware fingerprinting: this is a locally generated cryptographic installation credential. Device credentials are recorded **pending** and need facility admin approval. Test stolen/malformed/challenge-replayed requests.

## Important limitations

- The current Flutter portal still implements localStorage facilities, fallback administrator/device entries and timestamp-generated invitations; **these are NOT replaced by the backend alone**. Gemini must remove the fallback and connect all actual management queries to the verified Worker origin.
- Clinical service backend/device proof on each clinical request, verified LAN hub discovery, signed provisioning files, professional credential validation, actual encrypted backup execution and first-time PIN setup are separate integration tasks. They are **not implemented by this control plane** and must not be advertised as complete.
- An approved facility capability is a server-side operating grant. It does not prove HEFRA/GHS/NHIA certification or replace professional safety review. CHPS delivery and TB registration/treatment continue to require external authorisation.
- An unapproved facility is `provisional` and cannot invite staff, enroll devices or yield clinical effective modules.
- Error codes are deliberate: 401 unauthenticated, 403 forbidden, 404 inaccessible facility, 409 conflict/unapproved facility. Client must surface errors instead of silently succeeding with cached fake records.
- No licence payment or time-based lockout applies to the Community baseline. Optional premium grants require explicit owner action.
- Records in the user's local clinical vault must remain untouched. Clearing browser storage cannot delete the server-authoritative facility registry, but clearing local clinical data is still a separate data-loss risk requiring backup/recovery testing.

## Verification

GitHub Actions workflow `.github/workflows/healthos-admin-api.yml` runs TypeScript typecheck and Node/SQLite integration tests against `0001_init.sql` plus `0002_healthos_admin.sql`. Tests cover tenant separation, optional identifier, idempotent creation, provisional/approved states, invitation expiry/one-time use, signed P-256 device proof, staff module assignment, clinical-capability gating, premium grant boundaries and revocation.

**Approval gate:** Do not merge PR #2, run remote D1 migrations or deploy the admin UI until Gemini's current source has been reconciled with this exact API contract and the full security/restore acceptance sequence has passed.

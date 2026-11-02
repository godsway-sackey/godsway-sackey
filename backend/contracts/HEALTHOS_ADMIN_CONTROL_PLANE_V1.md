# HealthOS Administration / Clinical Workspace Contract — v1

**Purpose:** Correct the split between system administration and care delivery without inventing cloud facilities, memberships, entitlements, invitations, devices, PINs or clinical permissions.

**Status:** Integration and security contract for implementation. This document and its accompanying audit script are NOT a deployed Cloudflare Worker or proof of successful D1 persistence.

## Two workspaces; one authenticated account

- **HealthOS Administration (management home):** An authorised HealthOS administrator manages their own one or many facilities. Four primary navigation destinations: **Overview, Facilities, Analytics, Settings**. Facility detail pages provide **Staff & Roles, Modules, Devices, Backup, Training Data, Invitations, and Audit** as routed pages or sections, not a second crowded global sidebar.
- **Clinical Workspace:** A facility-scoped, staff-only application with patient care, registers, reports, and clinical workflow. Only facility-enabled AND user-authorised AND professionally permitted AND operationally ready modules are displayed. Never display paid/locked catalogue entries, subscription purchase/activation buttons or owner administration panels to staff.
- **Secure navigation:** An authorised administrator may switch from Clinical Workspace back to HealthOS Administration without a logout, broken redirect or loss of the *online* identity session. Switching into clinical care does not waive device enrollment and staff PIN requirements. Unauthorised staff cannot open Administration by guessing a URL or calling its API.
- Replace portal sidebar **Account** with **Settings**, but retain account/profile editing, owner-side PIN setup/change and sign-out in Settings. No modal data-entry forms.

## Role model — enforced server-side

| Role | Manage facilities | Invite/administer staff | Configure modules & capabilities | Clinical records |
| --- | --- | --- | --- | --- |
| GS platform owner | Cross-tenant support only with explicit audited authorization | Managed support with audited scope | Catalogue publication and approved grants | **No routine access** |
| HealthOS organisation admin | Own organisation's registered facilities | Can delegate facility administrators | Configure facilities; cannot self-grant paid modules | Only with separate clinical role |
| HealthOS facility admin | Assigned facilities only | Invite / revoke own staff; can delegate within permitted scope | Select available and granted modules | Only with separate clinical role |
| Facility clinical staff | None | None | None | Only assigned tasks at enrolled site |
| myHealth account | None | None | None | Own permitted local vault only |

Firebase verified email proves identity only. Never derive organisation/facility administration authority from an arbitrary display name, facility identifier, locally cached list, or Firebase UID alone. Require explicit server-side membership and grants. Role assignment and delegation must be audited; an existing organisation admin must not gain access to an unrelated organisation.

## Authoritative data boundaries

- **Cloudflare D1 control-plane database:** registered organisations, facilities, verified user-to-facility memberships, role grants, module catalogue and entitlements, staff assignment, approved facilities' capabilities, invitations, enrolled devices, revocations, audit events and backup policy metadata. Creation is transactional and idempotent. Read after registration must reproduce facilities on another browser after authenticating; clearing browser storage cannot remove the authoritative facility.
- **Clinical records:** stay in the appropriately protected and encrypted **facility-scoped offline clinical database**; do not upload patient data into the management/control-plane tables.
- **Browser cache:** last-selected facility, draft forms and short-lived non-authoritative UI preferences only. All management reads must distinguish online authoritative state from offline cached/stale state.
- If the configured backend is missing or unavailable, show an honest **Administration unavailable / Retry** state. Do **not** synthesize success responses, active devices, invitations, modules or facility membership.

## Proposed D1 records (migration required in the actual HealthOS service)

- `organisations(id, name, created_at, state)`
- `facilities(id, organisation_id, display_name, facility_type, region, district, subdistrict, community, country, official_identifier NULLABLE, state, created_by_uid, created_at, updated_at)`. Generated internal facility ID must be server-owned and opaque, independent of the optional official identifier. **Official identifier is optional** for creating a facility, but can be required later for a particular statutory export when the regulator requires it.
- `facility_memberships(id, facility_id, firebase_uid, role, state, created_at, revoked_at)` with explicit privileges and unique active membership constraints. An authorised administrator may manage multiple facilities.
- `facility_capabilities(facility_id, capability_code, approved, approved_by, approved_at)`, `facility_module_grants(facility_id, module_code, entitlement_type, state, granted_by, expires_at NULLABLE)`, `staff_module_assignments(facility_id, firebase_uid, module_code, allowed)`.
- `facility_invitations(id, facility_id, invited_email, role, allowed_modules, token_hash, expires_at, redeemed_by_uid NULLABLE, redeemed_at NULLABLE, revoked_at NULLABLE)`. Store only a token **hash**, never the plaintext secret; issue cryptographically random single-use tokens with a short expiry, bind redemption to the verified invited email, and rate limit.
- `facility_devices(id, facility_id, principal_uid, display_name, platform, public_key_fingerprint, public_key, status, enrolled_at, last_seen_at, revoked_at)`. Insert only after a verified challenge/response and facility admin approval. Do not assert a browser has a real hardware fingerprint. Native client may use secure key storage; web may use a locally generated non-hardware-bound key pair if clearly disclosed. No default `dev_primary`, `fp-fac_*`, timestamp-based fingerprint, or invented enrolled device.
- `facility_backup_policies(facility_id, policy_json, updated_by, updated_at)` for configuration only; never claim backup completion just because a policy exists.
- `facility_audit_events(id, organisation_id, facility_id, actor_uid, action, object_id, timestamp, metadata_json)` with no patient details or secrets.

All joins, reads, writes, device enrollments and invitations MUST verify the Firebase token issuer/audience `geesackey-2` and enforce exact tenant/facility permissions on the server. Prefer signed scoped events and optimistic concurrency for admin changes. D1 migration must be backup-aware and versioned.

## API integration expectations

Retain existing public route family so the Flutter client can migrate incrementally:
- `GET /v1/organisations`: only organisations actually accessible to current user.
- `GET /v1/onboarding/status`: server records of facilities and membership, **never** localStorage fixtures.
- `POST /v1/facilities/self-onboarding`: create a new facility by a verified user under approved onboarding rules; return server ID and explicit admin grant; optional `facility_identifier`. Replay-safe with idempotency key.
- `GET/PATCH /v1/facilities/{id}`: facility-scoped profile, no unapproved self-escalation.
- `GET/POST /v1/facilities/{id}/staff` and `/invitations`: real scoped memberships and invitation issuance, expiry, single redemption, revocation and audit.
- `GET/POST /v1/facilities/{id}/devices`: real verified enrollments and device revocation; new registrations must be pending until approved, not automatically enrolled by posting a label.
- `GET /v1/facilities/{id}/modules`: catalogue plus facility grant and effective activation state; only admins see unavailable catalogue. Staff receive an independent *effective permitted modules* view.
- `PUT /v1/facilities/{id}/module-assignments/{uid}`: administrator assigns staff access within existing facility grants.
- `GET/PUT /v1/facilities/{id}/backup-settings`: real policy state, not claim that cloud backups are running.
- `GET /v1/healthos/admin/overview`: tenant-scoped facility, verified staff/device, active/inactive/granted/unavailable module and recent activity counts. Do not count fabricated fixtures.
- `POST /v1/facility-invitations/redeem`: verified new user redeems signed one-time invitation; never self-asserts facility admin rights.
- `GET /v1/facilities/{id}/local-access`: display LAN server address *only if* an authenticated native workstation hub is running, advertising and reachable. No hardcoded IP/host or claim of remote accessibility.

Return 401 for unauthenticated, 403 for permission denied, 404 for inaccessible facility, 409 for conflicts and 503 for genuine backend unavailability; never silently replace these with fake local success.

## Module policy

- **Community baseline is permanent and free:** patient registry, core OPD/standard register and required source-derived reporting, routine recovery/backup and approved CHPS care workflows. No payment expiry lockout. Do not charge separately merely to access essential statutory reports generated by a core service.
- **Optional commercial extensions** may include advanced analytics, custom integrations, onsite services, enhanced integrations, specialised licensed functionality or customisations. Catalogue and pricing must be versioned and owner-approved, NOT inferred from an outdated GS Console mock price table.
- Effective clinical module access = approved facility capability **AND** community inclusion/valid grant **AND** staff assignment/permission **AND** clinical operational requirements. CHPS delivery and TB case-registration/treatment reports require appropriate facility responsibilities. Administrators see all catalogue statuses; staff see only effective allowed tools.
- Clearly distinguish **disabled by facility** vs **ungranted premium** vs **not operationally ready** to admins. Only the owner/control plane may issue premium grants; a facility administrator cannot create a paid entitlement locally.
- Remove 16-digit activation code entry from clinical staff views. If legacy activation remains, it is owner/admin-only and never blocks free Community core services.

## Staff onboarding and LAN

1. HealthOS facility admin registers/chooses facility from Cloudflare-backed list, configures capabilities and modules, invites a staff email and assigns roles.
2. Staff receives an expiring link, verifies Firebase email on `geesackey-2`, redeems invitation, and sees only assigned facilities.
3. Admin can additionally export a **signed, expiring, individually addressed provisioning bundle** containing facility ID, role/allowed modules and trusted endpoint metadata. The bundle contains NO passwords, PINs, refresh tokens, patient data or uncontrolled admin credential.
4. On first enrolled device, user chooses their own 6-digit local PIN, which is salted and robustly hashed or encrypted under OS-protected keys. Existing users can update PIN through profile after the normal existing-PIN or authorised recovery check. Admins can revoke/reinvite but **cannot see or set another user's PIN**.
5. Local peer connection works only when a genuine enrolled hub is running, device proof and staff permissions are verified, and LAN discovery reports an actual reachable IP. No guessed IP, synthetic identity or bypass of consent/clinical permissions.

## P0 acceptance tests (must pass in real browser and backend)

- Create one facility without official identifier, receive server-owned ID, see it after sign-out, a fresh browser and cleared browser cache; changing profile persists across browsers.
- Create two facilities under one authorised admin; cannot edit a third unrelated organisation's facility even with guessed ID.
- Invited staff verifies email and claims only assigned role and facility. Replay/expired/invited-to-other-email attempts denied.
- No devices listed before physical enrollment. Browser-local clear does not invent a primary tablet. Pending/challenged/approved/revoked device states are backed by D1.
- Admin can delegate another admin within permitted facility scope; staff cannot grant themselves admin, modules, services or devices.
- Core Community clinical services and required reporting remain usable without payment. Staff see no locked modules, activation code, admin-only shortcuts or unrelated facility data.
- Clinical staff cannot access admin endpoints via back navigation, direct URL or guessed facility ID. An authorised admin can return from care to management without losing valid cloud session; clinical PIN protection remains.
- First successful authorized station setup requires a new PIN; the PIN can be changed securely from Profile. Closing/reopening app requires unlock, not automatic refresh/reinitialization.
- Browser refresh, focus/blur and PWA service worker updates do not reset to an unrelated screen or clear local clinical data.
- No data-entry `AlertDialog` or modal bottom sheet remains in patient registration, maternal or administration forms.
- With Cloudflare backend unavailable, management displays an accurate error (no invented success or silently empty modules). Real clinical offline data remains recoverable.

## Ownership / integration boundary

**ChatGPT / GitHub backend workstream:** audit, versioned authority contract, safety checks, identity and D1 schema/endpoint review. Do not edit Flutter layouts being changed concurrently.

**Gemini / local Flutter workstream:** management vs clinical routing, sidebar/cards, facility detail/settings/analytics, staff PIN first use, navigation, non-modal forms, module visibility, real-state messaging and tests. Do not change Cloudflare D1 schema/roles independently; surface mismatches.

**Integration gate:** do not deploy front-end authority changes as production until the real HealthOS backend source has been located, secured, tested and linked. The repository snapshot currently lacks the actual HealthOS facility-control-plane Worker that would implement these endpoints; `services/gs-api` is a separate portfolio service, not proof of HealthOS D1 administration.

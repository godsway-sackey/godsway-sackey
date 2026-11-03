# GS universal offline-first, LAN-node and licensing architecture

**Date:** 2026-11-03  
**Scope:** HealthOS first; reusable contracts for every GS native app (Store, Church, EMR, Wealth, SmartSusu, Extract, QualiCode and future apps).  
**Status:** Architecture and acceptance gates only. Existing HealthOS diagnostic/probe does not implement an authenticated node. Do not market this specification as a completed feature.

## Product promise and non-negotiable boundaries

The product has **two logically separate planes**:

1. **Customer-owned data plane:** encrypted local records remain readable and editable (subject to staff roles and valid feature entitlements) without internet. Native devices exchange authorised records over a local LAN only when they can communicate with an approved facility node. Cloudflare has no role in ordinary local clinical record flow.
2. **GS commercial control plane:** the owner-only GS Console and signing backend register **minimal facility metadata**, sell and sign initial app/module entitlements and process paid renewals or revocations. No patient records, household rosters, clinical content, financial transactions or full staff lists are required for activation.

Buying optional Cloudflare backups or internet sync is a **separate, opt-in contract**, deployed per customer with isolated keys, roles and retention policy. The company receives only the agreed control-plane metadata unless customers specifically consent to hosting their encrypted data. Data ownership remains with the customer.

“Fully offline” means no internet needed **after a signed activation has been received and cached**. Initial commercial activation must be verified by the GS signing service at least once; a code format or local toggle is NEVER proof of payment/entitlement. Free starter functionality may operate immediately within its explicit grant. Apps must disclose when a purchase, new device, expiry, renewal, revocation or seat expansion requires an online contact.

## First-launch and facility/account UX

A fresh **native** installation starts with only three clear choices: **Create a facility**, **Join a facility on local Wi-Fi**, **Open this device**. Create-facility asks for facility name/type and an admin account with an offline PIN/password (hashed with an appropriate memory-hard KDF), generates immutable facility/device IDs and an encrypted local repository, then reaches a useful local dashboard immediately. Legal or regulatory IDs, detailed clinical configuration, cloud account, staff, pricing and extras belong in Settings/Administration, not onboarding.

Joining a facility uses QR or a copyable verified **HTTPS** LAN address and a short-lived, one-time invitation. The user confirms the facility fingerprint/name, then signs in using their own approved identity; the administrator approves role, facility scope and device seat. Do not share the admin PIN or reuse a single employee identity. A PIN unlocks this device only; it does not mint a facility membership or feature licence. Provide a visible **Facilities** switcher to users authorised for multiple facilities and a clear independent **Users & Roles** list under the selected facility. Keep separate user, facility and organisation IDs; no automatic cross-facility chart visibility.

The **Settings** view is part of the application shell and must **not hide the bottom navigation**. All apps use persistent primary navigation; Settings is either a fifth tab or a shell-level overlay route that retains the bar and its selected/focus semantics. A nested detailed Settings editor may be a full page with a clear back action. A routed form never becomes a modal. Phone-first: one-column, plain-language controls, 48+ px targets and minimal steps.

## Local node runtime: real capability, not a displayed IP

A native **desktop or other eligible always-on native platform** may host an authenticated, embedded HTTPS service. One administrator initiates **Start local node** only after the OS reports a real bind/listener and the app has the required permissions. Other staff with the *specific* node-management permission may take over through an authenticated handoff; a routine clinician must not be able to publish the node merely by having the app open.

The UI has explicit states: Not configured → Checking device/network → Starting → Listening locally → Verified & ready → Stopped/Unreachable/Error. Only in **Verified & ready** may it display the actual discovered/private LAN IP, port, verified HTTPS link, fingerprint and invitation QR. Never invent an address, pairing code or running status. Local Wi-Fi may be isolated or block peer traffic; prove reachability from a second device before declaring ready.

Each device keeps an encrypted durable local repository with an outbox/change journal, idempotent event IDs, site+facility+device origin, causal version, signed membership/device identity and sent/received acknowledgements. Node accepts scoped pull/push via mutually authenticated TLS or an authenticated application-layer protocol with key pinning. It validates role **and** facility **and** entitlements on every API write, not just the menu. Discovery can use a QR containing link+certificate fingerprint; mDNS/Bonjour is optional fallback, not a security boundary. Reject mixed-content downgrade and loopback-only addresses.

Native limitation: an ordinary hosted **Flutter Web PWA cannot reliably host a TCP server or behave as an always-on LAN node**. Browsers can restrict HTTPS pages reaching a private HTTP host, local networking, background jobs and client certificates. iOS and mobile OS background/network restrictions apply. Therefore native desktop/hub hosts first; mobile-native and PWA **join as clients** under platform-supported conditions. A hotspot/router is not required to have internet, but it must permit device-to-device traffic.

## Conflict-safe shared records

Write locally first, durably, and queue a synchronisable event. A device must be able to create records while the node is unavailable; on reconnection reconcile by stable UUID and immutable operation IDs. Facility membership/RBAC and patient-identity scopes are applied before exposing data. Clinical histories are never reconciled by unreviewed last-write-wins. Use immutable observation versions, explicit amendments, tombstones with retention, duplicate-identity review, and conflict-resolution inbox for competing edits to the same encounter, prescription, stock movement, finances or assessment. Test two devices editing offline concurrently and another joining after days offline. Never equate “two devices can open a URL” with synchronised records. Show Pending / Synced / Conflict / Blocked per device and do not erase outboxes on failure.

Encrypted backups are distinct from sync: portable, passphrase/key-protected, versioned exports with integrity checks, tested restore into new devices and explicit cross-facility import authority. Node failure never destroys the only copy.

## Universal licensing contract

The central GS Console is a **sales/admin front end** to a dedicated signing/control service. Minimum submitted registration metadata: organisation/facility display name, random installation/facility ID, app identifier/version, selected purchased module IDs, one admin contact and purchased period/device-seat cap; optional district/address only for invoicing, not patient data. Use explicit metadata consent and publish retention/deletion policy.

GS Console: Clients → select facility/app → Modules & pricing → manually verify an offline transfer/payment → issue a one-time **redeemable code** → online redeem endpoint authenticates and atomically consumes code → server signs a canonical entitlement for **facility ID + installation/app ID + permitted modules + seat/device constraints + issue/expiry/grace + signed version**. Admins may download an owner-signed entitlement file when customer cannot complete redemption on the same device; the issuing step still requires owner-controlled online approval. Code alone never unlocks features.

The app trusts only a pinned GS signing key (rotatable via verified key IDs) and checks exact signature, application, facility, expiry, module IDs, seat and device identity. A locally stored boolean, formatted 16-character code, fixture value, unsigned JSON, role setting or local date change is **not** a licence. All protected operations enforce this entitlement at the use-case/repository boundary and local-node API, as well as in UI. Reject unknown modules by default; free capabilities are explicitly listed. A new feature starts **locked by default** until GS Console adds a matching signed grant. Trial is a signed grant with strictly bounded dates, not a runtime flag.

For offline verification, keep the last verified token and a tamper-evident monotonic check record. Grace windows are short and signed. There is an unavoidable physical limitation: fully offline software on a user-controlled machine cannot provide an absolute “never bypassed” guarantee against patched binaries/root access, device cloning or clock rollback. Use OS key stores/attestation where available, signed updates, anomaly detection on next connection, device limits and clear commercial terms; do **not** require continuous online checks or deny clinicians access to existing histories when payments lapse.

Revocation of an offline licence cannot be immediate until the device reconnects unless a signed short lease expires; disclose that trade-off. When licence expires, keep exported/read-only clinical history, legally required access and safe referral continuity; block new premium writes, not recovery or backups needed for patient safety.

## Security audit findings in current HealthOS source — blockers

- `ClinicalLicenceAccess.redeemActivationCode` currently accepts any 16-character string; it also has known sample-code shortcuts and updates local activated groups without contacting/verifying the GS server. **Not secure**.
- `setGroupActive` and persisted `_activatedGroupIds` are independent activation paths. `isGroupActive` currently accepts those flags before signed entitlements and returns true for many unknown group IDs. The mandatory release policy must remove those bypasses or bind them to verified signed grants.
- `HEALTHOS_ENFORCE_SIGNED_LICENCES` currently defaults to false (evaluation). Release CI must assert enforcement enabled **and** a trusted verification JWK, and must verify every gated write. Do not ship evaluation builds as commercial products.
- Local LAN status checks a TCP port and the onboarding process may return a fabricated fallback URL. This does **not** create or authenticate a HealthOS hub or guarantee record replication.
- The existing facility wizard still attempts cloud registration, token file download and LAN probe together. Separate local setup from optional later cloud and from actual node hosting; do not export a “ready” QR until node identity and listener are verified.

No current code should be described as meeting all these gates simply because Flutter analysis/tests pass.

## Planned implementation and quality gates

**Phase 0 — security containment:** isolate commercial activation from old fixture/toggle paths, add denial-by-default tests for arbitrary code/unknown module/wrong facility/wrong app/tampered grant/clock skew. Preserve current data while any migration is reviewed.

**Phase 1 — simplified local onboarding:** local create/open/join with facility switcher, local users/roles, no compulsory internet, persistent bottom bar including Settings. Test fresh and existing identities; never reset clinical data.

**Phase 2 — secure native node:** run a real node on eligible native host, authenticated QR invitation, LAN service identity verification, local TLS and permission-scoped endpoints. PWA/mobile are clients unless a particular native runtime passes a hosting test.

**Phase 3 — replicated records:** encrypted local-first outbox and idempotent conflict-safe exchange; offline weeks, crash recovery, duplicate merges, membership revocation, backup/restore. Clinical safety sign-off is mandatory.

**Phase 4 — universal entitlement contract:** shared typed app/module catalogue, verified offline signed token, seat cap and audited GS Console issuance with manual payment approval. Add modules without app-specific hard-coded code prefixes.

**Phase 5 — optional cloud:** each buyer selects and contracts for encrypted backup/remote sync; no Cloudflare dependencies in routine local care. Recovery, jurisdictional privacy, operational/financial metrics and audit trail validated.

Every phase must pass Flutter unit/widget/integration tests, Windows/macOS/Android/iOS capability gates as applicable, 2+ real-device LAN tests, threat modelling, accessibility and data-loss review. Do not merge the node or release a paid build as functional without the corresponding evidence.

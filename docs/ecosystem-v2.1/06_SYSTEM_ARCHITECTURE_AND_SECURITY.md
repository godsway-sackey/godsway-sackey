# 06 — Reference technical architecture, contracts and security

## Architecture pattern
**Build modular first.** Flutter/Dart for native-first apps and Arena (optional Flutter Web); static or web stack as appropriate for the public `site/`. Shared visual library and cross-app contracts in packages. A small service backend handles online identity, metadata, verification, notifications, app registry and gated wallet operations. Begin as well-bounded modules in a **modular monolith**, split only under operational pressure.

Suggested repository:
```text
soos/
├── site/                         # public landing, app directory, openShop publisher frontends
├── apps/
│   ├── soos_arena/               # optional identity + discovery entry point
│   ├── soos_church/              # standalone, private, offline-first
│   ├── snap_pos/
│   ├── open_extract/
│   ├── open_qual/
│   └── games/<game>/
├── packages/
│   ├── soos_brand/               # existing source-of-truth Open Canvas tokens
│   ├── soos_ui/                  # existing 4-tab accessible components
│   ├── soos_identity_client/     # scoped auth adapter, no embedded secrets
│   ├── soos_app_contracts/      # common manifests, models, validation
│   ├── soos_sync/               # optional signed, versioned record envelopes
│   ├── soos_wallet_client/      # disabled until ledger/payment service passes gates
│   └── soos_security/           # key management abstraction, consent guards
├── services/
│   ├── identity/
│   ├── app_registry/
│   ├── community_verification/
│   ├── oracle/
│   ├── wallet_ledger/           # server-authoritative; feature-gated
│   └── notification/
├── infra/                        # deployment, secrets, logging, backup policies
├── docs/
│   └── ecosystem-v2/
└── AGENTS.md
```

### Core service boundaries
**Identity:** user, sessions, organization RBAC, consent, OIDC tokens. **Directory:** apps/games, publisher verification, signed manifest, releases. **Community contributions:** eligible programs across sectors, voluntary claims, minimized evidence references, verification and human appeal. **Oracle:** configurable explainable estimates and moderation flags. **Ledger:** isolated double-entry accounting, wallet balances, transfer authorization, reconciliation and receipts. **Marketplace:** listings, order workflow, seller organization. **Notifications:** scoped, consented channel; must not include sensitive payloads in push bodies.

## Data and portability
Each app is data controller/processor in context; avoid global monolithic database. Use encrypted local databases when sensitive content is persisted, scoped store/service permissions, platform-managed encryption keys and versioned backup/export. Maintain explicit provenance/consent records for every cross-service event. Signed/encrypted event envelopes should include `event_id`, `schema_version`, `source_app`, `device_id`, `created_at`, `subject_or_org_scope`, payload hash and replay protection where appropriate. For P2P records, stable IDs and conflict resolution are domain-specific; do not auto-merge sensitive research files or payments.

## API and versioning
- Publish OpenAPI, JSON schemas, documented error codes, app manifests, supported migration windows, data retention and deprecation schedules.
- Protect server APIs via OAuth/OIDC access tokens with audience, scope, expiry and re-authentication for high-risk actions. No master API key embedded in clients.
- Strong resource authorization: default deny, verify org/project ownership before reads, exports or search. Use anti-replay and idempotency keys on all mutating financial endpoints.
- For integrations, only send the minimum consented event: `community_contribution_verified`, `checkout_payment_requested`, `payment_settled`, `app_access_granted`, etc. Do not share church membership, medical notes, openQual transcripts or openExtract images via generic event feeds.

## Crypto and secret handling
TLS for network; strong at-rest encryption with platform keystore/secure enclave where supported; AEAD (e.g. AES-GCM or ChaCha20-Poly1305) for portable encrypted archives; authenticated backup metadata, rotation and recovery. No homegrown crypto, printed private keys or secrets in telemetry. Server-side secret vault for operator keys, HSM/KMS when warranted, environment separation, independent signing key rotation and tamper-evident operation logs.

## Logging and observability
Collect only technical events necessary for operations; avoid raw personal content. Record login/device/recovery security events, app manifest revocations, community reviewer decisions, issuance approvals, financial ledgers and reconciliation exceptions. Separate private audit logs from public aggregate transparency. Error reporting must redact tokens, personal identifiers and file contents.

## Performance and resilience (initial targets, to measure)
Android-first low-end device; cold navigation responsive on modest hardware; offline apps function with airplane mode; server returns authoritative error on stale transactions; API p95 target <800 ms for typical noncritical calls under pilot load, ledger settlement benchmarked separately; RPO/RTO defined with operations before launch; accessibility testing at 200% text scale and supported screen readers.

## Trust boundaries and incident response
Review malicious app installs; marketplace counterfeit publishers; SIM swap and account takeover; compromised offline devices; community proof duplicates; oracle input poisoning; wallet race conditions; insider privileged issuance; privacy leakage through public DIDs; service outages and false settled confirmations. Implement threat modeling, vulnerability reporting, testing, code signing/review, backup restore drills, incident severity ladder, kill switches for payments/issuance and human appeals.

## Migration rule for existing apps
No forced identity migration. Offer `Connect to SoOS Arena` under Settings with identity-only scope disclosure. Preserve local app IDs and data; store optional `soos_subject_link` separate from original record identity. Disconnect must revoke tokens and stop sync without destroying offline records. OC adapters are modular and disabled until activated by explicit organization/user choice and formal release gates.

## Barter and community program services (v2.1)
Extend the modular service boundary with `services/community_programs/`, `services/barter_exchange/` or equivalent modules. Barter transactions are **consented agreements**, not ledger postings. Store offer/want pairs, negotiation versions, accepted party consent, fulfillment attestations, cancellation/disputes, privacy scopes and append-only material audit events; support offline creation of offer drafts and local handoff receipts. **Never** model barter as a zero-value OC payment because it misrepresents exchange economics and can trigger wallet coupling. A future OC add-on is a separately authorized payment reference to the barter agreement, settled through the ledger service.

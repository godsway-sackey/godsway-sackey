# 03 — soosID universal identity, organizations and access control

## Separation of identifiers
1. **Internal account ID**: opaque UUIDv7/ULID or equivalent, stable, private. `subject_id` used in identity service and relationship tables.
2. **Display handle**: optional user-friendly nickname or QR contact alias; rotate/revoke; no phone/email embedded.
3. **Issuer-dependent public DID (future)**: `did:soos:<method-specific-id>` only when method specification, create/resolve/update/deactivate operations, proof controls and governance exist. A string in that shape without a published method is **not** automatically interoperable or a functioning decentralized identity.
4. **Wallet/account ID**: distinct opaque ledger account ID; may rotate payment aliases. The public wallet address is not necessarily the login identity.
5. **Organization ID**: scoped organizational principal for shops, research teams, churches, game studios, verifiers and publishers.

## Authentication and recovery
**MVP:** tested identity provider supporting OpenID Connect (OIDC), passkeys/WebAuthn preferred, access and refresh token lifecycle, expiring signed audience-bound access tokens, device-bound sessions where practical. Secure alternative sign-in and accessible recovery for users without passkey devices; step-up re-authentication for sensitive tasks. No claim that cryptographic IDs replace authentication/recovery.

**Recovery:** trusted second factor and step-up for device reset; user notification, time delay or manual review for high-risk account/wallet changes; prevent social-engineering takeover. Never store recovery secrets in an ordinary app database or analytics logs. Revoke sessions and devices immediately.

**Cross-app SSO:** Arena/identity provider issues application-specific scopes, short-lived tokens and pairwise subject identifiers where feasible to reduce correlating user activity across apps. No arbitrary Flutter app receives the master identity secret. Never pass wallet signing keys to an app or plugin. Administrative RBAC enforced server-side and where applicable locally, not by hiding widgets.

## Permissions model
Use **RBAC plus contextual policy**, with role assignments scoped by `(subject_id, organization_id, service_id, role_id, active_from, revoked_at)`. Example: vendor in Shop A, secretary in Church B, coder in Study C. A user can hold many memberships. No blanket "Citizen vs Vendor vs Developer" mutually exclusive identity model.

**Authorizations:** explicit policy decisions based on scope, consent, resource ownership, org, context and sensitivity. Ledger actions use separate transaction authorization and limits. Issuing OC, reviewing impact, changing security policies, marketplace bans and viewing security logs require distinct privileged roles and separation of duties.

## User privacy model
- Each app controls its own domain database and encryption; only explicit approved claims travel via identity federation.
- Church affiliation, health records, research transcripts, payment/credit details are **not** shared into a global member profile.
- Minimize profile data; optional phone/email not public. Consents are granular, timestamped, revocable and intelligible.
- Pseudonymization is not anonymity. Do not publish one reusable ID across apps, leaderboards, markets and the ledger; use privacy-preserving aliases.
- Provide account export, device list, consent ledger, permitted correction/deletion workflow, dispute resolution, privacy notice and retention schedule; preserve narrowly necessary financial audit records where legally required.
- Introduce verifiable credentials only for specific use cases (e.g., verified program facilitator) using standards, selective disclosure where technically supported and explicit issuer/revocation governance.

## Data objects
`IdentitySubject`, `Authenticator`, `DeviceSession`, `PublicHandle`, `Organization`, `OrgMember`, `RoleAssignment`, `ConsentGrant`, `AppAuthorization`, `CredentialReference`, `RecoveryCase`, `AccessAuditEvent`.

## Threats and tests
Account takeover, SMS interception, token substitution, cross-app token confusion, malicious plugin access, device loss, privilege escalation, consent replay, organization-membership confusion, key rotation, malicious admin changes and linkability. Tests MUST cover revocation, token audience mismatch, duplicate member grants, offline expired session behavior and inaccessible recovery flows.

## Standards references
- OpenID Connect Core and scoped OAuth access tokens for initial SSO/federation.
- NIST SP 800-63-4 (July 2025 final) as authentication and risk reference.
- W3C DID Core 1.0 and Verifiable Credentials 2.0 for **future** identity portability, not a pretense of day-one decentralization.

# AGENTS.md — SoOS Ecosystem 2.1 policy overlay

> **HISTORICAL DESIGN:** The current root AGENTS.md **NO WALLET** policy supersedes all financial, OPC issuance, transfer, lending, payment and reward proposals below. They remain design history only. Never implement those features in the live Arena; keep existing disabled prototypes unreachable. Apps may independently record lawful external payments, without SoOS receiving or transferring money.

> **INTEGRATION INSTRUCTION:** This file is a proposal to *supplement* the existing root SoOS AGENTS.md. Preserve the existing navigation/brand/accessibility/repo tests. For target repo, store as `docs/ecosystem-v2.1/AGENTS.md` or merge these requirements into root after review. App-specific AGENTS.md may strengthen but never weaken these rules.

## Architectural invariants — strict
1. Every mobile app bottom bar has **at most 4 destinations**, >=34 logical px icons, >=15sp permanent labels, >=92 logical px bar + safe area, active red `#B42318` plus non-color selection cue. Settings not fifth destination. Use `soos_brand`/`soos_ui`, never divergent palettes.
2. Existing apps remain usable independently and offline where planned. Arena and soosID adoption are optional unless the product explicitly requires online identity. No forced migration.
3. NO access to Church members, openQual participants/transcripts, openExtract images, SnapPOS credit data, or other app-private records via universal identity alone. Context-bound, explicit consent and service-enforced authorization are mandatory.
4. Do not launch openCoins issuance, trade, transfer, wallet merchant settlement, OC game payouts or payment QR as live functionality without the separate formal regulatory, security and operations release gates documented in this pack. Use clearly marked fake sandbox tokens for tests only.
5. No claim that no fiat off-ramp, blockchain, DID, P2P or local SQLite inherently provides legality, privacy, decentralization, unforgeability or offline finality.
6. Keep CC (non-transferable community recognition), XP (game progress) and OC (proposed value unit) separate in code, storage, UI, API and documentation. No automatic conversion.
7. Server-authoritative monetary ledger with integer units, ACID double-entry accounting, unique idempotency scope, atomic multi-posting and immutable correction entries. UI must never show an offline OC intent as `settled`.
8. All mint/burn operations require policy version, budget/limits, independently authorized verifier/issuer roles, anti-duplicate protections and complete audit evidence.
9. `soosID` is an account identity, not an authentication mechanism or necessarily a wallet address. Use proven OIDC/passkey flows, secure recovery and token scoping; do not write homegrown crypto. A `did:soos:` string is future-only until a method specification/resolver exists.
10. Roles are multi-membership and organization/service scoped; deny by default, enforce in server/data layer, log privileged changes. No universal Trust Score, no public cross-app behavioral profile.
11. Oracle offers transparent suggestions with method/source/confidence and appeal; NEVER enforce hard `±20%` FMV for ordinary items solely from a model.
12. Gaming: no wagering, chance prizes of monetary value, OC payouts, exploitative monetization or child-directed finance without dedicated licensing/legal/safety analysis. Preserve age-specific privacy controls.
13. Open-source listings must respect actual license terms. App submissions require publisher verification, signed metadata, permissions declaration, review, revocation and support policies.
14. All exports/imports/sync use versioned schemas and explicit authorization. Encrypt persisted sensitive data and backups, manage keys securely, no token/private-key leakage to logs or third-party apps.
15. Every public financial/environmental claim is reproducible. Observed kg waste != measured CO2 saved. Don't claim carbon savings without baseline/method/uncertainty.

## Required implementation workflow
- Inspect existing root AGENTS.md and packages before edits.
- Start with a user story + architecture boundary + data classification + explicit release class.
- Define errors, pending/offline states and permissions before rendering buttons.
- Implement smallest end-to-end vertical slice with real validation and tests.
- Run formatter, analyzer, tests, security checks and structure validation; report unrun tests honestly.
- Preserve backwards compatibility through migrations, versioned contracts and documented rollback.
- Do not introduce token issuance/payment feature flags as enabled by default. No fake production balances, transactions or environmental impacts.

## Feature flags (default off)
`OC_WALLET_LIVE`, `OC_ISSUANCE_LIVE`, `OC_TRANSFERS_LIVE`, `OC_MERCHANT_CHECKOUT`, `OC_GAME_REWARDS`, `OFFLINE_OC_SETTLEMENT`, `DID_SOOS_METHOD`.

## Mandatory PR checklist
[ ] Brand/Nav 4-tab limits; [ ] consent/tenant boundaries; [ ] offline works without Arena; [ ] no unauthorized data sharing; [ ] game/CC/OC separation; [ ] server-side RBAC; [ ] ledger property tests for monetary feature; [ ] legal token gate signed; [ ] no false offline settlement; [ ] data backup and restore; [ ] audit & incident process; [ ] user-visible disabled/pending states; [ ] source and environment verification for ecological claims; [ ] sources kept current.

## Community exchange noncompetition invariants — v2.1
16. Eco work must NEVER be the only supported activity category. Implement configurable lawful/safe community tasks: learning, care, repairs, inclusion, culture, environment and future categories, with appropriate verification and safeguarding.
17. Barter must work without an OC balance, OC address, payment provider, internet or a price. Record bilateral consent and fulfillment; privacy-by-default. Do not write pseudo `0-OC` postings for barter.
18. Prohibit global wealth leaderboards, OC balance rankings, balance-weighted privileges, staking yield, VIP issuance multipliers and artificial competition for community rewards.
19. Treat Contribution Credits (CC) as distinct from OC and XP. No implicit automatic minting/conversion or redeemability. OC community issuance is future-only behind legal approval, separately authorized policies, caps, fairness review and auditable settlement.
20. Preserve the distinction between equal ledger rules and an untrue guarantee of equal OC balances or fixed buying power. The unit may be common, but exchange remains voluntary and prices negotiated.
21. Require accessible alternatives for community activity evidence, group attribution, no self-approval, dispute/appeal, transparent governance, and no unnecessary GPS or participant profiling.
22. Do not use community participation to reveal religious membership, health conditions, research activity or vulnerable groups across apps.

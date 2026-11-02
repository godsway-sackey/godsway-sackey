# Ecosystem v2.1 integration boundary

## Status

This repository has adopted the Ecosystem v2.1 pack as a **concept-stage
architecture and governance baseline**. The source pack was preserved here on
18 October 2026 without changing the behaviour of existing apps.

This is not a release of SoOS Arena, soosID, openCoins, a wallet, a marketplace,
or a cross-app data service. Existing applications remain independent and use
their current session/demo boundaries.

## First integration slice

**User story:** As a SoOS maintainer, I can find the approved proposed
architecture, contracts, decisions, and release gates in the repository before
planning a new ecosystem service.

**Architecture boundary:** documentation and versioned illustrative contracts
only. There is no backend, identity provider, persistent ledger, network call,
feature-flag runtime, data migration, or app-to-app integration in this slice.

**Data classification:** public technical and governance documentation. Contract
examples are synthetic. No person, Church, shop, research, document, credential,
wallet, or transaction data was copied into this directory.

**Release class:** `concept`. No production, pilot, financial, identity, or
regulated-sandbox claim is implied.

## Implemented Phase 0 building blocks

- `apps/5_soos_arena/` provides an isolated, local-only public directory shell.
  Its listings are synthetic/public metadata; it has no identity, network,
  account, data-linking, wallet, or OC settlement capability. The local preview
  validates every listing against the shared manifest contract and withholds the
  directory if any record is invalid.
- `apps/packages/soos_app_contracts/` provides versioned validation for the
  draft public app-manifest vocabulary. It rejects unknown public fields and
  private-data sharing by default. Wallet scopes fail closed unless a caller
  explicitly permits them for a regulated-sandbox or production manifest.

These are implementation foundations only. They do not satisfy the Phase 0
exit gates for a privacy/controller map, legal ownership, threat model,
developer terms, risk register, or signed measurable MVP scope.

## Invariants now binding on follow-up work

- Use the local [`AGENTS.md`](AGENTS.md) alongside the repository root rules.
- Keep Church, openQual, openExtract, and openShop records within their own
  authorization boundaries; identity never grants universal data access.
- Do not collapse CC, XP, barter, and OC into one balance or automatic
  conversion path.
- Keep all OC-related feature flags disabled by default. No OC intent is a
  settled transaction while offline.
- Any future financial ledger requires a server-authoritative, integer-unit,
  ACID double-entry implementation with idempotency, audit evidence, and
  correction entries. It also requires the legal, security, and operational
  gates in [08_ROADMAP_TESTS_AND_DECISIONS.md](08_ROADMAP_TESTS_AND_DECISIONS.md).

## Recommended next vertical slice

Phase 0 only: nominate decision owners, create the privacy/controller map and
data-classification matrix, record a threat model, and define an app-manifest
review process. Do not start Arena sign-in or any wallet/OC function until those
governance artefacts have owners and acceptance criteria.

When Phase 1 is explicitly authorized, start with an isolated Arena shell and
an opt-in, scoped identity boundary. It must prove denial of cross-tenant and
cross-app access while all existing offline apps remain usable without Arena.

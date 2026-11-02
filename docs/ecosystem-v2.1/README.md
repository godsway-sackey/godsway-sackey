# Society of Open Systems (SoOS) — Ecosystem 2.1
**Status:** Proposed target architecture / not an authorization to issue or circulate tokens  
**Version:** 2.1 (community-exchange architecture proposal; supersedes version 2.0 where different)  
**Prepared:** 15 October 2026  
**Primary markets:** Ghana-first, adaptable to other jurisdictions  
**Sponsor:** Society of Open Systems (SoOS)

## North-star
**One optional identity · Direct barter first · Fair community participation · One optional ecosystem wallet · Many independent applications.**

SoOS builds offline-first, accessible and interoperable tools for individuals, businesses, researchers, communities and developers. **SoOS Arena** is the optional gateway for app discovery, single sign-on, community contributions of every lawful kind (including ecological action), games, direct barter, service exchange, listings, and—only after regulatory sign-off—spendable openCoins.

## What this pack is
An implementation-oriented strategic specification. It resolves architectural assumptions from the original October 9, 2026 concept, sets deployment gates, and describes contractual boundaries. It does **not** assert legal compliance, make openCoins live, provide a functional wallet, or imply that services are fully decentralized already.

## Primary documents
- `01_PRODUCT_VISION_AND_PRINCIPLES.md` — charter, participants, outcomes, scope, terms.
- `02_ARENA_APP_AND_EXPERIENCE.md` — Arena IA, games, catalogues, journeys and accessibility.
- `03_SOOS_ID_AND_ACCESS.md` — identity, passkeys, organizations, permissions, privacy and recovery.
- `04_OPENCOINS_ECONOMY_AND_LEDGER.md` — reward separation, token policy, issuance, transaction invariants and offline realities.
- `05_OPENORACLE_AND_MARKETPLACE.md` — pricing advice, verified contributions, vendors, barter and developer registry.
- `09_COMMUNITY_EXCHANGE_CHARTER.md` — inclusive social/community activities, noncompetition policy, fair contribution governance, consent and participation.
- `10_BARTER_AND_OC_ECONOMY.md` — barter-first flows, multi-party exchanges, future OC unit design and policy decisions.
- `06_SYSTEM_ARCHITECTURE_AND_SECURITY.md` — components, data boundaries, P2P sync, assurance.
- `07_REGULATORY_GOVERNANCE_AND_RISKS.md` — Ghana-first policy gates, safety, audit and risk register.
- `08_ROADMAP_TESTS_AND_DECISIONS.md` — practical development phases and acceptance tests.
- `AGENTS.md` — SoOS master architecture-specific rules for coding agents. Supplement; do not replace existing root `AGENTS.md`.
- `architecture/*.mmd` — Mermaid diagrams.
- `contracts/` — illustrative app manifest, ledger transaction, barter agreement, and community contribution claim schemas with examples.
- `decisions/ADR-001.md` — first architecture decision record.
- `decisions/ADR-002.md` — governance decision: community contributions and barter first.
- `SOURCES.md` — dated official sources for legal/technical verification; have counsel validate current applicability.

## Important decisions (proposed)
1. Offline-first **apps** remain independent; universal identity and cloud wallet integration are **opt-in** and online-dependent for final settlement.
2. Start with centrally governed identity federation and an auditable service ledger; introduce DIDs/verifiable credentials and federated validation in later milestones, after benefit and threat modeling.
3. **Distinct layers:** non-transferable **Contribution Credits (CC)** for recognition, game **XP**, direct barter with **no currency**, and regulated/permissioned candidate **openCoins (OC)** as an optional neutral exchange unit. No automatic conversion.
4. No mandatory ±20% price bands. openOracle advises; human sellers choose prices subject to marketplace rules.
5. No global social trust score, no identity-linked public transaction history, no raw personal data on public ledgers.
6. Design for compliance with Ghana's VASP and privacy regime **before** enabling payments, P2P transfers or token issuance.

## Existing SoOS apps
- Church — attendance, people and finance. **No default shared wallet** and no cross-app religious-profile sharing.
- SnapPOS/openShop — normal cash/MoMo/credit book; future OC payment adapter is a separate, regulated extension.
- openExtract — private document OCR/AI; never share source documents via Arena automatically.
- openQual — private research; never expose participant transcripts or codes via Arena automatically.
- Future community programs (including ecological ones), learning games, maker tools, market/community apps — use registered app interfaces only.

## Install into the existing repository
Keep `site/`, `apps/`, `packages/`; add `services/`, `infra/` when a real backend exists. Save this pack as `docs/ecosystem-v2.1/`; add rules in `AGENTS.md` as a **supplement**, not a destructive replacement. No existing app is required to migrate immediately.

## Open decisions to resolve before committing the token MVP
Whether OC legally qualifies as a regulated virtual asset/payment instrument in each proposed usage; allowed users/territories; custody model; redemption rights; reversals/disputes; platform fee funding; environmental verification governance; guardian/child accounts; app-store distribution rules. Until resolved, use only synthetic sandbox balances and non-transferable rewards.

## v2.1 change summary
- **Eco actions are one accepted category**, not the exclusive source of recognition or future issuance.
- SoOS markets are **barter-first**: direct goods-for-goods, services-for-services and mixed trades work without any OC or wallet.
- **Noncompetition is a product and governance constraint**: no richest-user rankings, paid issuance advantages, staking, wealth-weighted governance or speculative returns. Equality means consistent fair rules and accessible participation, not identical balances or guaranteed prices.
- **CC** replaces the eco-specific **IP** terminology; legacy `impact_points` data is display-migrated only via an explicit schema migration, never silently converted into OC.
- **OC** (if authorized in future) facilitates indirect exchanges; no legal tender claim, fixed fiat peg, universal merchant acceptance or automatic conversion from CC/XP.
- The public release sequence remains identity → contribution/barter pilot → marketplace → legally gated OC ledger.

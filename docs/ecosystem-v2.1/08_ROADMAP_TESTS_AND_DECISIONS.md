# 08 — Implementation roadmap, release gates and acceptance criteria

## Phase 0 — Governance and architecture baseline
**Build:** publish v2.1 architecture, naming, brand, canonical SoOS permission/manifest vocabulary, dataset classification matrix, token classification memorandum commissioned with legal counsel, initial threat model, community contribution verification policy draft, developer terms, risk register.

**Exit gates:** privacy/controller map approved; legal position/decision owner assigned; all OC functions feature-flagged off; packages versioned; SOC/security issues tracked; measurable MVP scope signed off.

## Phase 1 — Universal identity and Arena shell (live without OC)
**Build:** `apps/soos_arena` with four-tab navigation, app directory, opt-in soosID (OIDC/passkeys), secure recovery and device session management, org membership, privacy grants, app manifest registry, consistent SoOS brand. All four existing apps remain independently usable.

**Exit gates:** sign in/out/recover works; wrong scopes denied; organization roles cannot leak across tenants; consent revoked propagates; no private data auto-import; smoke tests on older Android phones and at 200% text scale; no false OC spendable balance.

## Phase 2 — Community Programs, Barter Pilot and Games (non-financial)
**Build:** opt-in community tasks and offers across any approved lawful sector, verifier console, nontransferable CC recognition, optional social/environmental domain metrics with source and uncertainty, direct barter listings and agreements without OC, educational/skill games with XP, anti-abuse controls, appeals, reporting and export. No OC convertibility or merchant payments.

**Exit gates:** duplicates rejected; two reviewers cannot issue twice; audit trail reproduces every accepted community claim; accessible evidence alternatives and appeals work; barter acceptance is mutual; children's safety gates in place; sector outcomes distinguish observation from estimates.

## Phase 3 — Marketplace and developer directory (non-OC)
**Build:** shop and software listings, public catalogue from manually published SnapPOS snapshots, vendor verification, advanced barter and multi-party matching, publisher-signature checks, permission summaries, release channel controls, abuse reports and disputes. Existing cash/MoMo checkout stays outside OC and in SnapPOS, subject to its own requirements.

**Exit gates:** public pages cannot access private app data; revoked malicious app flagged; no prohibited cross-app permission; stale catalogue labelled; barter actions logged privately; seller appeals and price override work.

## Phase 4 — Controlled openCoins sandbox (only after regulatory sign-off)
**Build:** ledger service, accounting/reconciliation, online wallet, issuance approvals, quotas, KYC/AML controls where required, high-risk step-up, vendor test checkout, consumer dispute engine, statement export and funds safety. Synthetic value by default; real-user transfer only after applicable approvals.

**Exit gates:** written legal and supervisory approval as applicable; independent security audit, replay/concurrency/property tests, audit/reconciliation, incident and recovery drills, complaints/refunds, pilot merchant training, explicit "confirmed" settlement.

## Phase 5 — Deliberate federation and decentralization
**Build only if needed:** reusable verifiable credentials, registered/published DID method or interoperable existing method, independent verifiers, signed receipts, interoperable APIs, federated community verification and/or replicated ledger validation where cost/benefit justified. IPFS or blockchain optional: never store sensitive records unencrypted or immutably in public without dedicated privacy/legal design.

**Exit gates:** adversarial security review, resolver/VC conformance, operating-cost and energy baselines, lost-key governance, data-subject rights, transparency/audit.

## End-to-end acceptance scenarios
1. **Identity:** same user opts into Arena and SnapPOS; wrong app cannot read Church members or research transcripts. Revoke one app's consent and verify other apps remain working.
2. **Multiple roles:** a user is both a developer and Shop A vendor; role assignment in Shop A does not grant access to Shop B, Church B or Study C.
3. **Offline resilience:** SnapPOS creates a local cash sale offline; that remains a SnapPOS event, not an OC settlement. Arena may display stale public stock with last-published date.
4. **Game progress:** complete a game offline, sync XP on rejoin with replay prevention. No OC created in production by game completion.
5. **Community fraud:** two devices upload same event/photo/event code; only one validated claim may be awarded. Reviewer override requires reason and audit.
6. **Oracle:** sparse-data item shows low confidence; seller price override works; a flagged fraud case has reviewer and appeal record.
7. **Wallet concurrency:** simultaneous spend attempts exceeding available OC cannot both settle; replayed idempotency key cannot double post; client offline status remains pending.
8. **Wallet corrections:** refund is a linked new transaction, never in-place modification or deletion; ledger totals balance before and after.
9. **Games regulatory gate:** money/chance payout feature remains disabled absent appropriate legal classification and approval.
10. **Accessibility:** every phone app uses at most four large permanently labelled tabs, red active plus non-color cue, settings accessible without extra tab, no clipped labels at high text scale.
11. **Data portability:** export profile/consents, app settings and financial statements only with appropriate authorization. Encrypted app backups restore with integrity/version validation.
12. **App store:** revoked signer and permission escalation trigger updated review; installed app cannot silently gain wallet transaction scope.

## Release classification
- `concept`: document/mock only.
- `prototype`: fake/synthetic data; no claims of safety or production persistence.
- `pilot`: controlled real participants, purpose-limited, reviewed protections, may exclude monetary services.
- `regulated_sandbox`: approved token tests under applicable constraints.
- `production`: all legal, security, privacy and operational gates cleared.

## Decision backlog (owners required)
- A: Are CC redeemable for any goods? If yes, legal/tax classification may change; recommended no until reviewed.
- B: Is OC issued against approved community contributions across sectors, granted by grants, or earned as merchant revenue? Policy and funding must be coherent.
- C: Will a merchant ever promise Ghana cedis or cash-equivalent price? Avoid until regulated and reconciled.
- D: Are users required to register with phone numbers? Recommended no; passkeys + secure alternatives.
- E: Who governs attestation and issuance? Define independent reviewer quorum and accountable institution.
- F: Which data centers and retention rules? Choose based on local DPA requirements and security assessment.
- G: Game audience: children, adults, mixed? Define age/guardian mode before first game.
- H: Native Flutter, PWA, or both for Arena? Start Flutter-first with responsive web directory; choose implementation from research.
- I: Which SoOS applications are official, community published and third party? Create publisher policies and signatures.
- J: Which apps can initiate future payment? Default-deny and app-by-app approval.

## MVP definition of done
At the end of Phase 1, a citizen can sign in securely, recover an account, inspect connected devices/apps and permissions, discover SoOS apps and games, opt into an app without exposing other app data, and navigate Arena accessibly on an entry-level Android device—all while existing offline apps still work. No OC balances are misrepresented as live. This is a valuable, defensible first release.

## v2.1 specific acceptance tests (additional)
13. **Cross-sector parity:** tutoring, neighborhood repair, caregiving and recycling programs use the same application and verifier architecture; no `eco_only` hardcoding. Reward-policy differences have explicit rationales and appeals.
14. **Barter without account wallet:** member A posts a repair service; member B offers tutoring; both accept and optionally confirm fulfillment. There are **zero OC ledger transactions** and no wallet prerequisite.
15. **No competition:** personal and community dashboards never rank by OC holdings; CC is not automatically transferable; no VIP multiplier or paid reward tier exists.
16. **Fair accessible recognition:** approved group task supports attributed participation and appropriate accessible verification instead of a GPS photo mandate. A reviewer cannot verify their own task.
17. **Indirect exchange gate:** prospective OC settlement referenced by a barter agreement stays disabled until applicable regulatory approval; offline prepared intents are never counted as settled.
18. **Price freedom and consent:** openOracle suggests comparison ranges but no coerced standardized valuation; all parties explicitly approve final barter terms and any optional OC component.

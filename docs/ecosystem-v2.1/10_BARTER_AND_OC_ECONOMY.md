# 10 — Barter-first exchange model and openCoins unit (new in 2.1)
**Status:** Product and future-economy proposal. This document does not authorize OC transfers, issuance or merchant acceptance.

## Foundational market principle
SoOS is a digital tool for reciprocal exchange, not a system in which participation requires accumulating money or competing in public wealth standings. Participants can offer goods, skills, time, services or assistance.

## Three permitted exchange pathways
1. **Pure barter (first to launch):** A offers tomatoes and B offers tailoring; both accept negotiated quantities and conditions. No currency or wallet.
2. **Community service and gifting:** A helps a neighbor without asking for payment. Program may acknowledge contribution after lawful, consensual review; no compulsory OC issuance.
3. **Future OC bridge:** A repairs a bicycle for B, earns OC after a fully settled and permitted payment, then voluntarily spends some OC with C for food. This avoids the 'double coincidence of wants' but requires a real economic supply model and regulatory approval.

## Marketplace matching
Support `have`, `need`, `can_help`, categories, offered/needed quantity, item condition, pickup/delivery preference, scheduling windows, rough location sharing under consent, counteroffer, private chat with safety controls (later), mutual acceptance and fulfillment confirmations. Search and match based on interests, proximity, access needs, availability and clear filters; do not rank on wealth or wallet size.

## Agreement data
`exchange_id`, `type=barter`, `party_a`, `party_b`, `offer_a[]`, `offer_b[]`, `terms_version`, `accepted_a_at`, `accepted_b_at`, `delivery_commitments`, `fulfillment_status`, `cancellation_reason`, `dispute_case_id`, `private_audit_refs`. Use per-party signed or authenticated consent. Save timestamps without publicly broadcasting personal trade histories. Partial fulfillment and mixed service-goods transactions must be expressible.

## Transaction states
`draft → proposed → counteroffered → mutually_accepted → in_progress → completed` with `cancelled`, `disputed`, `partially_completed`, `resolved` where appropriate. Consent is revoked/reapproved after material amendment. For person-to-person exchange, offline agreement and in-person fulfillment can occur; later syncing is for shared history and moderation. Do NOT describe a local OC payment as settled under similar conditions.

## Optional OC as 'equal-field' currency (NOT live)
- OC is a standard unit of account/exchange across participating services if authorized and voluntarily accepted.
- No wealth rankings, staking or guaranteed profit; governance access must not be weighted by coin balances.
- A token does not ensure equal prices or purchasing power. Independent members determine acceptable exchanges; consider openOracle advisory estimates only.
- Avoid tying tokens to fiat at a guaranteed rate absent backing, audit and required licensing.
- **No auto-minting** from completed barter, community tasks, CC or game XP. Any issuance requires a separately approved and audited economic program.
- If OC transfers go live, use authoritative online double-entry settlement with reversible correction postings and explicit receipt IDs. Offline OC intent is pending, not payment.

## Fairness audit questions
Does the system systematically undervalue unpaid care relative to digital work? Can elderly, low-connectivity or disabled members participate? Are disputes decided impartially? Are wealthier members prioritized? Are exchange rates explained without fictitious certainty? Can an unbanked member use barter without KYC, subject to lawful marketplace requirements?

## Economic risks requiring dedicated policy
Token oversupply, too few accepting merchants, hoarding despite anticompetition design, unequal access to scarce goods, fraud in contribution verification, coercive volunteering, tax/accounting consequences of barter, refund and insolvency rights, account recovery and sanctions/compliance. Test these with simulated community economies; ethical intent alone cannot eliminate market scarcity or unequal holdings.

## Small pilot without OC
Start with one community, volunteers, a directory of needs/skills, bilateral agreements, clear completion and dispute records, and CC acknowledgment if appropriate. Measure participation diversity, fulfilled needs, fairness, abandoned matches and user understanding rather than ranking members or counting 'richest contributors'.

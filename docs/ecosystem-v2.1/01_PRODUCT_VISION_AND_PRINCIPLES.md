# 01 — Product charter, scope and principles

## Positioning
**Society of Open Systems (SoOS)** is an interoperable ecosystem of lightweight, useful, privacy-respecting digital applications. It focuses on real local needs and contributes to community service, mutual aid, ecological responsibility, cooperation and fair access. The umbrella destination **SoOS Arena** connects these services without owning all their data or making connectivity compulsory for daily use.

**Mission:** enable people and organizations to learn, work, trade, create and contribute to social, cultural, educational, environmental and other lawful community goals through accessible open systems.  
**Vision:** modular digital public-interest infrastructure with portable identity, transparent rules, sustainable incentives and developer participation.  
**Operating model:** open standards first; auditable governance; app-level autonomy; incremental decentralization where worthwhile.

## Product principles — mandatory
1. **Offline-first, not offline-fiction:** existing local workflows continue without the network; balances and transfers requiring anti-double-spend verification are not final until synchronized.
2. **Independent apps:** users may use Church, openQual or SnapPOS without joining Arena or revealing those records elsewhere. Shared identity is opt-in where possible, and app-specific data remains app-specific.
3. **Explicit consent and least privilege:** an app only receives approved minimum identity claims and permissions. A login token is not permission to access unrelated records.
4. **No speculative financial claims:** OC is not marketed as money, legal tender, a security, a profit opportunity, or guaranteed redeemable asset.
5. **Contribution breadth:** any lawful, consensual and safe social/community task can be proposed; ecology is one category. Verify what happened with proportionate evidence, and never describe unverified outcomes as proven impact.
6. **Human recourse:** manual verification, dispute handling, freezes, refunds where supported, account recovery, and appeal procedures are documented and accessible.
7. **Accessible by design:** preserve SoOS Open Canvas; four navigation destinations maximum; large labelled controls; explicit success/failure; plain language; low-bandwidth behavior.
8. **Standard contracts and portability:** documented schemas and export/import; app manifest permissions; versioned APIs; ability to leave the platform.
9. **Neutral governance:** a published decision process for issuance, bans, developer reviews, fraud controls, and oracle policy. No arbitrary black-box global trust score.
10. **Progressive decentralization:** do not use blockchain, P2P or DID merely to brand a local database as decentralized.

## Participants (multiple memberships, never a single role)
Member/Participant; Community Contributor; Vendor; Developer/Publisher; Game Player; Community Verifier; Organization Admin; Program Manager; Reviewer/Moderator; Platform Operator/Auditor. Each role is scoped to a service, organization, or project and granted through auditable, revocable assignments. One individual may hold multiple roles simultaneously.

## Ecosystem capabilities
**Foundation:** soosID, organizational membership, privacy/consent controls, app registry, common UI packages, notifications, encrypted export and device recovery.  
**Community:** Arena directory, mutual aid requests, volunteering and community projects across sectors, learning/skill games, badges and verified contribution records. **Barter:** voluntary peer exchanges of goods, skills, time and services, without requiring OC.  
**Commerce (gated):** local goods/services, listings, bargaining/barter, vendor settlement, point-of-sale adapters.  
**Value (gated):** OC wallet, issuance rules, transfer rules, receipts, reversals, financial reporting, compliance.  
**Developer ecosystem:** signed manifests, publisher verification, sandbox APIs, source/license metadata, vulnerability disclosure and updates.

## Clear terminology
- **soosID:** private stable account subject identifier; not itself a password or a blockchain wallet address.
- **SoOS Handle:** optional public nickname/QR alias that can rotate; do not expose the account's canonical subject identifier to strangers.
- **DID:** optional decentralized identifier built according to a published method and resolver; not mandatory for MVP sign-in.
- **Arena:** discovery and account shell; not a superuser with access to all app records.
- **CC / Contribution Credits:** non-transferable recognition records/units from accepted community contributions (including ecological action); not tradeable, cash, or automatically convertible to OC. Legacy Impact Points/IP terminology is deprecated.
- **XP:** game-specific experience and learning achievements; not currency or transferable property.
- **OC / openCoins:** proposed future platform value unit; not activated until regulatory and economic gates pass.
- **openOracle:** transparent decision-support engine for price ranges, community evidence consistency and risk flags; not an infallible market authority.
- **Open App Directory:** reviewed catalog; public listing does not necessarily imply software hosting or unrestricted installation.

## Goals and non-goals
**Year-one product outcomes (targets, not forecasts):** one login across selected SoOS apps, simple Arena PWA/Flutter shell, secure account recovery, project/org management, live app directory, inclusive community contribution verification pilot with non-transferable CC, optional barter listings and games using XP, data and permissions transparency.

**Explicit non-goals for first live release:** public transferable OC; off-chain/offline final OC transfers; self-declared production DID method; global price controls; publication of health/research/church data; real-money game winnings; fully decentralized network; independent financial institution status.

## Governance organization
Designate accountable leads for Product, Security/Privacy, Community Program Verification, Token/Economic Policy, Developer Trust, Consumer Disputes and Legal/Compliance. Approval logs and meeting decisions become revisioned policy documents. Publish public change logs and terms understandable to nontechnical users.

## Noncompetition and equality charter (v2.1)
1. A person's standing, access to base apps, safety protections and appeal rights must not depend on owning or earning more OC than another member.
2. No platform-wide wealth rankings, speculative OC investment marketing, paid rewards multipliers, rich-get-richer issuance, staking rewards, influencer reward privileges or weighted votes by balance.
3. The same OC unit and posted transfer rules apply to all eligible users; a seller still freely chooses whether to trade and on what mutually agreed terms. **Equal rules do not guarantee equal wealth, prices, supply, earning rates or acceptance.**
4. Contribution evidence must be proportionate and accessible. Community members facing disability, age, poverty, caregiving obligations, limited data access or poor connectivity must not be excluded from contribution programs merely for lacking physical proof equipment.
5. Reward program eligibility/valuation is transparent, independently reviewable, appealable and evaluated for inequitable treatment of care work, domestic/community services and skills not captured by market prices.
6. No compulsory community service to create an account or use nonfinancial SoOS applications. Participants may offer time/goods voluntarily without asking for rewards.
7. Direct barter is always available as a marketplace transaction type. Neither a wallet nor OC is mandatory for barter listings or completion.

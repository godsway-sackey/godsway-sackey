# 07 — Regulatory, privacy, governance and risk specification

## Legal caveat
This document flags regulatory questions; it is **not legal, tax or financial advice**. Obtain Ghana-qualified legal review based on final token design and user flows before public launch. Recheck regulatory guidance at implementation time.

## Ghana policy baseline as of 15 October 2026
- **Virtual asset services:** Ghana's Virtual Asset Service Providers Act, 2025 (Act 1154) establishes registration, licensing and supervisory requirements; the Bank of Ghana and SEC have issued official notices and sandbox guidance. Regulators look at actual functionality (issuance, custody, transfers, merchant acceptance) rather than whether SoOS calls OC "closed loop" or prevents GHS withdrawal. See SOURCES.md.
- **Privacy:** Data Protection Act, 2012 (Act 843), and Data Protection Commission registration/compliance guidance apply to processing of personal information. Map controller/processor roles for the identity operator, each app and any hosting providers; religious and medical/research contexts need particularly careful handling.
- **Games:** monetary-reward or chance-based games may trigger Ghana Gaming Act, 2006 (Act 721), and/or other rules. Games MVP uses XP and non-monetary badges only. Obtain legal assessment before introducing redeemable rewards, wagering, chance draws or prize competition involving items of value.
- **Payments/merchant services:** separate legal analysis for OC used as merchant consideration, stored-value arrangements, redemption/expiry, account restrictions, AML/CFT, sanctions, consumer remedies, taxation and accounting.

## Compliance gates by feature
| Feature | Before public activation |
|---|---|
| soosID + independent app access | Privacy notices, identity-security assurance, DPC compliance/registration assessment, account recovery, incident response |
| Community claims and CC (nontransferable) | Review rules, anti-duplicate checks, methodology, appeal/disclosure, legal check of reward status |
| Public shop/app directory | Seller/publisher verification, privacy and IP rights, takedown process, age rules, complaints |
| OC merchant payments / wallet / issuance / P2P transfer | Formal token & service classification; applicable licensing/registration/sandbox decision; appropriate compliance program; independent security/ledger review |
| Paid/chance-based games and coin prizes | Gaming/lottery/legal classification, age controls and required approvals before enablement |
| DID/VC and decentralized ledger | Public method & governance spec, interoperability tests, revocation, privacy assessment and security review |

## Responsible entity and accountability
Publish legal operator details and contacts. App operators may be independent controllers; identity service is not necessarily entitled to reuse their data. Maintain data-processing agreements where required. Designate a Data Protection Officer/Supervisor if required. Maintain a record of processing purposes, lawful basis, disclosures, third parties, retention/deletion schedule and individual access/rectification rights. Privacy impact assessment mandatory for identity correlation, geolocation, financial behavior and sensitive app integrations.

## Decentralization and governance
Do not label a company-run Postgres ledger "decentralized". Publish a *decentralization maturity level*: 0 locally autonomous apps; 1 centrally federated identities; 2 standards-based external verification; 3 independently operated attestors/validator services where useful; 4 genuine decentralized governance if institutionally justified. At each step document control, censorship resistance, recovery, cost, privacy and fraud tradeoffs.

Use an independent advisory/review process for economic rules and community task methods. Minting authority must not be unilaterally accessible to an application developer. Changes to rules require revision IDs, impact assessment, approval quorum (to define), effective dates, monitoring and notice. Ensure reviewer conflict-of-interest declarations and financial audit access with strict privacy limits.

## Risk register (initial)
| ID | Risk | Impact | Mandatory control / gate |
|---|---|---|---|
| R01 | OC classified as regulated asset/service unexpectedly | Launch restriction, financial/legal harm | Formal legal assessment, BoG/SEC engagement, OC feature flag disabled |
| R02 | Minting abuse or duplicate community proof | Supply inflation, loss of confidence | Independent reviewer, event uniqueness, issuance ceilings, anomaly checks |
| R03 | Offline double spending | Seller financial loss | No final offline settlement in MVP; pending labels; server authorization |
| R04 | ID/account takeover | Funds, identity and data compromised | Passkeys, recovery controls, session revocation, fraud holds |
| R05 | Cross-app sensitive data leakage | Severe privacy/reputational harm | Separate databases; pairwise tokens; consent and least privilege |
| R06 | Global trust score discrimination | Exclusion and fairness harm | Scoped verifiable badges, no sensitive profiling, appeal |
| R07 | Oracle price manipulation | Consumer/seller harm | Explainable advisory ranges, sample provenance, human appeal |
| R08 | Misleading ecological metrics | Greenwashing and fraud | Verified measures, methodology and uncertainty, independent audit |
| R09 | Game economies become regulated gambling | Legal and child safety risks | No OC-linked wagering, chances or redeemable prizes without review |
| R10 | Malicious app/publisher | Credential theft, malware | App signing, permissions review, publisher verification, revocation |
| R11 | Financial ledger data loss/corruption | User balance errors | Immutable postings, reconciliation, restores, observability |
| R12 | Exclusion of older/low-end-phone users | Reduced access | Large labelled controls, offline core tasks, accessible recovery |

## Incident handling
Severity-based response with contacts, containment switches for issuance/payment, evidence preservation, authorized customer notifications, regulator notification where required, postmortem and accountability. A breach of Church/openQual/openExtract data cannot be dismissed as general "ecosystem" analytics; each sensitive domain requires its own incident playbook.

## v2.1 community exchange classification and safeguards
- **Barter is not necessarily exempt from other law**: consider consumer protection, taxation, contract and sector-specific licensing for trade in goods and services. Facilitation must not be mistaken for free, riskless or legally unregulated activity.
- **Community rewards:** recognition credits that cannot transfer, buy goods or be exchanged have a different potential classification from spendable OC. Legal review must examine substance, not labels; issuing OC for community work is still token/payment activity once transfers or merchant acceptance become available.
- **Ghana 2026 baseline:** Bank of Ghana guidance on the Virtual Asset Service Providers Act, 2025 (Act 1154), and the Payment Systems and Services Act, 2019 (Act 987), should be assessed together where relevant. Obtain current counsel/regulator advice before live wallet activity (see `SOURCES.md`).
- **Activity-specific safety:** caregiving, medical help, education involving children, emergency services, food handling and other regulated practices may require vetting, safeguarding, consent, insurance or qualified providers. No automated rewards for coercive or illegal tasks.
- **Coercion and discrimination:** protect volunteers against compulsory work, pressured disclosure, token-linked exclusion, wealth-based voting and exploitative program design. Provide privacy-preserving and accessible complaint channels.

# 06. Data protection, consent, research sharing and family governance

## 6.1 Mandatory agreement: what can and cannot be compulsory
**Product decision:** Every setup wizard must show an intelligible information/consent checkpoint about why information is collected, security, retention, permitted uses and whether the chosen function causes transmission. The user must acknowledge this notice (with a versioned record) before activating that function. For processing that legally relies on consent, obtain a freely given, specific, informed, unambiguous and, for special-category processing where required, explicit affirmative choice. Different lawful bases may apply to strictly necessary personal-service processing, contract, health care, legal obligations or ethically reviewed research; do not label everything "consent" by default.

**DO NOT condition access to independent self-monitoring features on accepting optional external research, advertising, model training, unrelated analytics or blanket uploads to a facility.** The EDPB's GDPR consent guidance addresses invalid consent conditioned on unnecessary processing (https://www.edpb.europa.eu/documents/guideline/guidelines-052020-on-consent-under-regulation-2016679_en). A user may choose an optional research programme whose stated measurement and approved sharing are inherently required for *study participation*; declining that study must not silently forfeit unrelated personal tracking. In Ghana determine a lawful basis under Data Protection Act 2012 (Act 843), and seek qualified counsel for cross-border operations. This specification does not certify compliance anywhere.

## 6.2 Required setup checkpoints
| Workflow | Required acknowledgement/authorisation | Optional grants must remain OFF initially |
|---|---|---|
| Account | Terms and intelligible privacy notice, lawful basis for necessary account processing | marketing, AI training, research, commercial analytics |
| Profile | Notice of relevant health context and retention/subject access | facility sharing, external export |
| Activate a check-in module | purpose, expected types, local storage and limits; subject's authorisation | upload to a selected facility and external research sharing |
| Create local family profile | legitimate relationship, subject representation/capacity, notices | facility records and research export; require separate proof |
| Facility link | verified facility and authenticated matching; what the link enables | ongoing PGHD sharing, professional records release and care-team access each separate |
| Trial setup | understandable study-vs-personal distinction, intervention safety, measures and cost use | research aggregation, AI model training, multi-user pooling |
| External data export | destination, chosen fields, data class, deidentification limits, preview, final confirmation | permanent background sharing grants |
| Cloud backup | provider/region, storage encryption, recovery and retention | separate from export/research consent |

Each grant must include `grant_id`, subject, acting principal/proxy authority, controller, recipient, purpose, data categories/metric codes, time range, duration/expiry, legal basis, explicit consent flag if relied on, consent text/version, creation time, proof of comprehension when appropriate, withdrawal actions and audit log. A scope-change always requires explicit review; **no new module is silently added to an old grant**.

## 6.3 Global legal/regulatory profile matrix
| Area | What must be reviewed | Implementation proof |
|---|---|---|
| Ghana | Data Protection Act 2012 Act 843, DPC registration/applicability, health-sensitive processing, data subject rights, processor/controller roles, lawful international transfer | Ghana counsel/privacy officer review, local policy records, agreements |
| EU/EEA/UK | GDPR/UK GDPR Article 9 health-data basis + Article 6 basis, privacy by design, DPIA where high risk, controller/processor, international transfer requirements | jurisdiction-aware controls, documented lawful basis, DPIA/DPA/SCC where applicable |
| USA | HIPAA only for covered entities and business associates when applicable, plus relevant state health/consumer privacy laws and FTC considerations | role-specific and jurisdiction-specific compliance review; no "HIPAA certified" badge |
| All markets | minimal data, retention and deletion rights, security and incident response, children and proxy mandates, international transfer conditions, accessibility, app-store declarations | region-aware notice versions, verifiable data flows, audit controls and human approvals |

Never represent all countries as having identical data rights. If a requested share crosses borders and legal conditions are not configured, block that recipient transfer while preserving the user's local monitoring. Restrict sensitive TB/HIV, sexual/reproductive, minors' and mental health records by rule, even in an otherwise authorised family account. Geolocation, raw identifiers and exact birth dates have special reidentification risk in long longitudinal datasets.

## 6.4 External de-identification cannot be automatic anonymity
- User-facing "Summary" can be less revealing but still identifiable if uniquely linked to a person.
- "Pseudonymised" retains linkage potential and generally remains personal data under GDPR.
- "De-identified" requires defined method and context-specific risk assessment. For HIPAA regulated data, apply safe harbor **or** documented expert determination where relevant (https://www.hhs.gov/hipaa/for-professionals/special-topics/de-identification/index.html); not universally transferable to GDPR/Ghana.
- Before external research export: field-category selector → date range and suppress highly unique dates/locations → transformation and small-cell/sparse-sequence review → quantitative disclosure-risk review by approved specialist when necessary → preview data/metadata and residual-risk notice → explicitly authorised destination/security channel → logged transfer and expiry/withdrawal route.
- No default download of dependent raw records; no raw patient UUID, national ID, exact GPS, face images, unredacted narrative notes, or family identifiers in external research files. Free-text must be scrubbed/reviewed before any de-identification claim.

## 6.5 Family and capacity-aware access
Local profile does not create national MPI patient record. Verified facility identity link and legal proxy power are **separate**. Store `relationship_type`, `basis_of_authority`, documentation verifier and validity, scoped actions (read self-monitoring, record daily entries, export, view facility records, consent to research), active subject, age/capacity and required reassessment. Child privacy/assent rules and transition to adulthood must be implemented. Older adult's own competent consent overrides a caregiver's convenience; only valid alternate legal basis permits a representative decision. Revoke access across new sessions and sync devices; warn that previously downloaded records cannot be recalled.

## 6.6 Sharing architecture and audit
One grant applies to one subject or explicitly enumerated subjects, never to a household by default. Recipient/purpose/scope/expiry must be explicit; new daily observation categories are excluded until reauthorised. Transfer uses authenticated end-to-end service transport with delivery evidence, idempotency token, audit receipt and status `draft|reviewed|authorized|queued|delivered|failed|revoked|expired`; a "share" icon must only open a consent/review flow. Do not embed health payload in public QR, push text or URL query string. No external marketing analytics/advertiser SDKs on clinical measurements.

## 6.7 DPIA, safety and user controls
Implement data inventory, classification, processing map, threatened adversaries, data minimization, retention/deletion rules, recovery/deletion-withdrawal policy, subprocessor list, regional residency, cross-border transfer mechanisms and breach playbook. Provide user access/export, correction, consent history, withdrawal, deletion request and backup deletion limitations. User must confirm export destination and understand offline copies can't be remotely revoked. Incident response must include caregiver account takeover and misrouted health-data export tests. Privacy officer/legal review required prior to real-data launch in each target market.

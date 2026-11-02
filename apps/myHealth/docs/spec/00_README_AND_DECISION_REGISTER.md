# myHealth: Unified Personal Monitoring and Personal Discovery
## Specification package v1.0 - 20 October 2026

**Status:** detailed product/design/technical **implementation specification**, not a clinical protocol approved for patient deployment, a legal compliance certification, or evidence that current code already implements these features. **Destination:** `/Users/gee/Projects/1_HealthOS/myHealth`. **Legacy design references:** the previously supplied companion prototype `interactive_healthpath_prototype(1).html`, `TERRA_myHealth_HealthPath_Implementation_Brief.md`, and `HEALTHPATH_MASTER_CONCEPT_AND_RESEARCH_PLAN.md`; do not ship their insecure demonstration behaviour. Actual Flutter repository has **not** been independently examined in this package.

## Read these documents in sequence
| Order | File | Purpose |
|---|---|---|
| 01 | `01_PRODUCT_SCOPE_AND_JOURNEYS.md` | Product boundaries, navigation, seven account/profile settings blocks, caregivers |
| 02 | `02_UI_UX_DESIGN_SPEC.md` | Companion parity, one-item-per-screen form system, theme, accessible interaction |
| 03 | `03_HOME_MONITORING_CATALOGUE.md` | 28 nonduplicative monitoring areas, baseline, measures, applicability, methods and resource hooks |
| 04 | `04_CLINICAL_RULES_AND_VALIDATION.md` | Generic validation engine, standards-review process, safety escalation, examples |
| 05 | `05_RESOURCE_AND_COST_SCIENCE.md` | Expense/resource data, measurement, attribution, trial economic analysis and modelling |
| 06 | `06_DATA_PROTECTION_CONSENT_FAMILY.md` | Required data-processing acknowledgement versus independently optional sharing; global privacy, proxy care |
| 07 | `07_NOF1_RESEARCH_AND_BAYESIAN_PROTOCOL.md` | Methods, allocation, duration, carryover/washout, adaptive safeguards, analysis and reporting |
| 08 | `08_TECHNICAL_ARCHITECTURE_DATA_API.md` | Flutter architecture, canonical data models, API/offline contracts, FHIR mapping |
| 09 | `09_NATIVE_SECURITY_AND_APP_STORE.md` | iOS/Android biometrics, key management, restore, device permissions, store launch gates |
| 10 | `10_DESIGN_ARTIFACTS_AND_ACCEPTANCE.md` | Wireframe index and exact acceptance requirements |
| 11 | `11_DELIVERY_SEQUENCE_TEST_AND_GOVERNANCE.md` | Build order, phased releases, test matrix, traceability and handoffs |
| 12 | `12_AGENT_IMPLEMENTATION_PROMPT.md` | Self-contained copy/paste agent instruction, executable sequentially |
| 13 | `13_SOURCE_REGISTER_AND_REVIEW_LOG.md` | Citations, review authorities, evidence provenance and unresolved decisions |

Additional machine-readable assets: `contracts/monitoring_catalogue.v1.json`, `contracts/checkin_record.example.json`, `contracts/consent_grant.example.json`, `contracts/trial_protocol.example.json`, `contracts/resource_expense.example.json`; `design/` SVG wireframes.

## Decisions, approved as design *proposals* for owner confirmation
- **Retire the standalone legacy companion name** in all product-facing UI, analytics labels, routes, design references delivered to users, marketing and brand copy. Keep concepts; legacy source filenames may be preserved for archival traceability and migration mappings.
- The **existing myHealth Home remains** the landing screen immediately after minimal account creation. No forced health questionnaire or research enrolment.
- Profile/Settings has exactly **seven ordered blocks**: 1 My Profile, 2 Security, 3 Data Management, 4 Set Up Family, 5 Set Up Daily Check-in, 6 Check What Works for You, 7 Notifications. Theme and Ideas relocate to global header, Ideas gets additional Home shortcut.
- Global bottom destinations: **Home | Check-in | Discover | Records**. This is a *proposed* replacement that agents must reconcile with the actual installed app before changing and must retain at most four tabs.
- Every user-selected monitoring item and applicable trial cost entry uses **one question or logical item per screen**, Previous / Next, draft autosave, final summary with Edit per item, then explicit Confirm & Save; urgent warnings are never withheld until final review.
- **Diabetes self-care (old #5)** is a condition programme assembled from Glucose (#4), General Medication (#12 after renumbering), food/activity/foot care. No duplicate fact entry or stand-alone duplicate measurement engine.
- **Fatigue/function (old #16)** is a nested pack under Wellbeing/Energy/Function (#14 after renumbering). Independent symptom modules may still be selected when clinically relevant. This yields **28 monitoring groups**.
- Every check-in and intervention can ask about **resources and costs**. The expense amount itself may be zero, unknown, covered by someone else, not applicable or declined. Never require payment and never infer zero from a skipped cost item. Costs are private financial/health-context data.
- Users must encounter and acknowledge transparent **necessary service processing terms** at setup, and explicit individual **data handling notices** when activating monitoring, dependent management, facility exchange or research. External research and routine facility uploads are **NOT automatically or universally compulsory**. Where the user chooses a separately administered research study or linked facility service, the necessary scoped permissions for *that* activity must be obtained; a declined optional transfer cannot disable otherwise independent personal tracking. Legal basis depends on jurisdiction and purpose.
- Robust mobile security: separate account authentication from local biometric vault unlock; protected encryption keys; no server or app retains raw biometrics; security and recovery tested per platform. No production readiness claims without verified evidence.

## Source maturity and release boundaries
The 12 October field-test readiness note in this conversation limits existing app behaviour to synthetic evaluation and documents technical blockers. These documents define **target requirements**, not a claim that those blockers have been fixed. Source-specific numeric clinical thresholds require professional verification; illustrative example schemas use no production-approved clinical cut-offs. Trials cannot alter prescribed medicines autonomously. Human clinical, ethics, regulatory and privacy approvals remain separate from engineering completion.

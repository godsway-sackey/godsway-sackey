# 01. Product scope, identity and end-to-end journeys

## 1.1 Product architecture
One **myHealth** account and one installed application, with distinct domains sharing a consent-aware infrastructure:
- **Identity/Profile:** account identity, progressive health baseline, legal representative/family contexts, linked facilities, preferences.
- **Daily monitoring:** configurable observation/check-in/questionnaire programme, derived personal timeline, descriptive patterns, costs/resources.
- **Discover:** observational reflection and pre-specified low-risk N-of-1 comparisons, outcome logging and controlled personal insights.
- **Records:** imported professional data, trusted source provenance, facility pairing, user-authorised exchange and emergency information.

No competing duplicate observation store. A home BP observation used in Discover, a graph, an export and a facility summary is one immutable observation ID with references, not four data records. A professional BP reading remains a professional record (separate provenance), even when displayed beside self-observations.

## 1.2 Account creation and first use
1. Create authenticated account with minimum essential credentials and explicit notice describing required processing. Store version, language, jurisdiction and acknowledgement date. Provide accessible privacy summary and full details.
2. On first success, open existing Home, not a forced baseline wizard. Optional setup nudge; do not block Home because height or chronic-condition status is unknown.
3. Profile setup can be resumed later and asks baseline items only when a selected monitoring pack needs them. No manufactured default readings.
4. Facility pairing, home-health transmission, research enrolment and AI secondary use remain separate. No MPI link is created merely by creating a local account.
5. On every page show active subject, accessible person-switch control, Ideas shortcut and optional theme toggle; maintain clear return and back navigation.

## 1.3 Four global destinations and seven profile blocks
Home (retain current structure, add Today and Ideas), Check-in (today's scheduled modules, history/trends), Discover (plans/trials/observations/results), Records (professional records and verified facility link). Profile icon from global header opens a seven-block profile/settings hub:

1. **My Profile:** identity and contact, optional detailed baseline, emergency information, relevant self-reported conditions/history, devices, preferences, provenance and verification flags. Mark verified information versus self-report. Each baseline set is dated and editable with previous-value history.
2. **Security:** login/passkey, PIN/local lock, biometrics, active devices, account recovery, session logout, export step-up authentication. Concise copy, no decorative warnings.
3. **Data Management:** facility linkage and status; import; categorized CSV/JSON export; external summary/de-identified sharing with reidentification-risk warning; data access/revocation history; encrypted local/cloud backup and restore; syncing, retention, delete requests. Provider clinical sharing and research exports are never conflated.
4. **Set Up Family:** create local dependent profiles, relationship, relevant legal capacity, guardian/caregiver authority evidence, authorization scope/expiry, patient matching/verified facility link only after facility-confirmed consent; independent health and research choices by subject.
5. **Set Up Daily Check-in:** select active subject; recommended applicable programmes; choose specific questions, frequency, baseline needed, device/method, optional notes, costs/resources, reminders, privacy/recipient controls; preview a day; finish.
6. **Check What Works for You:** accessible education and separate experimental consent; goal, feasible safe intervention and outcome, design, optional baseline/washout, periods, dates, adherence, cost, sharing, review/start; a clinician/research approval gate for consequential trials.
7. **Notifications:** by subject and programme; check-in due, intervention due, outcome prompt, missed entry, safety, verified facility messages, quiet hours and minimal lock-screen details.

## 1.4 Journeys and access matrix
| Journey | Start | Required condition | Completed evidence |
|---|---|---|---|
| Personal glucose log | Home > Check-in setup | App processing notice; user selects glucose | Actual value + unit/context + review + saved observation + cost option |
| Weight goal | Profile > Set Up Daily Check-in | baseline height and weight if BMI requested; dated goals | weight timeline + unit conversions + goal progress without inappropriate risk label |
| Caregiver for child | Profile > Set Up Family | subject scope, caregiver role, youth-specific safeguards | separated child timeline; no unintended account-owner export |
| Link a facility | Data Management > Facility Linkage | verified institution, authenticated pairing, identity match | linked status and verified source; no blanket sharing |
| Give selected records to facility | Records > Share | recipient verification, explicit scope and subject authority | versioned grant, reviewed content, delivery/receipt state |
| Export de-identified research data | Data Management > Share | voluntary specific research consent, disclosure review and authorised workflow | data-minimised reviewed export and record of consent; risk remains unless evaluated |
| Discover routine | Discover | evidence-screened low-risk plan, separate experiment acknowledgement | immutable protocol, adherence, outcomes, costs, uncertainty summary |

## 1.5 Family identity model
Three layers must never be confused: (a) *local subject profile* (not a clinical identity); (b) *verified facility patient link* with external identifiers and provenance; (c) *caregiving authority grant* controlling actions, records and expiration. Separate patient ID, account ID and caregiver relationship ID. An older adult with capacity must authorise access; family relationship alone is insufficient. Do not automatically publish child/dependent records externally. A subject-switch barrier appears before recording/exporting anything for someone else.

## 1.6 Cross-domain status language
"Saved locally" means saved locally only. "Pending sync" means queued. "Shared" means authenticated delivery evidence, not clicking a button. "Reviewed" means checked by an identified qualified reviewer, not algorithmic suggestion. "Estimate" vs "measured" vs "imported" remain visible. "Research consent active" does not imply facility data sharing. Acceptable modes: fictional synthetic evaluation, local private use after security acceptance, permitted facility exchange after approval, research export after protocol/privacy approval.

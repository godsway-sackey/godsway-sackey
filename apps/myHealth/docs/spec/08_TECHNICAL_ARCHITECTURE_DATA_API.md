# 08. Flutter technical architecture, canonical storage and contracts

## 8.1 Repository and module separation
Canonical repo `/Users/gee/Projects/HealthOS` and application `apps/myHealth/`. Reuse actual `healthos_core`, country profiles, identity/provenance and existing modules only after source inspection; avoid hypothetical directory names as fact. Suggested feature boundaries within app, named according to existing conventions: `identity_profile`, `family_proxy`, `monitoring_catalogue`, `form_engine`, `observation_store`, `resource_cost_ledger`, `discovery_protocols`, `statistical_analysis`, `consent_sharing`, `clinical_records`, `secure_vault`, `device_bridge`, `notifications` and `offline_sync`. Split reusable validated pure-Dart domains into existing shared packages only when justified; do not force an unnecessary mono-package rewrite. **No other second companion app.**

## 8.2 Canonical schema (minimum)
| Entity | Key columns / invariants |
|---|---|
| `Account` | accountId, authPrincipal, locale, jurisdiction, createdAt, versioned accepted necessary notices; not the same as patient ID |
| `Subject` | subjectId, accountId, DOB provenance, identity claims, capacity status, active indicator; one primary user + dependent subjects |
| `IdentityLink` | linkId, subjectId, facility/provider, verifiedMPIId scoped, method, verification status, timestamp, source; no auto-MPI create |
| `ProxyAuthority` | authorityId, principal, subject, legal basis/evidence metadata, permissions, reviewedAt, expiry, revokedAt |
| `BaselineFact` | factId, subjectId, fieldCode, value, unit, effectiveAt, recordedAt, source, verification class, history; relevant to activated module |
| `MonitoringModule` | code/version, eligible populations, baselines, question flow, measurements, prompts, cost hooks, rule bundle revision |
| `MonitoringPlan` | planId, subject, selected modules, metrics, due schedule, device, notes/cost policy, consent state, status, revision |
| `CheckinDraft` | draftId, subject, questionnaire version, answers by questionId, conditional answers, modifiedAt, encrypted/protected |
| `CheckinSession` | sessionId, subject, plan ID, date, source, submittedAt, local save state, correction linkage |
| `Observation` | obsId, sessionId, subject, coded metric, original value/unit, normalised unit if compatible, effectiveAt, recordedAt, context, source, device, note, status, supersededBy |
| `ResourceEvent` | resourceEventId, subject, owning checkin/activity/trial, resource code, quantity/unit, actual/estimated, costMoney, payer, date, allocation keys, sensitivity |
| `CareActivity` | activityId, subject, trial/plan, scheduledTime, actual time, completed/partial/missed, coarse context location, notes, resource links, safety events |
| `TrialProtocol` | protocolId, subject, goal, intervention schema, primary metric/unit, design, prior review, phases, washout rationale, immutable revision, consent |
| `TrialPhase` | protocolId, sequence position, arm, start/end, baseline/washout marker, randomized sequence provenance |
| `TrialOutcomeLink` | protocolId, observationId, phaseId, role primary/secondary; **not copied data** |
| `ConsentGrant` | grantId, subject, principal, recipient, purpose, scope, expiry, legal basis, acceptance method/version, status, revocation |
| `AccessTransferAudit` | immutable ID, what field refs, recipient, subject, actor, purpose, timestamp, delivery result, jurisdiction, redaction profile |
| `ReminderSchedule` | reminderId, subject, target type/id, zone/time, privacy level, done/skip/quiet hours |
| `StatisticalResult` | resultId, protocol revision/hash, data snapshot IDs/hash, model version, diagnostics, uncertainties, reviewer state |
| `SyncQueue` | jobId, local UUID, subject, operation, idempotency token, key version, revision, retry/ack state |

Unique invariants: `(subjectId, observationId)`, `(subjectId, checkinSessionId)`, resource event ID across activity/check-in duplicate references, no duplicate child MPI records on local creation. Financial values stored as scaled decimal/integer minor units with ISO currency code. All events support corrected versions and audit rather than silent overwrites.

## 8.3 Form engine schema
Typed `QuestionnaireDefinition` with `formId`, version, subject group, applicability predicate (sandboxed declarative DSL), conditional questions, single item per page, required/optional, value type, unit options, measurement context, text translations, help/citations, availability, costHookPolicy, human review state and final-summary spec. `QuestionnaireRun` stores typed answers with stable question IDs. Drafts persist between page steps; failed final commit cannot partially save observations. Submit in a transaction with explicit idempotency key; retry after crash returns same session. True urgent values must trigger guidance before final commit.

Example screen-state transitions:
`plan_selected → question_1 → ... question_N → review → correcting_question_i → review → saving_local → saved_local → [optional verified transport]`.
Going back must not lose typed values. If branch conditions change, mark skipped answers as inactive rather than leaking them into submission.

## 8.4 Data access and use boundaries
Account-specific encryption, per-subject access checks, role of proxy, facility connection and grant are checked in the repository/service layer and again on server for remote operations. UI hiding a card is not authorization. Do not use SharedPreferences as the authoritative clinical vault for production user measurements unless a defensible encryption/key/backup implementation is actually established. Native SQLite/structured local DB with verified encryption and key management is appropriate subject to platform testing; web/PWA requires a separately documented storage-threat model. Do not promise cross-device E2EE until demonstrated.

## 8.5 Offline-first and sync
The local observation ledger is canonical for offline self-entry. Each record includes UUIDv7 (or existing shared ID convention), owner subject, idempotency key, occurrence time, created time, revision and provenance. Sync transmits only allowed destinations and scoped records, authenticated requests and signed transport (TLS). Conflicts: never resolve two physiological measurements by averaging; deduplicate retransmissions by event ID, retain concurrent versions or prompt a human merge, write audit. Deleting a draft and correcting a committed event are distinct operations. Sync grants must be checked at send time, not just selection time, and remote grant expiry handled. A failed sync is not "shared".

## 8.6 External facility interoperability
Map where appropriate to HL7 FHIR R4 Patient (professional matching when authorized), RelatedPerson (verified proxy), Observation (coded value/unit), Questionnaire/QuestionnaireResponse (source question/answer), Provenance, Consent, DocumentReference/Composition for approved summaries. Mapping requires jurisdiction-specific profiles and source-level provenance. Not every home record is a verified clinical result; use explicit observation provenance and confidence flags. Clinical exchange uses authenticated recipient workflow, with legitimate MPI resolution, never raw speculative MPI creation. Do not expose broad patient datasets through QR.

## 8.7 API surface (candidate, refine against actual backend)
- `GET /me`, `PATCH /me`, `GET /subjects`, `POST /subjects`, `POST /subjects/{id}/proxy-authorities` (server validates legal evidence; do not self-assert verified proxy).
- `GET /monitoring/modules`, `PUT /subjects/{id}/monitoring-plans/{plan}` (versioned catalog).
- `POST /subjects/{id}/checkins` with idempotency key and observation+resource lines transaction.
- `GET /subjects/{id}/timeline`, `POST /subjects/{id}/observations/{obs}/corrections`.
- `POST /subjects/{id}/trials` for approved low-risk protocol types, `POST /trials/{id}/activities`, `POST /trials/{id}/outcomes`.
- `POST /consent-grants`, `POST /consent-grants/{id}/revoke`, `POST /record-exports/preview`, `POST /record-exports/authorise`.
- `POST /facility-link-challenges`, `POST /facility-links/confirm`, `GET /audit`.
All paths illustrative contract targets, not assertions that current backend implements them. Remote operations enforce authentication, tenant/facility segregation, subject and grant permissions, rate limits, audit and replay resistance; never accept client-supplied "clinician approved" booleans as authority.

## 8.8 Migration and backwards compatibility
1. Inspect current actual app/models/routes/data and snapshot on-device local schemas (synthetic fixtures only until production security accepted).
2. Inventory old named companion entities/labels and map to canonical myHealth types. Retain IDs/provenance and record a reversible migration plan.
3. Add new schema and adapters alongside old read APIs; backfill with idempotency and per-subject consistency checks; no forced drop/rename of tables before validation.
4. Dual-read only during controlled migration; one new write path; no duplicate observations or separate balances.
5. Install/upgrade/restart/offline/corruption/recovery tests on Android and iOS; rollback strategy for each major schema change.
6. Only remove obsolete branding/routes after compatibility tests; no historical data overwritten.

## 8.9 Performance, telemetry and confidentiality
Bound cold-start query size and chart downsampling while preserving raw facts. Cache catalog definitions offline. Profile-scoped optimistic UI with transactional persistence. Performance telemetry must not contain diagnoses, measurements, GPS, search text, trials, finances or auth tokens. For ethically approved implementation research, metrics like question completion/abandonment and error counts can be tracked separately with privacy-safe aggregation and independent notice/consent where required; no default external telemetry SDK access to health values.

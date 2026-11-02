# 11. Sequential delivery, test strategy and acceptance gates

## 11.1 Sequence - vertical slices, no endless audits
| Gate | Deliverable | Code and visible acceptance | Depends on |
|---|---|---|---|
| P0 | Evidence baseline | compare existing Flutter screens to companion prototype; Git dirty state; existing tests; current persistence/consent/security; no code lost | current repo |
| P1 | Navigation/profile refactor | existing Home; four tabs; 7-block profile; Ideas/theme global; intro screenshot parity | P0 |
| P2 | Common survey engine | one item/screen, draft, Previous/Next, conditional fields, validation, Review/Edit/Confirm, transaction save | P1 |
| P3 | 28-group monitoring catalogue | versioned catalog + settings + baseline applicability + rules requiring review | P2 |
| P4 | Vertical monitoring slices | weight, BP and glucose first; notes+resource cost; diary trends; exact persisted records after restart | P3 |
| P5 | Cost ledger | GHS/other currency, resource quantities, payer/coverage, no-cost/unknown, double-count prevention, trial use | P4 |
| P6 | Family and facility boundaries | subjects, proxy authorities, facility verification, grants, independent caregiver recordings | P4 & consent model |
| P7 | Share/backup/privacy | group selection, CSV/JSON summary/deID with risk review, consent ledger, encryption and tested recovery | P5/P6 |
| P8 | Discover low-risk studies | conversational 9-step wizard, safe protocols, recording performed/not, outcome, costs, baseline/washout, descriptive charts | P4-P7 |
| P9 | Research analysis | pre-specified Bayesian models, simulation/validation, statistical/ethics sign-off before adaptive or pooled suggestions | P8 |
| P10 | Native release hardening | biometric/vault key gating, iOS and Android device features, store compliance, accessibility, security audit | P1-P9 |

Order is an implementation priority, not permission for real-data testing. If P0 identifies unacceptable data safety in current deployment, real patient use stays gated while synthetic work proceeds.

## 11.2 Test matrix
**Unit:** date/unit conversion, amount precision, catalogue conditional logic, randomized sequence integrity, eligibility, consent scope versioning, key rotation, data minimization, expense allocation, missingness. **Widget:** small screen keyboard/back, 200% text, one-item navigation, review edit and correction; exact four tabs and seven blocks. **Integration:** offline capture/restart, queue idempotency, duplicate event prevention, same observation shown in trial/graph/export, facility token replay/expiry, consent revocation during sync, proxy switching. **Security:** stolen local DB ciphertext, extracted backup offline PIN attack, biometric enrollment/fallback, encryption migration, leaked notification/screenshot/clipboard, cross-subject and cross-tenant negative tests, revoked guardian token, unauthorized export. **Science:** crossovers, carryover, irregular sampling, missing not at random, inadequate period, multiple comparisons, bad model fit/convergence, cost perspective, zero vs unknown expense.

## 11.3 Evidence bundle per code phase
`CHANGELOG`, changed-file list, before/after screenshots, schema migration and downgrade strategy, unit tests, widget/integration tests, `flutter analyze`, appropriate Flutter builds, device smoke check, synthetic fixture, clinical-rule reviewers where applicable, consent/privacy approval if changing flows, explicitly open limitations, commit SHA. Agents must show a *running screen*, not only code. One feature = one demonstrable vertical slice.

## 11.4 Four independent go/no-go gates
1. **Technical:** no known unsafe data loss, crash/leak/security blocker; verified backend/staging/auth as required.
2. **Clinical:** applicable rule ranges, advice and care-plan gates signed by qualified reviewers; medically consequential study restrictions.
3. **Legal and research:** jurisdictional privacy roles, data transfers, deID method, child/guardian protections, controller/processor agreements, ethics/research protocol where applicable.
4. **Publication:** signed Android/iOS release artifacts, security/privacy declarations, permissions and accessible UI, backup/restore, rollback and monitoring plan. App stores approving an app never substitutes for the other gates.

## 11.5 Product quality KPIs
First launch -> Home completion; profile set-up completion per optional module; median question time, missed steps and abandonment, self-monitoring adherence, unknown/missing rate, cost response burden, consent comprehension/revocation success, record duplication rate, accidental cross-subject attempts caught, trial protocol deviations, confidence in research claims, accessibility task success; only measure telemetry through lawful privacy-aware mechanisms.

## 11.6 Scope protections
Do not overwrite old user data, develop in legacy ClinicOS tree, convert synthetic evaluation into clinical production by relabelling, create separate named tracking app, ship broad data-sharing consent, presume child MPI creation, hardcode clinical thresholds from unsourced advice, infer costs from absence, silently enroll in research, enable adaptive trials without research approval or treat "release built" as "clinically approved".

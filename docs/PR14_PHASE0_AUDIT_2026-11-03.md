# PR #14 Phase 0 audit and safe slicing — Issue #16

**Reviewed:** 2026-11-03  
**Parent:** [#15](https://github.com/godsway-sackey/godsway-sackey/issues/15)  
**Source:** [PR #14](https://github.com/godsway-sackey/godsway-sackey/pull/14) at `adcb9fd160b49f8fe7bd7c30ca58f3659989ac19`, compared with `main` at `27ce70a60b75ba6ca05c73a8a2277f652c7d0252`  
**Disposition:** **HOLD PR #14 — do not merge or deploy.** This is a source-and-CI audit, not a completed safety assessment, local Flutter test, or approval for real patient data.

## Inventory of all 29 changed paths

| Slice | Paths | Action |
| --- | --- | --- |
| Shared date formatting and tests | `packages/gs_ui/lib/gs_ui.dart`, `packages/gs_ui/lib/src/gs_date.dart`, `packages/gs_ui/test/gs_date_test.dart` | Isolate in #18, with compatibility tests |
| EMR Patients and DOB | `apps/emr/lib/screens/patients_page.dart`, `apps/emr/test/app_smoke_test.dart`, `apps/emr/test/patient_date_exchange_test.dart` | Split narrow #17 labels/responsiveness from #18 date and form behavior; refactor the mixed test |
| EMR send/receive/backup/restore | `apps/emr/lib/screens/encrypted_export_page.dart`, `apps/emr/lib/screens/import_sync_json_page.dart`, `apps/emr/lib/screens/sync_page.dart`, `apps/emr/lib/screens/settings_page.dart`, `apps/emr/pubspec.yaml` | #20–#22 and #27; do not enable unsafe merge |
| CSV and patient data transforms | `apps/emr/lib/services/export_service.dart` | #23: internal identified CSV vs external de-identified CSV boundaries and disclosure tests |
| Encrypted package and tests | `packages/gs_data_exchange/lib/gs_data_exchange.dart`, `packages/gs_data_exchange/pubspec.yaml`, `packages/gs_data_exchange/test/gs_data_exchange_test.dart` | #21: independent security review, compatibility/tamper tests |
| myHealth selected sharing and labels | `apps/myHealth/lib/src/presentation/myhealth_share_result_screen.dart`, `apps/myHealth/lib/src/presentation/myhealth_home_dashboard.dart`, `apps/myHealth/lib/src/presentation/myhealth_more_screen.dart`, `apps/myHealth/pubspec.yaml`, `apps/myHealth/test/myhealth_vertical_slice_test.dart` | #25–#26 after EMR UI/date slices, independently verify legacy restore and recipient |
| Other apps' date presentation | `apps/church/lib/screens/attendance_page.dart`, `apps/church/lib/screens/finance_page.dart`, `apps/store/lib/screens/finance_page.dart`, `apps/gs-console/lib/screens/approve_renewal_screen.dart` | #19, isolated by application with unchanged storage semantics |
| Guidance and CI | `AGENTS.md`, `apps/emr/AGENTS.md`, `apps/myHealth/AGENTS.md`, `docs/GS_DATE_DATA_MANAGEMENT_STANDARD.md`, `.github/workflows/private-records-exchange.yml` | Keep standards, but adapt gates to each focused PR |

The existing PR includes **35 commits, 29 files, +1,499/−889 lines**. It couples UI strings and date conversions to identity-sensitive encryption, import, data transforms and sharing; it is not a safe single merge unit.

## Reproduced evidence from GitHub Actions (not a local test run)

At the reviewed head, 5 of 7 inspected workflow runs failed:
- EMR validation / EMR matrix: `apps/emr/lib/screens/import_sync_json_page.dart:43` references unavailable `FilePicker.platform`; `apps/emr/test/patient_date_exchange_test.dart:40` reads unavailable `TextFormField.readOnly`. There is also an unused import warning in `encrypted_export_page.dart`.
- Dates/private exchange: shared `gs_ui` and `gs_data_exchange` matrix jobs passed; **EMR and myHealth matrix jobs failed**, so this is **not** an end-to-end pass.
- myHealth grouped-home and app smoke tests: outdated or changed visible string assertions, including `More & Settings`, `My Records`, `Share Bundle Ready`; investigate functional/semantic regressions rather than merely suppressing assertions. A separate test attempted a network call; use mocks rather than real services.
- Portfolio validation: `test/brand_test.dart` fails a touch-target dimension check (expected >=34, actual 26); determine baseline ownership and repair in its own scope.
- Persistent Settings navigation: EMR job failed; other listed app jobs passed.
- Church/Store grouped-home and HealthOS workstation validation passed.
- SonarQube Cloud posted a **failed security quality gate** (security rating C, required A). Detailed finding/severity must be reviewed in SonarQube; no assertion that a particular source line caused it.
- Codex's automated review did **not** complete because the review usage limit was reached. No human/inline PR reviews recorded. Successful isolated jobs are not clinical clearance.

## Safety findings requiring explicit gates

1. **Existing EMR release blocker (pre-dates PR #14):** `EmrStore` holds patient/register/entry data in memory, seeds demo content and stores the administrator PIN in plaintext browser storage (`emr_admin_auth`). Role switching is not authenticated provenance. This blocks production patient use irrespective of encryption added around an export file. See `apps/emr/TECHNICAL_SPEC.md`.
2. **Non-atomic, timestamp-based merge:** `apps/emr/lib/data/emr_store.dart::mergeSyncPayload` iterates and mutates registers, patients, then entries. The new UI preflights some conflicts, but it does not make the merge transactional. Later entries or malformed references can leave partial results; timestamps may overwrite records. The routine also sets `synced=1` for imported records without proof of verified replication. **Do not enable production import/restore** before transactional staging, referential checks, provenance, explicit conflict resolution, recovery tests and accurate delivery status.
3. **Authorisation and recipient trust:** AES-GCM with passphrase and authenticated app/facility header integrity does not establish the exporting actor's role, receiver identity, consent, or recipient device authorisation. The UI shows no sufficient authenticated share permission gate. Facility reference QR is **not** a pairing credential.
4. **Mixed backup formats:** myHealth's existing backup screen still offers a predictable pre-populated passphrase (year-derived), allows four-character choices and accepts **plaintext JSON** through its legacy restore fallback. Keep backward-compatible restore only within a carefully isolated, authenticated migration path with explicit risk warning and user selection. Do not silently remove older encrypted backups; test recovery before changing paths.
5. **Old identified CSV functions remain:** `ExportService.exportMpiCsv`, `exportRegisterLineList`, `exportAllEntriesCsv` still contain patient identifiers/details. Audit all call sites and permissions. The new `exportDeidentifiedLineList` uses sex and age bands and suppresses fewer than five rows, which is **not proof of anonymity**; require disclosure review, injection protection and small-group/rare-combination tests.
6. **Interoperability gap:** a `gs-myhealth` envelope cannot be imported by the EMR importer expecting `gs-emr`; HealthOS has no completed receiver. Never weaken app binding to force compatibility. Versioned, mapped, consent-aware recipient integration belongs to #26.
7. **File/QR/UI evidence gap:** validate browser/native sharing, canceled pickers, export actually saved, oversized/invalid/corrupt files, wrong password/app/facility, accessibility at 320/390/768/1280 and 200% text. Show no bulk record data in QR or clipboard. Do not report a file as delivered/synced after invoking an OS share sheet.
8. **Existing open PRs:** [#12](https://github.com/godsway-sackey/godsway-sackey/pull/12) modifies HealthOS offline onboarding; [#13](https://github.com/godsway-sackey/godsway-sackey/pull/13) is draft fail-closed licensing but blocked by signed-entitlement redemption. Keep both isolated from #14. Native LAN and GS Console licensing retain separate security/multi-device gates.

## Proposed small PR order

1. **#16 documentation-only audit (this PR):** establish recorded blockers and gates. No functional change, no deployment, no merge of #14. Retain its branch and all commits.
2. **#17 EMR mobile labels:** cherry-pick/reapply only user-visible Patients title, short hint, responsive action/semantics and 320/390/768/1280 widget tests on a new branch from the verified `main`. Keep any unrelated date imports out until #18. Extend to other apps in separate reviewed slices as needed.
3. **#18 DOB and age:** introduce date helper and registration form with tests for leap day, future invalid, birthday boundary, zero/120 years, unknown DOB, legacy estimated age, ISO persistence and reloading. Avoid fake dates.
4. **#19 portfolio date presentation:** independent per-app changes with correct storage conversion and formats.
5. **#20 choice UI**, **#21 envelope**, **#22 import/restore hardening**, **#23 external CSV**, **#24 QR/pairing boundaries**: separate PRs; source security/role/data-integrity review before exposure.
6. **#25–#26 myHealth and HealthOS interoperability**, **#27 optional cloud contact**, then separately scoped HealthOS LAN (#28–#30) and licensing (#31–#33).
7. **#34 release QA** only after all relevant gates, real-device verification and explicit Cloudflare deployment approval.

For the follow-up PRs use `main` as the branch base and deliberately port only the relevant verified hunks from #14. **Do not force-push, delete or auto-merge the original branch.**

## Merge/rollback and validation contract

- Before a code-changing PR: inspect baseline and dependency changes; use a branch and synthetic-only fixtures; record current persistent schema/legacy identifiers, migration/version path and a reproducible existing-data snapshot. Never claim a backup exists until an actual restore is tested.
- Require `flutter pub get`, `flutter analyze`, targeted and affected-app `flutter test`, `flutter build web --release`; include native build and file/share testing where applicable. Matrix CI is supplementary to **local testing** and manual phone screenshots; neither has been performed in this audit environment.
- Data transforms/migrations require round-trip, backward compatibility, failure-injection and rollback tests (fresh + existing store, duplicate/conflicting records, interrupted write, corrupt file). Preserve old records, IDs, and ability to recover.
- No production or personal patient data in tests, fixtures, screenshots or logs. Treat existing EMR as **synthetic preview only** until durable storage, secure authentication/role enforcement and transaction-safe merge are verified.
- Review individually; merge only after explicit acceptance and passing checks. A merge is **not** a Cloudflare deployment. Promotion requires separate deliberate approval, independently verified backup/rollback and smoke tests.
- This audit does not certify no PHI exists in historical commits; a repository-wide secret/fixture scan remains a separate necessary verification.

## Issue #16 remaining verification

- [x] Review inventory, source compatibility, open PR interactions and existing reported CI failures.
- [x] Document plaintext/PIN, permissions, unsafe merge, format and share/restore boundaries.
- [x] Record narrow follow-up PR plan and independent release gates.
- [ ] Run local Flutter baseline and compare failures on `main` against #14 (not possible in this review environment).
- [ ] Perform actual data migration/restore, security, narrow-screen and device tests.
- [ ] Confirm production-style backup rollback using synthetic fixtures on a fresh device, and obtain human review before #16 closure.

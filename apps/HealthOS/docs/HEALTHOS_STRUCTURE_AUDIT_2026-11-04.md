# HealthOS source / branch reconciliation audit — 04 November 2026

> Source inspection only, not a Flutter analyzer run. No deletions and no
> production deployment authorized. Local branch
> `chore/repo-branch-cleanup-20261104` was **not found on GitHub** at the time
> of this audit; its actual file changes must be compared locally.

## 1. Actual entry path and size

```
apps/HealthOS/lib/main.dart
  -> src/app.dart                        # live routing, identity/session
  -> src/core/data/health_centre_local_store.dart  # live clinical store
  -> src/features/...                   # active clinical screens/domains
  -> src/modules/onboarding/src/presentation/first_launch_screen.dart
  -> src/features/auth/presentation/local_*.dart
```

Current source branch `feat/healthos-offline-first-entry-20261104`
contains **370 files under lib/** (~5.41 MB text). `main` contains
367 (~5.36 MB). Git tree blob-SHA comparison found **zero exact duplicate
files**. There are **28 repeated basenames**, but this is not a measure of
dead code: several are deliberately different DTOs and source formats.

The 13 short `lib/gs_*.dart` files are **public export facades**, each a
one-line export of an internal module; they are *not* thirteen apps. There
is commonly a second tiny export inside `src/modules/<name>/gs_*.dart`.
Do not delete facades before first rewriting all imports and external tests.

## 2. Overlaps requiring deliberate source-of-truth decisions

| Area | Observed competing code | Current disposition |
|---|---|---|
| Local identity | `src/core/domain/worker.dart` (`Worker.pinHash` with salted PBKDF2), versus `src/modules/onboarding/src/models/staff_member.dart` (`StaffMember.pin`) | **P0 security:** one canonical worker credential store; no plaintext PIN serialization |
| Legacy enrollment | `OnboardingService` staff membership requests, invitations, offline HMAC file and cloud sync; versus new signed offline staff file and local worker enrollment | **P0 security:** older StaffMember/transfer flows must not be allowed to bypass signed access and local PIN |
| Facility | `src/core/domain/facility.dart` (clinical persistence), `src/modules/core/src/models/facility.dart` (`FacilityProfile` type/capability DTO), `src/modules/facility_domain/src/facility.dart` (registry status), `OnboardingFacility` (directory + optional cloud/hub) | Different concerns, overlapping fields. Keep converters at boundaries; canonical clinical facility ID and isolation |
| Patient / encounter / referral | `features/patients/domain/Patient` vs `modules/core/models/PatientRecord`; `features/opd/domain/Encounter` vs `modules/core/models/EncounterRecord`; referral domain vs `ReferralRecord` | Full operational records vs exchange or repository DTOs. Do not delete until mapping and round-trip tests |
| Dashboards | `features/dashboard/presentation/dashboard_screen.dart` (used by `src/app.dart`) vs `presentation/screens/dashboard_screen.dart` (legacy `healthCentreModules` registry) | Candidate to retire legacy dashboard/services scaffolding after testing imports and examples |
| Auth UI | `local_facility_setup_page.dart`, `local_admin_login_page.dart`, `local_admin_home.dart`, `offline_staff_import_page.dart`, `offline_staff_provision_page.dart`; also `features/auth/presentation/login_screen.dart`, `modules/client_portal/main.dart` and old onboarding wizard/join screen | New offline flow canonical; explicitly isolate optional online client portal and old tests before deleting |
| Theme | `src/theme/gs_brand*.dart` used by `ThemeController` and active UI vs `modules/ui/src/theme/gs_brand*.dart` with `HealthOSBrandExtension`, plus spacing/typography variants | Both actually referenced. Build a compatibility adapter before converging on existing green/teal palette; keep user-saved theme |
| Data store | `HealthCentreLocalStore` (live local records) vs `MemoryHealthRepository` (evaluation) and `EncryptedClinicalRepository` (direct usage mostly tests) | Not interchangeable; do not remove persistence or encryption abstractions until caller and data-migration tests |
| Reports | `features/registers_reports/domain/reports.dart` vs `modules/reporting_engine`, `modules/rch/src/form_a_engine.dart` and source catalogs | Split data provenance/aggregation/rendering carefully; never fabricate missing breakdowns or lose Form A source semantics |
| Placeholder modules | `features/{opd,maternal_child,reports,...}/module.dart` contain `implementationStatus = 'not_ported'`, despite active feature screens elsewhere | Candidate stale metadata; audit all navigation before removal |
| Legacy admin UX | `src/features/auth/presentation/local_admin_home.dart` now renders grouped **HealthOS Overview**. The earlier welcome/single-site landing was removed from this presentation on the integration branch | Preserve Screen 2; do not resurrect Screen 1 from stale onboarding branches |

## 3. High-priority security and correctness gates

1. **Plaintext PIN exposure:** `StaffMember.toJson()` includes
   `'pin': pin`. `OnboardingService` persists staff JSON through
   `SharedPreferences` under `healthos_facility_staff`, compares
   `s.pin == trimmedPin`, and may also serialize active staff objects.
   Do not assume this is protected by the newer `Worker.hashPin` model.
   Plan a backwards-compatible migration, test no loss of live accounts,
   and prevent reintroducing it from old branches.
2. **Untrusted legacy transfer:** `OfflineDeviceTransferToken` validates
   an HMAC using key material contained in the same token.
   Its v1 signature does **not independently authenticate issuer role**.
   `OnboardingService.ensureOfflineToken` also uses a `000000` fallback
   when no PIN/cloud password is available. Disable such legacy
   enrollment as a source of staff permissions; migrate to independently
   verified Ed25519 staff-only packages after successful tests.
3. **False LAN status:** `OnboardingFacility.displayHubAddress` falls back
   to `http://192.168.1.10:8443`; pairing code is deterministically
   calculated from facility ID. Neither proves a real authenticated LAN
   node or safe multi-device clinical synchronization. No demo-only fake
   status allowed in release.
4. **Runtime state duplication:** `OnboardingService` stores its own
   facility/staff/session data while `HealthCentreLocalStore` maintains
   another facility/worker/session representation. Identify one
   authoritative authenticated worker and facility ID and explicitly
   translate any retained nonclinical setup fields.
5. **Source provenance:** preserve clinical Form A, ANC, FP and source
   register tests, including nonfabrication guards and synthetic sequence
   integrity.
6. **Offline access v3 branch is in development:** the Ed25519/AES-GCM
   service, full-page administrator issuance and import UI have been
   committed but **not yet validated by local Flutter analyzer/tests or
   two-device manual verification**. It is not a production-ready release
   at audit time.

## 4. Current HealthOS branch graph (relative to portfolio consolidation)

- `integration/healthos-current-admin-overview-20261104`: **fully
  ancestral** to `integration/portfolio-consolidated-20261104`.
  No additional commits to merge.
- `perf/healthos-fast-first-screen-20261104` and
  `fix/healthos-local-qa-failures-20261104`: also **ancestral** to
  portfolio consolidated.
- `feat/healthos-offline-first-entry-20261104`: **diverged** from
  portfolio consolidated; has new offline-auth commits and needs a reviewed
  integration and tests before merging.
- `fix/healthos-report-no-fabricated-indicators-20261104`: still
  **diverged**, containing report HTML/provenance changes and tests not
  in consolidated branch. Review independently.
- `preview-healthos-overview-20261104`: separate preview deployment
  helper; keep production branch unchanged.
- Old `feature/healthos-simple-local-onboarding-20261103`,
  `fix/healthos-local-station-login-route-20261103`,
  `ui/healthos-unified-workstations-20261103`, and
  `security/healthos-reject-unsigned-activation-20261103`:
  heavily diverged and stale. Review relevant deltas selectively, **never
  mass merge legacy UI or GitHub Actions files**.
- `safety/healthos-checkpoint-82ae793-20261104`: preserve safety history.
- `chore/repo-branch-cleanup-20261104`: not found remotely. Audit it on
  the Mac before deciding which branch changes are already integrated.

## 5. Minimal target architecture — refactor, do not rewrite

```text
lib/
  main.dart                   # single supported app entry
  gs_*.dart                   # temporary public API facades
  src/
    app.dart                  # app shell + state-based routing only
    core/
      domain/                 # canonical clinical patient/facility/worker
      data/                   # one live clinical store + migrations
      security/               # PIN, signed offline access, facility isolation
    features/
      auth/                   # offline setup, PIN, staff import/issue, admin
      patients/ opd/ diagnostics/ maternal/ child_health/
      family_planning/ finance/ stores/ registers_reports/ ...
    modules/
      rch/ reporting_engine/  # domain engines only, not another app shell
      onboarding/             # retained setup metadata behind adapters
      ui/                     # existing components until theme convergence
      client_portal/          # isolate optional online portal or retire later
    shared/
      widgets/ theme/         # converge gradually; no theme regressions
```

## 6. Safe migration order

1. Freeze the accepted **HealthOS Overview** and green/teal offline UI,
   preserve patient data and facility access.
2. Finish/test v3 signed staff enrollment and **admin-device recovery**,
   including expiration, tamper, role escalation, wrong PIN/code,
   duplicate/cross-facility, restart, and import on another device.
3. Consolidate the two staff stores and remove plaintext PIN persistence
   with a tested migration. Inventory existing records before modifying.
4. Move legacy account/portal/old dashboard into explicit opt-in
   compatibility scopes, then remove unused paths only after references,
   tests and analyzer are green.
5. Unify theme tokens without changing appearance; replace duplicate
   facilities/patients/encounters only through explicit adapter contracts.
6. Consolidate reports at the provenance/aggregation/rendering seams;
   run full tests and compare statutory output.
7. Run Flutter analysis, the entire test suite and release web build **from
   VS Code**, not GitHub Actions. Preview deploy only after review; no
   production deployment from an unverified branch.

## 7. Local audit commands for the owner

```bash
cd /Users/gee/Projects/godsway-sackey
git status -sb
git branch -vv
git worktree list
git fetch origin --prune
git show-ref --verify refs/heads/chore/repo-branch-cleanup-20261104
git log -8 --oneline chore/repo-branch-cleanup-20261104
git diff --name-status origin/integration/portfolio-consolidated-20261104...chore/repo-branch-cleanup-20261104
```

Triple-dot `diff` compares against the merge base; it does not mean
the branch is safe to merge. Never automatically delete all branches, reset
a local worktree or overwrite clinical storage. Do not create GitHub Actions
or auto-deploy workflows.

# HealthOS unified access / facility administration

## Scope and safety

This implementation changes **HealthOS only** plus an optional, backward-
compatible display extension in `packages/gs_admin`. The separate
`apps/emr` application must remain **unchanged**. No cloud or production
deployment is authorized by this branch.

Use HealthOS's existing `Worker`, facility and `HealthCentreLocalStore`
repositories as the only operational source of truth. Do not introduce another
`GsAuthService`, portal-admin account or clinical database.

## Natural workflow

1. **Unenrolled device**: Set up a facility → create local administrator with
   the green on-screen PIN keypad → register the first clinical facility,
   including region, district, subdistrict, community and optional landmark.
   No internet account is required.
2. **Returning device**: username + six-digit on-screen PIN. Re-authentication
   uses the existing salted PBKDF2 hash and active worker repository.
3. **Clinical worker**: enters Clinical directly. No Administration action is
   displayed for staff without administrator RBAC.
4. **Administrator with clinical access**: enters Clinical after the facility
   exists. Administration is an in-app module accessible through the existing
   top-right/rail admin action, without another login. Initial admin with no
   facility enters Administration first.
5. **Administrator without clinical scope**: enters Administration and cannot
   open Clinical.
6. **Settings**: one shared access/profile/user-settings hub is invoked from
   Clinical or Administration. The original Data Management, Training, EPI,
   lab tariffs, FP tariffs and seed-commodities interfaces remain linked,
   using their existing HealthOS local-store methods.
7. **User management**: adding a routine non-admin account uses the already
   verified administrator session. Privilege changes, account enable/disable
   and PIN resets require re-entering the current administrator PIN. Existing
   active administrator cannot disable/demote themselves or the sole admin.
8. **Staff login**: a staff member created for this device signs out and logs
   in with their own username/local PIN, entering the Clinical workspace.
   Staff have no Administration access unless role and scope authorize it.
9. **New staff device**: secure import remains **disabled** pending complete
   independent Ed25519 issuer verification, encrypted-file transfer tests and
   cross-device migration validation. Old unsigned `.json` or self-contained
   HMAC tokens must NOT grant roles. This branch does not assert cross-device
   staff enrollment is complete.

## Facility scope

- The **first** registered site uses the canonical persisted Facility ID and
  clinical repository.
- Its profile can be edited (name, ownership, type, regional hierarchy,
  community and landmark) **without changing its ID** or reinitializing the
  patient/staff repository.
- Additional sites can be added and edited as **directory metadata only**.
  They are clearly labeled, cannot open Clinical, and cannot share primary
  clinical records.
- True multiple active clinical facilities require one independently isolated
  store/encryption namespace and verified worker assignment per facility,
  followed by migration and negative cross-tenant tests. Do not shortcut this
  boundary by switching `facilityId` in one clinical store.
- An unreadable saved directory is left untouched. Recover from a verified
  backup before attempting changes.

## Local verification from VS Code

```bash
cd /Users/gee/Projects/godsway-healthos-final
git status -sb                        # must be clean
git fetch origin --prune
git merge --no-ff --no-commit origin/feat/healthos-unified-shell-facilities-20261104
git diff --cached --check

cd packages/gs_admin
flutter pub get
flutter test test/gs_access_settings_screen_test.dart

cd ../../apps/HealthOS
flutter pub get
dart format lib/src/app.dart \
  lib/src/core/domain/facility.dart lib/src/core/domain/worker.dart \
  lib/src/features/auth/presentation \
  lib/src/features/settings/presentation/settings_screen.dart \
  lib/src/modules/onboarding/src/presentation/first_launch_screen.dart \
  test/first_launch_screen_test.dart \
  test/healthos_unified_shell_test.dart \
  test/navigation_simplification_test.dart
flutter analyze
flutter test test/healthos_unified_shell_test.dart
flutter test test/first_launch_screen_test.dart
flutter test test/navigation_simplification_test.dart
flutter test test/settings_collapsible_admin_test.dart
flutter test
flutter run -d chrome
```

Manually inspect 320px/390px/mobile and desktop: initial setup PIN →
facility form → edit community/landmark → EPI/lab/FP/commodity pages →
Administration ↔ Clinical without logout → shared Settings → create nurse →
logout → nurse PIN → clinical-only Settings → wrong PIN and denied
administrator access → directory second site cannot open clinic.

This is **source committed for local QA**, not a claim that analyzer/tests or
two-device signed-file import have passed. Do not merge/deploy to production
until tests, clinical isolation, and recovery checks pass. GitHub Actions are
not required.

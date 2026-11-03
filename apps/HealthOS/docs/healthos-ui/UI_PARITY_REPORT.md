# Maternal workflow consolidation parity report — 2026-10-26

## Result

The maternal dossier now has one route per clinical service:

- ANC booking or next ANC contact
- Labor and delivery
- Mother PNC
- Newborn PNC

The competing `8-Stage ANC Record Book` and `Open complete MCH record book` actions are absent.

## Field transfer in this slice

The existing delivery form now captures and persists discharge pulse, fundal height, lochia colour and odour, incision/perineum condition, and next-visit date. Newborn PNC now persists cord care and birth-immunisation status.

## Verification

- `flutter analyze`: passed.
- `flutter test`: 218 tests passed.
- Automated coverage includes the consolidated dossier route and maternal domain persistence. Manual phone/tablet visual verification remains required before release.

## Rollback

Revert the maternal-workflow consolidation commit to restore the previous record-book launch routes. No storage migration was performed.

## Workstation layout parity — 2026-11-03 (review branch)

| Area | Pre-change presentation | Proposed presentation | Data/route safeguard |
|---|---|---|---|
| Clinical home | Six individually styled metric tiles, large facility card | Six concise grouped rows, four circular shortcuts | Same repository counts and licensed workspace navigation |
| Facility administration | Seven horizontal phone chips / tall wide rail | Phone grouped menu with focused section and back / desktop section sidebar | Existing seven forms, permission checks and embedded mode |
| Admin portal overview | Colourful metric grid with unverifiable staff/device/module values | Genuine registered-facility count, navigable management rows, circular actions | No invented totals, same portal/session routes |
| Mobile navigation | Flat clinical and administration bars | Rounded labelled navigation surfaces | Clinical sign-out, settings, dual palette, admin navigation retained |

**Verification evidence:** the HealthOS-specific CI run for commit `652682b4` passed analysis (allowing the existing `dart:html` deprecation info) and all seven targeted tests after the Settings test was aligned to the current route hierarchy. Later CI on the review branch also passed production first-launch smoke: **8/8 selected tests** with Dart analysis passing under `--no-fatal-infos` (existing `dart:html` deprecation notice retained). The previously existing `test/navigation_simplification_test.dart` fixture cannot reach the clinical station because it assumes a retired offline PIN entry path; it is still in the repository and must be rewritten against the current authenticated fixture, **not** silently counted as passing.

**Remaining gates:** no before/after screenshots or physical browser/device visual audit yet, no full HealthOS suite, no clinical reviewer sign-off. Do not declare HealthOS clinically ready or deploy this review slice on the basis of targeted widget tests.

# Maternal workflow consolidation audit — 2026-10-26

## Evidence

- User-supplied maternal dossier screenshot: the same pregnancy exposed `Offer ANC Contact`, `8-Stage ANC Record Book`, and `Open complete MCH record book` as competing entry routes.
- Source inspection: `maternal_workspace_screen.dart` had two record-book actions on the dossier, a booking-form launcher, a consultation launcher, and an automatic post-booking record-book route.

## Finding

The duplicate record-book routes created uncertainty about which form was authoritative. The operational ANC, delivery, mother PNC, and newborn PNC forms already own the saved `PregnancyRecord`, `AncVisit`, `DeliveryRecord`, and `PncVisit` events that feed registers and reports.

## Clinical invariants retained

- Patient, pregnancy, worker, facility, offline persistence, and report-linked event models remain unchanged.
- No clinical default values or requiredness were added.
- The source record-book assets remain in the repository as a migration/reference source; they are no longer a reachable clinical-entry route.

## Workstation presentation audit — 2026-11-03

### Source inspected

- `lib/src/modules/client_portal/main.dart`: administration portal overview, four destinations, local portal theme.
- `lib/src/modules/onboarding/src/presentation/admin/facility_admin_workspace.dart`: seven-section facility governance navigation and embedded/focused modes.
- `lib/src/features/dashboard/presentation/dashboard_screen.dart`: clinical dashboard data-source and card layout.
- `lib/src/shared/widgets/responsive_scaffold.dart`: five clinical mobile destinations, three wide-rail destinations, palette switch, sign-out and admin access actions.
- `lib/src/theme/gs_brand.dart` and `lib/src/theme/theme_controller.dart`: persisted Godsway/CHPS Teal palette switch.

### Findings and remedy

1. Clinical home used six separate, large metric cards and a promotional-style facility panel. Replaced with six succinct repository-derived rows and four labelled circular shortcuts.
2. Administration overview showed an unverified staff count (`1+`), a nonnumeric device state (`Offline ready`), and an unvalidated number of available modules. Removed these misleading status metrics from the overview in favour of navigable areas and an actual facility count.
3. Facility administration required horizontal scrolling across seven selection chips on phones. Replaced with a grouped mobile menu and bounded wide sidebar, retaining all section implementations and focused embedding behavior.
4. Admin and clinical mobile navigation appeared as wide material bars. Applied a restrained rounded container while preserving existing destinations and actual logout/permission callbacks.
5. Reuse was weak: this slice adds theme-aware workstation grouping components, technical specification and regression tests.

### Constraints and verification

The separate admin portal uses an existing local MaterialApp and teal accent, whereas the clinical shell uses persisted Orange/CHPS Teal themes. This change harmonises hierarchy and components without migrating the auth/theme foundation. Do not infer security or clinical readiness from this audit.

Automated checks, viewport screenshots, physical device review, both-theme contrast verification, complete clinical workflow regression and release approval must be recorded in the PR. Screenshots have not been fabricated.

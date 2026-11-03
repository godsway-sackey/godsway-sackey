# HealthOS workstation UI/UX technical specification — 2026-11-03

**Status:** Implemented as a bounded visual/navigation slice on the review branch; **not production-ready** until CI, responsive testing and clinical review complete.
**Source of visual direction:** the merged GS EMR grouped-home interface and the user's two WhatsApp screenshots for spacing, white rounded groups, quiet monochrome icons, circular action shortcuts and a rounded mobile navigation surface.
**Applies to:** HealthOS administration portal, the authorised facility administration screen, and the clinical workstation home/shell. It is a *presentation contract*, not a rewrite of care workflows.

## 1. Core interaction model

- **Clarity before density:** show one concise page title, context (facility/workstation), a list of navigable activity/management rows, then a maximum of four primary quick-action shortcuts.
- **Grouped rows:** white or current-theme surface; 26 logical px container corner radius; row minimum height 68 px; 25 px outlined icon, primary label, optional real value/status, chevron for navigation. Thin inset separators, no shadow-heavy metric tiles.
- **Quick actions:** four circular 56 px icon wells with 27 px outlined icons and short text labels underneath; wrap to two columns below 280 px available width. Use existing real routes, not unimplemented placeholders.
- **Canvas:** use the active theme's canvas and surface colours; maintain neutral and quiet visual hierarchy. Icons default to the current palette's readable ink; reserve brand accent for selection/focus/actions instead of painting every tile.
- **Truthful metrics:** display counts obtained from the current repository. Do not infer staff totals, online state, accreditation, or compliance from a facility existing in local storage.
- **Forms:** preserve dedicated routed pages; all requiredness, units, source-linked clinical values, submissions and audits remain unchanged. Never restyle a report's statutory print/export structure as a dashboard.

## 2. Workstation information architecture

### Administration portal

- Four existing main destinations: **Overview, Facilities, Analytics, Settings**. Keep their permission and data boundaries unchanged.
- Overview rows: Registered Facilities (actual count), Staff & Access (routes to facilities), Workstations (routes to facilities), Administration Settings.
- Four circular shortcuts: Facilities, Add facility, Analytics, Clinical (only where facility access exists; otherwise Settings).
- Retain actual recent activities, facility forms and all nested controls.
- Mobile navigation takes the rounded pill treatment; desktop retains a clearly labelled rail.

### Facility administration

- Seven established sections retained: Facility Profile, Staff & Accounts, Roles & Access, Services & Capabilities, NHIS Configuration, Software Licensing, Audit History.
- At phone width, start with a grouped menu; a selection opens a **full-page section** with a back-to-sections control, replacing the horizontal seven-chip strip.
- At tablet/desktop width, use a bounded grouped sidebar beside the existing section content. Do not introduce modal forms or silently change any permissions.
- When embedded in Settings or `showNavigation=false`, retain established focused-section behavior.

### Clinical workstation

- Preserve existing **Home, Patients, Services, Settings, Sign out** on mobile. Sign out is a distinct session action, not a destination view.
- Preserve the established three-destination desktop rail with trailing Settings and Sign out actions. Clinical workflows behind Services retain their existing routing.
- Clinical home shows six repository-based values: Enrolled Clients, OPD Encounters, Diagnostics, Maternity Deliveries, Stock Items, NHIS Claim Drafts.
- Quick actions: Patients, OPD, Services, Reports. Each invokes the existing role/licence-aware navigation; never bypass authorisation to satisfy visual fidelity.

## 3. Dual-theme rule

The existing `ThemeController` persists `GSBrandMode.godsway` (Orange) or `GSBrandMode.sackey` (CHPS Teal). These are source identifiers, not permission to rename or overwrite stored preferences. Use the active `GSBrandExtension` to paint common clinical surfaces; preserve palette toggle and persistence. The administrative portal currently owns a separate local MaterialApp and teal accent; unify layout language, **not** its authentication/theme policy, in this slice.

## 4. Code owners and boundaries

| File | Responsibility |
|---|---|
| `lib/src/shared/widgets/workstation_ui.dart` | Grouped rows, headings, circular actions; no record state |
| `lib/src/features/dashboard/presentation/dashboard_screen.dart` | Clinical task-first home with actual counts |
| `lib/src/shared/widgets/responsive_scaffold.dart` | Clinical responsive navigation, session/admin actions |
| `lib/src/modules/client_portal/main.dart` | Administrative portal overview and its existing navigation |
| `lib/src/modules/onboarding/src/presentation/admin/facility_admin_workspace.dart` | Authorised facility administration section navigation |

Do not refactor maternal, laboratory, OPD, diagnosis, reports or storage as part of this UI slice. Preserve training/release gating and existing tests. Before expanding this visual system to Church, Store, Wealth, Extract and QualiCode, inspect each app's actual routes and permissions, adapt shared tokens without copying clinical terms, and produce independent test evidence.

## 5. Required verification and release gate

1. `flutter pub get`, `flutter analyze`, targeted widget tests, and selected app smoke tests.
2. Verify synthetic-data navigation at phone 320–390, tablet 768 and desktop 1280 widths, plus 1.0x/1.3x/2.0x text scaling.
3. Confirm both palettes, focus states, keyboard access, no horizontal overflow, readable grouped rows and tap targets at least 44 px.
4. Check admin-only actions remain restricted, clinical patient/encounter context is preserved, logout still clears the session, and existing storage values are not reset.
5. Compare before/after screenshots with the EMR reference on physical/browser devices before merging to production; record all failures, workarounds and sign-off.
6. CI success alone is **not** a clinical deployment approval. Stop if permissions, clinical validation, printed reports, offline storage or export behavior regresses.

## 6. Rollback

The changes are isolated to UI files and documentation in a dedicated GitHub pull request. Revert that PR's merge commit to restore the previous UI; never reset, purge or migrate patient records as a UI rollback.

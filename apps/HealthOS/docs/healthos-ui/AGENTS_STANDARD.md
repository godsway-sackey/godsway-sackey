<!-- HEALTHOS-DUAL-THEME-V1.1:START -->
> **MANDATORY v1.1 CORRECTION — dual theme precedence.** Preserve **both** the myHealth Orange theme and the **existing CHPS Teal** theme. The UI/form interaction design is shared but the **selected palette must control every colour-dependent widget**. The CHPS palette switch, its semantics and existing preference/default behaviour are protected. Do **not** remove Teal, hard-code Orange, invent Teal hex values, equate Teal with the legacy Sackey mode or overwrite theme controllers. The full requirements in `docs/healthos-ui/THEME_POLICY.md` **supersede contradictory v1.0 statements** (including “do not invent a second theme”, “sole canonical palette”, and “orange primary action” wording). Audit exact current themes before changing source. All clinical, security, reporting and accessibility invariants remain mandatory.
<!-- HEALTHOS-DUAL-THEME-V1.1:END -->

# HealthOS — Mandatory Cross-App Agent Instructions (UI/UX v1)

**Authority:** applies to any AI coding agent working on a HealthOS application's UI. Read this file **before edits**, plus the app's root `AGENTS.md` if present and the specification files installed at `docs/healthos-ui/`. If rules conflict, report the conflict; never silently relax a clinical or security protection to satisfy a visual target.

## 0. Non-negotiable workflow

1. Inspect `git status --short`, branch, root-level instructions, current routes/modules, framework and existing architecture. Never overwrite unrelated work or assume a directory name.
2. Inventory screens, fields, data provenance, validation, navigation, permissions, offline/storage and reporting before refactoring; create a before/after parity matrix.
3. Use **myHealth's Godsway appearance** as the canonical reference and the versioned tokens/docs in this package. Do not independently invent a second theme, palettes, spacing scale or button system.
4. Change **presentation incrementally**, preserving business logic and state boundaries. No broad rewrite, no framework migration, no new component library/package dependency unless justified and approved.
5. Break work into auditable screen-sized PRs/commits. Test a representative flow before expanding to other modules; update tests alongside changes.
6. Compare responsive screenshots on phone and tablet/desktop where relevant. Report deviations, reasons and any missing source files.
7. Deliver factual evidence: changed paths, screenshots, tests run with exit status, issues remaining. Never claim an unrun test or platform build passed.

## 1. Canonical visual language

- Official baseline: light background `#F9FAFB`; white surface `#FFFFFF`; ink `#111827`; accent international orange `#F4511E`; subtle stroke `#D1D5DB`.
- Utility blue `#326B8C` and highlight gold `#E09F3E` originate from the myHealth source and are **semantic accents**, not competing brand palettes. Use error/success/warning colours only for correctly labelled states.
- IBM Plex Sans is specified in source, with system fallbacks. **Do not assert the custom font is installed** until registered and visually verified.
- Preserve source spacing scale (4/8/12/16/20/24/32/40/48), mobile horizontal content padding 22, 44 minimum touch target (48 preferred), 52 reference field height, 56 primary action height.
- Distinguish theme radii (card 4, button 2) from screenshots' **screen-level** form intro (14) and save/cancel action (12) overrides. Do not globally round all cards or globally make them square.
- Avoid opaque full-bleed colour panels, heavy shadows, giant hero banners and unnecessary gradients. Use meaningful surface grouping, generous but not wasteful spacing and clear borders.

## 2. Shared UI patterns — required

- Top bar: app/screen title, contextual back action, essential actions only; consistent typography and spacing.
- Dashboard: readable identity/context header, high-priority alerts, summary cards, task quick actions, clear empty states; do not report fake integrations as Connected.
- Data-entry screen: short informative icon panel **when helpful**; external labels above input; required/optional clearly marked; appropriate keyboard, units, hints, validation; 1-column on phone; primary full-width orange save/continue action and accessible secondary action when relevant.
- Dropdowns: readable labels, constrained/scrollable long option lists, canonical value IDs stored separately from display labels; avoid overflow. Use search/autocomplete for long clinical terminology sets.
- Forms must support partial-save/drafts where the clinical workflow requires it, loss prevention on navigation, loading and success/error states, and focus/scroll to first invalid field.
- Bottom navigation for a small number of stable phone destinations, drawer/rail/sidebar for more complex role-based workspaces; do not force myHealth's four-tab patient navigation onto CHPS or Health Centre.
- Preserve screen reader semantics, text scaling, safe areas, keyboard avoidance, focus visibility, adequate contrast and tap targets.

## 3. Clinical and data invariants — stronger than visual parity

- NO changes to clinical field meaning, requiredness, value ranges, code sets, indicator definitions, patient identity/matching, referrals, prescriptions, facility permissions, consent, storage, backups, audit trail, integrations, source-event structures, export or reporting without explicit scope and safety review.
- NO fabricated diagnoses, risk scores or clinical recommendations. Label advice accurately and keep clinically validated decision support behind its approved rules.
- Preserve DHIMS2/health-service forms and metadata, register-to-report traceability, facility capability rules, event timestamps, stable identifiers, provenance and history.
- Never insert realistic patient information into documentation, tests or screenshot artefacts. Do not use a demo default of systolic 120/diastolic 80 in a live clinical intake form: myHealth does this for check-ins but clinical apps must initialise new patient measurements as blank unless their current validated workflow explicitly says otherwise.
- Offline-first behaviour remains operational: no forced network dependence for offline capture, no loss of drafts on app restart, no silent overwrite, no destructive migrations.
- If a UI action has no implemented backend, disable/label it truthfully; do not create decorative dead-end controls or claim a connection is active.

## 4. Architecture and dependency control

- **First determine the existing framework.** For Flutter consume `packages/healthos_ui` optionally via a verified local path; for web/native UI apply tokens and patterns without framework conversion.
- Reuse current navigation, forms, model and service layers; isolate UI adaptation in components and theme adapters.
- No React or heavy UI framework added to simple HTML/CSS/TS/JS projects; no unnecessary third-party packages added to Flutter projects.
- Do not copy myHealth's patient-facing auth, data leasing, research opt-ins or share-token implementation into clinical apps. These are *application features*, not shared UI primitives.
- Never replace existing `AGENTS.md` or instruction files automatically without reviewing and backing them up.

## 5. Mandatory quality gate

Read and complete `docs/healthos-ui/ACCEPTANCE_CHECKLIST.md`. Run framework-appropriate lint/analyze/tests/build and real device/emulator visual checks. Test narrow/normal/wide screens, keyboard-open forms, long labels, at least 1.3x text scaling and missing/offline/error states. Verify at least one complete create/edit/save/reopen/report workflow per migrated module with synthetic data. Stop a rollout if an invariant regresses.

## 6. Deliverables per work order

Produce `UI_AUDIT.md` (inventory and gaps), `UI_MIGRATION_PLAN.md` (file-level changes and untouched areas), a screen-by-screen implementation, `UI_PARITY_REPORT.md` (evidence, screenshots, differences) and a test summary. **Do not mark ready solely from screenshots or widget compilation.**

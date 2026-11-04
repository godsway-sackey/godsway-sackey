# HealthOS — Project Agent Rules

## 2026-11-04 — CURRENT HealthOS baseline (supersedes outdated portal-first examples)

**Do not revert the merged and tested workflow.** The administrator-first routing from PR #48 and the six reporting fields from PR #49 are the current baseline. Older branch `chore/local-smartsusu-wealth-assets` commit `82ae793` was made against an obsolete portal-first source tree: its HealthOS `client_portal/main.dart` and `first_launch_screen_test.dart` must **not be copied or merged wholesale**. Only review portable non-regressive changes line by line.

- Initial local setup: administrator **name + username + new salted PBKDF2 PIN**, then verified access directly to **HealthOS Administration**, **not** the web account portal, forced facility registration, or an extra sign-in prompt. Returning administrators unlock with Username + PIN and return to Administration.
- `HealthOsLocalAdminHome` is the single local facility management surface. Choose single/multiple sites there, add/report **Facility name, Type, Ownership, Region, District, Sub-district**. Secondary sites are directory entries only until isolated clinical nodes exist.
- The older `ClientPortalApp` is optional remote-account work, loaded by explicit user action; do not make it the entry/default administration screen or restore duplicate `Quick Actions` rows already represented by navigation.
- The browser bridge uses `package:web` and `dart:js_interop`; never restore deprecated `dart:html` in `browser_web.dart` or `dart.library.html` conditional exports.
- Never create an administrator from browser cache, a forged token, a plaintext/sample PIN (including `000000`), or bypass licence / patient access.
- `apps/HealthOS/test/first_launch_screen_test.dart` and `navigation_simplification_test.dart` are regression contracts, not examples to downgrade. Keep the admin-first, report-field persistence, sign-out/re-login and mobile-text-scale tests green.
- HealthOS synthetic ANC training records must be chronological and evidence-linked. Do not hardcode trimester/disaggregation figures or claim absent source data as measured values. Income/expenditure transaction **date** must be distinct from actual recorded-at audit timestamp.
- A local node is **not** live because a browser tab, localhost probe, WebSocket mock or shared Wi-Fi exists. OPD → consultation → lab is complete only when independent authenticated clients exchange and reconcile real synthetic events through an actual LAN service (#52).
- Require app-specific CI, full portfolio CI, secure release preview and human review before merging. Cloudflare previews must never silently replace the live GS profile, client sites, licence/control plane, or private records.

This section overrides the older **four circular quick actions on every administrative view** wording below when those actions merely duplicate a bottom bar. Maintain the dual Orange/Teal themes and all safety/accessibility rules.


> These are permanent project instructions for AI coding agents and human contributors working on HealthOS, myHealth, and related clinical packages.
>
> If this file is being added to a project that already has an `AGENTS.md`, **merge these rules into the existing file; do not replace or erase earlier instructions**.

## 1. Non-negotiable UI rule: NO MODAL FORMS

**Never create or retain a modal form for entering, editing, searching/filtering with multiple fields, importing, registering, logging in, onboarding, or configuring records.** This applies to all new work and to existing forms as the relevant screens are refactored.

- Do not place form fields in Flutter `AlertDialog`, `Dialog`, `SimpleDialog`, `CupertinoAlertDialog`, `showDialog`, `showGeneralDialog`, `showModalBottomSheet`, or other blocking overlays.
- Do not use browser modal dialogs, modal drawers, pop-up wizards, or overlay sheets for forms. A multistep form must remain in a normal page or screen.
- Use a **dedicated, routed, full-page form screen** for create, edit, import, sign-in, settings, and complex filtering workflows. A back/close action returns to the originating view without losing an unsaved draft.
- A non-form confirmation dialog may be used sparingly for a genuinely destructive action, but it must have **no input fields**. Prefer inline confirmation or a dedicated confirmation screen when clarity requires it.
- Dropdowns, date pickers, autocomplete and compact selection menus are allowed as individual form controls; they must not become an entire modal form.
- Make successful saves, validation failures and asynchronous operation results visible within the page; do not depend on modal alerts.
- Never replace a proper form screen with a modal simply because it is quicker to implement.

## 2. Consistent responsive form layout across devices

- Reuse a shared form screen scaffold / design system, not a new layout per application.
- Phones: one-column, full-screen, naturally scrollable forms, with safe-area and keyboard avoidance; no horizontal overflow or covered fields/buttons.
- Tablets and desktops: preserve the same field order, labels and logic, with a readable centered content width and optional responsive columns when they improve clarity. The form is still a **page**, not a floating modal.
- Maintain a consistent page structure: clear title and purpose; optional concise help text; labelled fields grouped logically; inline error/help messages; clear primary action (Save / Continue / Submit) and secondary Back / Cancel.
- Use explicit persistent labels rather than placeholder-only labels. Indicate required and optional fields and show errors adjacent to the relevant input.
- Preserve input values during validation, navigation interruptions, rotation/resizing, accidental reloads where practical, and temporary offline periods.
- Provide keyboard-friendly focus order, accessible semantics, sufficient contrast and large touch targets (aim for at least 44 x 44 CSS px / logical px for primary interactive targets).
- Prefer appropriate input types, masks, selection controls and platform-native keyboard behaviour; do not change domain-specific validation rules merely to achieve visual uniformity.
- Support reasonable text scaling and narrow screens without clipping. Keep the primary save action accessible when the onscreen keyboard is open.
- The user-facing names, brand themes, clinical/research terminology and existing records must not be destroyed by a form refactor.

## 3. Offline-first form behaviour and record safety

- Forms that edit records must use the established application storage layer; never depend solely on ephemeral widget state or session memory for persistent records.
- Define explicit save, cancel, draft, validation, conflict and retry behaviour. Do not silently discard unsaved work.
- Avoid duplicate submissions and partial writes. Prefer atomic transactions or guarded saves where supported.
- Save locally first when the workflow permits; treat remote sync as a separate capability with visible status and reliable retries.
- Require appropriate authorisation before exposing confidential information or exporting records. Never log credentials, authentication tokens, medical records, identifiable research data or financial details.
- Do not claim browser storage guarantees zero data loss. Keep tested backup/export and restore paths for important records.

## 4. Change policy for existing forms

- **Inventory first:** search actual Dart, JavaScript and HTML code for modal-based forms and record their file paths and purpose.
- Convert one functional workflow at a time to a dedicated routed page using the shared form scaffold.
- Preserve all existing fields, defaults, conditional display logic, permissions, validation, imports/exports and storage behaviour unless a separately approved change requires otherwise.
- Add navigation and widget/integration tests for save, cancel, unsaved-draft handling, offline persistence, keyboard access and narrow layouts.
- Do not call the change complete until the old modal entry point is removed and the corresponding full-page workflow works on a phone-sized and desktop-sized viewport.
- Do not launch a large cross-app refactor while a time-critical field/training release is in progress. Keep changes incremental and verified.

## 5. Repository boundaries and deployment safety

- Keep HealthOS clinical records, authorization and encrypted storage isolated from other GS applications. The current source lives in `apps/HealthOS` in the private portfolio repository; a shared repository or UI component does not grant cross-app clinical data access.
- Preserve all original clinical data models, registries, diagnostics, tests, and local backups.
- Treat clinical workflows and medical records as high-risk; use synthetic data during development and training.
- Never commit service-account JSON, private credentials, real patient records, or unencrypted database dumps.

## 6. Agent acceptance checklist

Before closing a form-related task, confirm:

- [ ] No modal is used to collect or edit form data.
- [ ] The workflow uses a dedicated routed page on phone, tablet and desktop.
- [ ] Labels, validation, keyboard interaction and accessible navigation work.
- [ ] Save/cancel/draft and local/offline persistence behave correctly.
- [ ] Existing records and permissions remain intact.
- [ ] Tests pass and no other clinical workflow is regressed.
- [ ] No secrets or real confidential data are committed or exposed.


<!-- HEALTHOS-DUAL-THEME-V1.1:START -->
> **MANDATORY v1.1 CORRECTION — dual theme precedence.** Preserve **both** the myHealth Orange theme and the **existing CHPS Teal** theme. The UI/form interaction design is shared but the **selected palette must control every colour-dependent widget**. The CHPS palette switch, its semantics and existing preference/default behaviour are protected. Do **not** remove Teal, hard-code Orange, invent Teal hex values, equate Teal with the legacy Sackey mode or overwrite theme controllers. The full requirements in `docs/healthos-ui/THEME_POLICY.md` **supersede contradictory v1.0 statements** (including “do not invent a second theme”, “sole canonical palette”, and “orange primary action” wording). Audit exact current themes before changing source. All clinical, security, reporting and accessibility invariants remain mandatory.
<!-- HEALTHOS-DUAL-THEME-V1.1:END -->

# Health Centre — HealthOS UI/UX Migration Agent Rules (mandatory)

**This is a NEW root-level `AGENTS.md` for the Health Centre app.** Use it alongside installed universal rules; do not treat old myHealth agent requests as development authority.

## Before touching source

1. Read `docs/healthos-ui/AGENTS_STANDARD.md`, `DESIGN_SYSTEM.md`, `FORM_ENTRY_STANDARD.md`, `NAVIGATION_RESPONSIVENESS.md`, `CLINICAL_SAFETY_AND_ACCESSIBILITY.md`, `ADOPTION_PLAN.md`, `ACCEPTANCE_CHECKLIST.md`.
2. Inspect repository instructions, framework, branch/status, modules, privileges, patient lifecycle, current theme, charts/clinical forms/report schemas and working test baseline. Never guess the app's architecture or upgrade dependencies as part of visual work.

## Mandatory standard

- Apply **myHealth-derived Godsway** palette, typography, fields, cards, contextual banners, clear orange primary CTA and restrained section hierarchy throughout accessible, responsive clinical workflows.
- Keep **Health Centre operations** role-specific and efficient. UI consistency does not mean turning triage, consultation, dispensing, referral and reporting into a patient self-check-in app.
- Preserve existing appointment/queue, triage/OPD, consultation, medication, diagnostics, clinic services, referrals, facility analytics and any other **actually implemented** services. Do not imply hospitals or polyclinics are covered unless the target app's documented scope specifically authorises them.
- Preserve stable patient identity and encounter context during multiple forms; role-based access; audit and provenance; offline capture; service codes and validation; local and central reporting boundaries.
- Preserve GHS/DHIMS2 reports, standard registers, their field definitions, periods, facility metadata and printable form structure; clinical source events remain canonical when deriving reports.
- Any contextual clinical guidance or alert must remain clinically reviewed and should never be invented by a UI agent.
- Clinical units, dropdown underlying codes, requiredness and approved calculation logic must remain unchanged. Never paste myHealth's sample blood pressure defaults into a clinician's new encounter form.

## Four gates

**A: Read-only audit** — map screens, current workflows, data contracts and visual defects; produce `UI_AUDIT.md`, an app-specific parity table, and a bounded first-screen plan.

**B: Theme/components** — adapt HealthOS tokens and primitives in current stack, no unapproved framework or dependencies, no model migrations.

**C: Representative vertical slice** — select one **existing** staff workflow (e.g., triage vitals or OPD registration) after audit. Implement visual parity; check entry → validation → save → reopen → report/review; gain approval before batch changes.

**D: Independent verification** — on phone/tablet/desktop as relevant, test role restrictions, patient context, keyboard/text scaling, long lists, empty/loading/offline states, printing and storage. Run documented automated tests and a platform build; stop when safety or data integrity regresses.

## Never

- Add hospital-only modules, manufacture 'AI diagnosis', delete clinical fields, change indicator formulas, silently mark pending sync as submitted, fake connectivity status, publish personal data in tests, break source-forms-to-reports linkage, or discard working data entry screens to mimic screenshots.
- Build a form in a modal surface. New or edited patient, clinical, registration, settings, and administrative forms must use a full-screen route or an inline expandable section. Do not use `showDialog`, `AlertDialog`, `Dialog`, `showModalBottomSheet`, `BottomSheet`, or a popup menu to collect form fields. Modal surfaces are limited to brief confirmations, non-editable information, and destructive-action warnings.

## Deliverables

`UI_AUDIT.md`, `UI_MIGRATION_PLAN.md`, `UI_PARITY_REPORT.md`, screenshots with synthetic data, changed-file list, test/build output with status, unresolved issues and a rollback plan. No unverified completion assertions.

## 2026-11 workstation layout rule — EMR-derived, dual-theme-safe

For **both** HealthOS administrative and clinical workstations, follow `docs/HEALTHOS_WORKSTATION_UI_SPEC.md` alongside all existing clinical safety, no-modal-form, and dual-theme rules. This section supersedes earlier *visual layout* preferences that conflict with a clear grouped home, but does not supersede `docs/healthos-ui/THEME_POLICY.md`, access controls or clinical workflows.

- Use one compact title/context, grouped navigable rows on a white/current-theme surface, subtle inset dividers, and four labelled circular quick actions. Use real data, never guessed statuses or account counts.
- Reuse `lib/src/shared/widgets/workstation_ui.dart` for HealthOS home/management groups; no second visual primitive library per workstation.
- Administration portal keeps **Overview, Facilities, Analytics, Settings**; authorised facility administration keeps seven existing management sections, presented as a phone menu or desktop sidebar.
- Clinical retains **Home, Patients, Services, Settings, Sign out** on phones and its existing three-destination rail on wide screens. Sign out must remain accessible and functionally distinct.
- Keep role/licence checks and staff-session handoff at the existing app layer. UI widgets never make a forbidden module accessible, reveal protected patient data or claim a sync succeeded.
- Preserve the persisted palette choice and existing switch, and check Orange and Teal separately. Do not transplant screenshots' purple selection or EMR crimson.
- No app-wide form rewrite, schema change, analytics-claim embellishment or unverified dashboard value under this instruction.
- Test phone/tablet/desktop, keyboard and 2x text scale. Clearly separate automated test results from screenshot/device sign-off.

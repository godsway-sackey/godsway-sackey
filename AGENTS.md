# Godsway Sackey — Project Agent Rules

## Start-of-task branch freshness check

Before application edits, inspect `git status --short --branch` and `git worktree list`,
then run `git fetch origin` and `python3 scripts/audit_branches.py --require-current`.
If this script is absent in an older checkout, use
`git rev-list --left-right --count origin/main...HEAD` (first count is commits missing
from HEAD). A stale checkout is not the current product specification. Preserve its
work and start new app changes from freshly fetched `origin/main`; port only reviewed
changes needed for the task. If fetching fails, report freshness as unverified.
Do not reset an existing worktree or overwrite another agent's changes.

`main` is the accepted baseline. Integration and preview branches remain candidates
until reviewed, tested and merged; their names do not make them authoritative.
Never merge branches in a loop. Do not merge an old ancestor just to tidy the list,
or assume a divergent branch is missing functionality already replaced on main.
Preserve `safety/*`, PR #14's held source and all existing worktrees. See
`docs/BRANCH_CLEANUP_REVIEW_2026-11-04.md` for the dated consolidation audit.

> These are permanent project instructions for AI coding agents and human contributors. Apply them to all Godsway Sackey applications and shared UI packages, including Church, Store, Wealth, Extract, QualiCode, EMR, and GS Console. Apply the form-design rules to HealthOS/myHealth when working in those repositories as well. More specific security and clinical requirements remain in force.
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

- Protect the public professional website (`profile/`, `website/`) and its existing Cloudflare Pages project `godsway-sackey` from unrelated application changes.
- Do not touch client Cloudflare projects `ghnc-store`, `ghnc-app`, or `rfen` while working on the GS portfolio.
- Preserve all original application source code, data models, tests, Git history, local backups and verified deployments.
- Public GS PWAs may share one Pages project (`apps-godsway-sackey`) only after appropriate path-scoped manifests/service workers and a shared-origin security assessment; do not assume database-name differences create security isolation.
- Keep `gs-api` protected with server-side authentication and authorisation. Keep `gs-console` separate and owner-only; do not bundle it into public PWA assets.
- Treat EMR and other sensitive workflows as higher risk; use synthetic data during development until privacy, clinical and security gates pass.

## 6. Git, secrets and agent completion rules

- Maintain a **separate private Git repository** for internal app, shared-package, backend and deployment source; do not accidentally publish those trees to the lightweight public website repository.
- Never commit service-account JSON, tokens, `.env` files containing credentials, personal/customer/patient data, local database files, build caches, Flutter build output or archives.
- Do not confuse private repository visibility with permission to commit secrets. Scan staged changes before committing.
- Before moving directories or changing Git roots, inspect nested repositories, relative Flutter `path:` dependencies, existing remotes and uncommitted work. Make recoverable backups; do not force-push or delete original sources.
- Work in small, tested, reviewable steps. Report actual modified files, tests, deployments, remaining blockers and Git push status. Never label untested work as complete.
- If a higher-priority HealthOS training milestone is active, prioritize training readiness and tested backup/restore over cosmetic cleanup or broad form migrations.

## 7. Agent acceptance checklist

Before closing a form-related task, confirm:

- [ ] No modal is used to collect or edit form data.
- [ ] The workflow uses a dedicated routed page on phone, tablet and desktop.
- [ ] Labels, validation, keyboard interaction and accessible navigation work.
- [ ] Save/cancel/draft and local/offline persistence behave correctly.
- [ ] Existing records and permissions remain intact.
- [ ] Tests pass and no other application's workflow is regressed.
- [ ] No secrets or real confidential data are committed or exposed.

## 8. Cross-app workstation UI/UX contract (November 2026)

The **merged EMR grouped-home design** is the portfolio's common *interaction language*, not a mandate to copy EMR colours, menus or clinical terminology. For new dashboards and shell revisions:

- Use calm page backgrounds, rounded white/current-theme grouped sections, thin inset separators, simple consistent outline icons, and a short row label with an optional truthful count/status and right chevron.
- Quick actions are 3–4 circular icon shortcuts with labels underneath, not large coloured metric tiles or unlabelled decorative icons. Actions must be real and permission-checked.
- Make the primary workflow visible without scrolling past marketing hero art, duplicated cards or fabricated metrics.
- Provide a compact, labelled, rounded navigation surface on mobile and suitable rail/sidebar on wide screens. **Preserve app-specific destinations, Sign out semantics, login boundaries and existing feature access**; EMR's four-tab set is not universal.
- Follow the active app's existing colour/theme controller. Do not hard-code EMR crimson into other applications or remove HealthOS's Orange/CHPS Teal palette selection.
- Forms remain dedicated routed pages; do not alter field requiredness, clinical definitions, stored values, printing, offline persistence or RBAC for a cosmetic change.
- Shared patterns belong in reusable components where safe; do not unify unrelated backend or patient models to achieve a consistent appearance.
- For every UI PR, include screenshot references, affected paths, responsive/semantics tests, both HealthOS palettes where relevant, accessibility targets, explicit CI results and a rollback plan. Never claim visual QA without rendered viewport evidence.

Portfolio-wide UI standard: `docs/GS_PORTFOLIO_WORKSTATION_UI_STANDARD.md`. HealthOS implementation contract: `apps/HealthOS/docs/HEALTHOS_WORKSTATION_UI_SPEC.md`. Other apps should be migrated screen by screen with their own tests and acceptance evidence.

## 9. EMR — three-workspace and non-affiliation contract (2026-11-03)

The EMR Registers destination is a **hub**, not a combined three-mode page. It must launch three independent routes: Available Registers (data entry), Register Studio (schema management) and Summary Reports (non-certified descriptive analytics). No GHS/official-return claims, Ghana-only assumptions or country-market selectors should appear in the EMR interface. Never infer national compliance from template similarity. Keep legacy storage identifiers compatible and preserve HealthOS and all unrelated apps. The current in-memory demo store and plaintext PIN are production blockers, so synthetic-data preview only. Source: `apps/emr/TECHNICAL_SPEC.md`, `apps/emr/AGENTS.md`.

## 10. Separate Wealth and SmartSusu identities (2026-11-03)

Wealth (`apps/wealth`, `/wealth/`) and SmartSusu (`apps/smartsusu`, `/smartsusu/`) are now two independently launched PWAs. **Do not restore the public dual-mode selector.** Wealth is the blue pension/tax planner; SmartSusu is the emerald daily/weekly/monthly savings calculator. Both may import the same versioned finance calculator and routes, but have separate mode locks, app IDs, PIN/settings namespaces and visible product language. SmartSusu retains the legacy `gs_wealth` namespace for existing local user settings; pension uses `gs_wealth_pension`. Do not claim saved goals persist when they remain in memory. Detailed specification: `docs/FINANCE_APP_SPLIT_SPEC.md`.

## 11. Phase-0 PR #14 safety hold — Issue #16 (2026-11-03)

Review `docs/PR14_PHASE0_AUDIT_2026-11-03.md` and master issue #15 before extracting any code from open PR #14. Keep its existing branch and history intact, **do not merge the mixed UI/date/encryption/import PR as a unit** and do not deploy its clinical exchange. Stage the narrow #17 mobile label work before #18 DOB/date work; each follow-up starts from the reviewed `main` baseline, has synthetic fixtures and local/CI verification, and is independently reviewed. EMR's in-memory data, plaintext admin PIN and timestamp-based non-atomic merge remain production blockers. For myHealth, preserve old encrypted backup readability while isolating and eliminating unsafe plaintext restore except a supervised migration. HealthOS native LAN and GS Console signed licensing are separate security gates. **Cloudflare deployment requires an independent explicit approval after merge and verified rollback.**

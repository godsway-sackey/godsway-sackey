# Godsway Sackey application UI/UX standard — grouped workstation v1

**Date:** 2026-11-03
**Reference implementation:** `apps/emr/lib/screens/home_page.dart` and `apps/emr/lib/app.dart` on `main`.
**Status:** Mandatory design direction for subsequent UI slices. Application implementation requires review, tests and owner acceptance; a design spec does not imply every application has been migrated.

## Product objective

Make every GS application feel related without turning separate jobs into a generic dashboard. The first usable screen must show the user's actual operating context, 3–6 short destinations or factual status rows, and at most four frequently used, authorised actions. Avoid multiple colourful summary cards, decorative banner stacks, unnecessary nested tabs, mixed icon styles, lengthy marketing language and made-up status counts.

## Shared UI specification

| Element | Contract |
|---|---|
| Surface | Calm neutral canvas with white/current-theme grouped panels |
| Section | Bounded width on wide screens; radius approximately 24–26 logical pixels for dashboard groups; slim inset dividers |
| Navigable row | Minimum 64–68 px, leading 24–27 px outlined icon, succinct text, truthful value/status, trailing chevron |
| Quick action | Circular 56–60 px icon surface, icon + text underneath; maximum four; 2-up on narrow widths |
| Mobile navigation | Rounded, labelled, accessible; retain app's established 2–5 purposeful destinations and session actions |
| Wide layout | Constrained content, rail/sidebar where existing routes require it; avoid stretching long clinical/finance forms |
| Content hierarchy | App/facility context → primary operational rows → circular quick actions → secondary sections |
| Colours | Use live theme tokens; portfolio consistency is proportion, typography and interaction, not a single accent colour |
| Forms | Dedicated routed screens with persistent labels, input validation and safe cancel/draft behavior; no modal forms |
| Accessibility | 44+ px targets, logical focus order, contrast and selection semantics, responsive at 320/390/768/1280 px and 1–2x text |

## Application-specific adaptation

- **EMR:** The reference home and circular actions. Retain Patients, Registers, Reports and Sync routing/authorisation.
- **HealthOS:** Two distinct workstations. Clinical uses repository-derived health counts and patient/service actions. Administration uses facilities, authorised governance and device/staff controls. Preserve Orange and CHPS Teal, licences, role boundaries, local/offline safety and statutory reporting. See `apps/HealthOS/docs/HEALTHOS_WORKSTATION_UI_SPEC.md`.
- **Church:** People, attendance, finance and settings. Preserve congregation/visitor counts and access gating. Never expose restricted finance actions as active shortcuts.
- **Store:** Sales, stock, credit, shift/cash handling and financial reconciliation. Do not hide active-shift status or let an attractive overview bypass cash-drawer controls; show *actual* amounts and low-stock counts.
- **Wealth:** Savings, goals, growth and planner; distinguish simulation assumptions from actual transactions and do not imply returns are guaranteed.
- **Extract / QualiCode:** Task-focused queues, setup and review/exports. Avoid unimplemented QR, OCR or cloud-status actions; protect data and permission boundaries.
- **GS Console and other internal tools:** Administrative capability remains owner-only. Keep security context and explicit destructive-action confirmations.

## Source-of-truth and implementation rules

1. Inventory the actual Dart/JS/HTML routes, permission checks, current themes, existing tests and user-visible status first. Use the closest existing card/navigation widgets when safely reusable.
2. Refactor one screen family per pull request. Preserve public/client website assets and other app modules; no global colour replacement.
3. Use shared layout primitives where an existing package is a safe dependency. Prefer themed components over hard-coded hex values.
4. Keep forms, storage, role/tenant checks, clinical calculation methods, reporting templates, imports/exports, existing URLs and offline flows intact.
5. Add UI widget tests that verify navigation and disabled states, responsive layouts, theme selection and semantic labels. Confirm the current baseline before interpreting failures.
6. Record the exact files changed, CI outcomes, rendered viewport evidence, data-preservation checks and rollback. A PR may remain unmerged if its gate is red.
7. Do not assume a design or CI result proves regulatory, privacy or clinical readiness.

## Migration tracking

| App | Current slice | Next safe action |
|---|---|---|
| EMR | Grouped home in `main` | Device review and iterative refinements |
| HealthOS | Clinical and administration workstation PR | Pass checks; screenshot review; approval |
| Church | Grouped overview and permission-safe shortcuts merged to `main` in PR #4 | Review rendered views and continue refining non-home screens |
| Store | Grouped operational rows and shortcuts merged to `main` in PR #4 | Review cashier/stock/finance navigation visually and continue non-home screens |
| Wealth | Not yet migrated here | Review planner, goal and calculation navigation |
| Extract / QualiCode | Not yet migrated here | Review workload queues and setup flow |

**Non-goal:** automatically merging all applications into one UI package or modifying all production screens in a single unverified patch.

## EMR navigation refinement — 2026-11-03

The bottom **Registers** tab opens three distinct tasks, each on its own full screen: **Available Registers** (entry), **Register Studio** (schema design) and **Summary Reports** (generic, time-filtered analytics and aggregate CSV). This supersedes older source text or specifications describing a single mode-switching `RegistersPage` or official national reports. Any regulatory alignment must be separately verified and never be advertised as compliance. EMR remains synthetic-preview-only until record persistence, real authorization and privacy gates pass.

## Wealth/SmartSusu independent products — November 2026

The original dual-mode Wealth is separated into **Wealth** (blue pension/tax planning, `/wealth/`) and **SmartSusu** (emerald daily/weekly/monthly savings, `/smartsusu/`). Their deployed home screens use grouped projection summaries and circular actions; the finance calculations are shared, but the mode switch is gone and authentication/settings are isolated. Never imply projected interest is a guaranteed return or goal records are durable; both remain planner previews. The shared Cloudflare app hub must stage nine independent paths and preserve HealthOS/MyHealth app identities and themes. See `docs/FINANCE_APP_SPLIT_SPEC.md`.

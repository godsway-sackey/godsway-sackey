<!-- HEALTHOS-DUAL-THEME-V1.1:START -->
> **MANDATORY v1.1 CORRECTION — dual theme precedence.** Preserve **both** the myHealth Orange theme and the **existing CHPS Teal** theme. The UI/form interaction design is shared but the **selected palette must control every colour-dependent widget**. The CHPS palette switch, its semantics and existing preference/default behaviour are protected. Do **not** remove Teal, hard-code Orange, invent Teal hex values, equate Teal with the legacy Sackey mode or overwrite theme controllers. The full requirements in `docs/healthos-ui/THEME_POLICY.md` **supersede contradictory v1.0 statements** (including “do not invent a second theme”, “sole canonical palette”, and “orange primary action” wording). Audit exact current themes before changing source. All clinical, security, reporting and accessibility invariants remain mandatory.
<!-- HEALTHOS-DUAL-THEME-V1.1:END -->

# Multi-agent execution protocol (avoid overlapping edits)

These are instructions to launch **after installing app AGENTS.md**, not claims that any task has run.

## Agent A — Audit and map (read-only)

> Read AGENTS.md and docs/healthos-ui/*.md. Inspect the target application's current source, framework, routing, themes and forms. Capture baseline screenshots using synthetic data. Produce UI_AUDIT.md with a screen/element map to myHealth, data/clinical invariants, existing tests and a ranked migration plan. Do not modify application code.

## Agent B — Tokens and common components

> Work from Agent A's approved audit. Add myHealth-derived HealthOS tokens and UI primitives using the current framework. Use packages/healthos_ui only if the target is Flutter and the relative package location is verified; otherwise reuse current web/native stack. Preserve model, state, backend and permissions. Migrate a demo/static showcase screen first, then provide screenshots and tests. Do not touch clinical service files.

## Agent C — First clinical form vertical slice

> After Agent B's theme/component changes are integrated, migrate ONE approved existing clinical entry workflow to the standard form pattern: labels, hints, units, dropdowns, validation states, responsive buttons, draft/submit feedback. Preserve every field ID, requiredness, persisted value and business rule. Validate save/reopen/offline/report as applicable with synthetic data. Document differences and unresolved issues.

## Agent D — Independent QA

> Read source standard and compare before/after screenshots. Test narrow phone, standard phone, tablet/wide, long text, keyboard, accessibility, offline and error states. Confirm no clinical data, roles, services, reports, codes, consent or calculation changed. Run/inspect tests. Issue UI_PARITY_REPORT.md with PASS/FAIL/blocked items; never modify code during assessment without explicit approval.

## Coordination rule

A owns audit docs; B owns shared theme/components; C owns a **non-overlapping** specific form screen; D owns QA report. B/C must not concurrently edit the same files. Before each run, inspect `git status` and existing instructions. Merge/approve each stage in sequence: A → B → C → D; no false claim of completion.

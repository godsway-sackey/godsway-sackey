# Wealth app instructions

Read root `AGENTS.md` and `docs/GS_PORTFOLIO_WORKSTATION_UI_STANDARD.md`.
Wealth now has one fixed mode: **pension planning**. Its primary theme is
**blue**; do not add a SmartSusu mode selector or reuse the SmartSusu green
palette on the Wealth home. SmartSusu has a separate Flutter PWA at
`apps/smartsusu`, with shared calculator internals only.

Keep pension/tax calculations intact and clearly illustrative; no guaranteed
returns, verified tax outcomes or pension account balance claims. Use grouped
information rows, 56 px circular shortcuts and a rounded labelled mobile bar
without moving domain logic into UI. Avoid modal forms. Maintain independent
PIN/settings namespaces and preserve the existing legacy SmartSusu namespace.
Changes to shared finance models must test both apps.

## Simple finance plans — 2026-11-03

Standalone Wealth and SmartSusu use the same **Home / Planner / Growth / Support** four-destination shell and retain separate blue/green themes. The Planner page is a stable, input-first form. Do not publish new metrics on every salary/amount keystroke: keep input in `TextEditingController` until an explicit Save action validates and atomically commits the scenario. Do not silently cap the customer's actual Tier 3 savings at the tax deduction threshold; cap only deductible tax relief. The Home and Growth screens show projections only after a user saves a plan; goals are created/managed in Settings. No redundant quick actions mirroring the bottom nav. Keep the bottom nav visible when entering top-bar Settings in both finance apps. Preserve the other app's financial scenario and local PIN settings.

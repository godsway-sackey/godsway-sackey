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

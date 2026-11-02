# SoOS SnapPOS / openShop specification package v1.0

This is a **build specification and agent handoff**, not a runnable Flutter app, production database, live hosted shop, or deployed sync service.

- `apps/snap_pos/APP_SPEC.md` — product, flows, data design, security, public publication, tests.
- `apps/snap_pos/AGENTS.md` — app-specific strict coding requirements; inherits the SoOS root AGENTS.md.
- `site/open_shop/PUBLIC_STOREFRONT_SPEC.md` — optional read-only published shop website.
- `docs/AGENT_HANDOFF.md` — instructions for integrating into existing `site/`, `apps/`, `packages/` SoOS monorepo.
- `apps/snap_pos/schemas/inventory_import.schema.json` and `stock_adjustment.schema.json` — import validation contracts.
- `site/open_shop/public_catalogue.schema.json` — public allowlist contract.
- `apps/snap_pos/resources/templates/SnapPOS_Inventory_Import_Template_v1.xlsx` — Excel starter template with blank Items and Stock Adjustments and examples.

**Core UX:** Home • Sell • Stock • Credit bottom nav; Settings top-right. **Core data:** entirely local operations; publication online only when selected. **Images:** 0–3, number 1 hero, match by immutable reference or temporary photo_key.

# Agent implementation order — SoOS SnapPOS / openShop

## Copy into the existing SoOS monorepo

1. Merge `apps/snap_pos/APP_SPEC.md` and `apps/snap_pos/AGENTS.md` into the existing `soos/apps/snap_pos/` (create folder).
2. Merge `site/open_shop/PUBLIC_STOREFRONT_SPEC.md` into `soos/site/open_shop/`.
3. Keep `packages/soos_brand/`, `packages/soos_ui/` and existing `apps/soos_church/` unchanged unless a genuinely reusable fix is needed.
4. Place `apps/snap_pos/resources/templates/SnapPOS_Inventory_Import_Template_v1.xlsx` under the app's resources/templates folder; it is a **blank sample**, not a number reservation system. The app must generate future shop-specific reserved-number versions.
5. Create the Flutter app under `apps/snap_pos/`, configure local path dependencies, add secure local DB architecture and tests.

## Copy/paste to a coding agent

> Read the repository root `AGENTS.md` and `apps/snap_pos/AGENTS.md` and the complete `apps/snap_pos/APP_SPEC.md`. Build **SoOS SnapPOS / openShop** inside the existing Flutter monorepo; do not redesign or fork shared branding. Use existing SoOS Open Canvas and `SoosBottomNav` with exactly Home, Sell, Stock, Credit and top-header Settings. Treat the application as permanently offline-first. Execute the P0–P5 milestone sequence in the product spec. Implement real local encrypted storage, auditable inventory, accurate GHS-pesewa payment/credit ledgers, permission guards, import/export, secure P2P and an optional sanitized online catalog as specified. First inspect existing code and report a specific P0 plan, then implement **P0 and tests**, verify using Flutter tools, and continue milestone by milestone. Never claim a nonworking button, web link, import, backup, P2P connection or security feature is complete; identify blockers. Do not modify the existing Church app. Follow the XLSX and API schemas in this package.

## Critical sequencing warning

- Do not start from Google Photos API. Owner photo filenames and local file selection solve the primary need more simply, securely and reliably.
- Do not build an online store checkout in v1.
- P2P multi-cashier offline stock cannot guarantee real-time physical availability during disconnection: implement conflict review rather than silently resolving oversell.
- Do not claim existing starter monorepo has security/production features by default; build and verify them.

## Milestone deliverables

| Milestone | Demonstrable output | Blocker |
|---|---|---|
| P0 | Four-screen Flutter shell, SoOS theme, app tests | Navigation/brand violation |
| P1 | Persistent secure item+movement CRUD, images, serial refs | Data loss or unlogged quantity editing |
| P2 | Atomic checkout, MoMo states, credit ledger, receipts | Incorrect revenue, stock or debt totals |
| P3 | Real authentication, role guards, encrypted backups/imports, audited P2P | Fake security/sync |
| P4 | Hosted read-only public catalogue, explicit publication and stale timestamp | Leaking private data |
| P5 | DSS cards, field accessibility test, performance | Unusable on older/low-end devices |

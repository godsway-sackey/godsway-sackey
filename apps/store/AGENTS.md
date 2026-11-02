# AGENTS.md — SoOS openshop (app-specific)

This file supplements the repository root `AGENTS.md` and may **not weaken** any root accessibility, branding, security, or architecture rule. App name: **`openshop`** (location: `apps/4_openshop/`). Every app must start with initial setup: an admin account with a 6-digit PIN (guided by reference in `apps/sample_ui/soos_snappos.html`). Your implementation contract is `APP_SPEC.md` in this folder. The task is to build that specification faithfully as vertical slices, not redesign the product from scratch.

## Fixed navigation and identity

- Exactly four bottom tabs: `Home`, `Sell`, `Stock`, `Credit` implemented with shared `SoosBottomNav`. `Settings` is a visible labeled top action, never a fifth bottom tab.
- Active selected navigation is red `#B42318` with redundant visual/semantic selected state; reuse SoOS brand/ui packages and token generator. Icons >=34dp, labels >=15sp, bar >=92dp plus safe area, tappable controls >=56dp high. Accessible on small Android phones, up to 200% font scaling, TalkBack.
- Screen background `#F4F7F5`, essential white surfaces, teal primary action, emerald positive, blue information, ink dark. Do not invent new SoOS branding/official logo. Shop owner uploads their own optional shop logo; compress locally and never block the rest of Shop Profile on an image failure.

## Product behavior that must never regress

1. Core product browsing, selling, stock adjustments and credit works fully offline with **durable encrypted on-device storage** before admitting real customer data. Session-only demos must be conspicuously labelled DEMO.
2. All money stored as **integer GHS pesewas**. Quantities stored as scaled integers with unit and precision. No floating-point stock/accounting.
3. Never use `item_name` as a unique key. Internal immutable `item_id` + unique shop-scoped `item_ref` (e.g. OS-000001). Reserve refs transactionally on primary authority, prohibit reuse, and support temporary `photo_key` mapped at import.
4. Stock is an audited immutable movement ledger. Sale submission creates sale, lines, payment allocation, stock movements and credit entries **in one atomic local transaction**. Idempotency protects double taps and sync replays. Never manually assign on-hand to bypass history.
5. Supported tender: Cash, MoMo, Credit; optional part payment. MoMo is a recorded/verified method, NOT automatically connected to a bank or telecom API. Credit customer account, original debt, repayment, due dates and ageing must reconcile. Collecting credit does not create new sale revenue.
6. Maximum three images per item; position 1 is hero. Accept owner-selected local files, camera, or system picker. Numbered filenames; optimized local copies. No permanent Google Photos hotlinks or unauthorized library scraping.
7. Public shop is optional and **separate**. Private inventory remains authoritative; publish only explicit sanitized snapshots, show last updated time and stale availability; do not expose customer/contact books, purchases cost, staff, transaction data or precise stock by default. Offline unpublish is queued with honest status.
8. P2P must be real authenticated/encrypted local-network device sharing; do not label mere local database access as peer sync. Remote peers cannot allocate final item refs while disconnected, unless reserved. Immutable sales merge idempotently, negative stock conflicts must visibly require review.
9. Role permissions at domain, repository, backup/export, publication and transfer boundaries; no fake RBAC by widget visibility alone. Admin-only shop settings, user management and final permission grants. No invented tax compliance or payment confirmations.
10. Imports do validation/preview/duplicate detection, never execute workbook formulas, treat blank update cells as unchanged, and stock quantities only via audited adjustments. Sample rows in `Example Items` are not imported.

## Required app structure (adapt to existing repository)

```
lib/
  main.dart
  app.dart
  core/ (identity, errors, clock, money, quantities, local db, security, sync)
  features/
    home/ (dashboard, DSS)
    sell/ (cart, checkout, receipt)
    stock/ (products, movements, photos, import/export)
    credit/ (customers, debt/payments)
    settings/ (shop, users, P2P, backups, publishing)
  data/ (repositories, DB migrations)
test/ (unit + widget + integration cases)
```

Never place shop-specific widgets in `packages/soos_ui/`. Shared primitives may be extended only if generally useful and covered by tests. Do not modify `apps/soos_church/` as a shortcut. `site/open_shop` website uses sanitized publication DTO only, not direct private DB connectivity.

## Mandatory agent execution procedure

1. Inspect root AGENTS.md, existing `SoosBottomNav`, brand tokens, Flutter/Dart SDK availability, and project tests.
2. Read `APP_SPEC.md` entirely; state exact first vertical slice; implement that slice with tests; run format/analyze/test and record actual results.
3. Build **real** local persistence/security before any production data handling; use temporary non-sensitive demo data only until ready. Display honest unimplemented feature state.
4. On each milestone prove offline behavior, permission enforcement and idempotent stock/financial postings; include reproducible test cases.
5. Progress order P0–P5 in spec; do not introduce cloud/public reliance into POS. Do not report a public shop link or P2P syncing as live unless actually deployed/tested.
6. Keep dependencies few and explain why each is needed. Disallow silent breaking migrations and staff/data loss.

## Feature gate tests

- 4 destinations, red active mark, readable at 200% scaling; all active controls functional.
- 0–3 item images, exact hero position; numbered image matching; no brittle third-party hotlink.
- Sale cash/credit/MoMo/part-payment ledger and correct stock, reversals, duplicate taps, restart persistence.
- Credit payment ageing and export isolation, no double revenue counting.
- Strict shop isolation, role guard at repository/API boundary, offline backup/restore tamper rejection.
- Peer disconnect/conflicting sales reconciled explicitly; no silently lost events or bogus success toasts.
- Public published dataset checked with denylist/allowlist; customer and cost fields impossible to serialize there.

**Definition of ready:** the app is not production-ready merely because screens render; local encryption, role boundaries, consistency tests, backup restoration, and publication isolation are release blockers.

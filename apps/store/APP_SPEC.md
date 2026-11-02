# SoOS SnapPOS / openShop — Product & Engineering Specification

**Version:** 1.0 · **Date:** 2026-10-13 · **Status:** Build specification (not implemented)
**System:** Society of Open Systems (SoOS) · **App:** `snap_pos` · **Public-facing catalogue:** openShop
**Primary users:** Small shop owners and their trusted staff; especially older/nontechnical operators in Ghana.

## 0. One-paragraph product definition

SnapPOS is an Android-first, offline-first Flutter point-of-sale application that lets a shop owner register items from **any retail sector**, check availability, count stock, make sales (cash, mobile money, or credit), track money owed by customers, and view simple actionable business insights. An owner can optionally publish a **sanitized public catalogue** from selected items to a shareable website, when connected to the internet. One shop's inventory, customers, accounts, and transactions must not be visible to another shop. All essential selling and ledger operations run on-device without internet.

## 1. Required monorepo integration

```
soos/
├── site/                              # existing SoOS site
│   └── open_shop/                     # public storefront pages / publication interface
├── apps/
│   └── snap_pos/
│       ├── AGENTS.md                  # rules for this app; root AGENTS.md still applies
│       ├── APP_SPEC.md                # this specification
│       ├── lib/                       # create during implementation
│       ├── test/                      # create during implementation
│       └── pubspec.yaml               # create during implementation
├── packages/
│   ├── soos_brand/                    # REUSE, do not fork
│   └── soos_ui/                       # REUSE SoosBottomNav and components
└── docs/
```

Do **not** replace, overwrite, or destabilize `soos_church`. New app uses path dependencies on existing `soos_brand` and `soos_ui`; site storefront may be implemented as a separate site deployment/project but share generated SoOS design tokens. Do not invent an official SoOS logo; generic typographic wordmark until an approved asset is supplied. Shop logo is uploaded by each owner.

## 2. Non-negotiable SoOS UX and accessibility

- **Exactly four bottom navigation areas:** `Home`, `Sell`, `Stock`, `Credit` (never add a fifth). Settings is the permanently reachable **top-header** labeled action; public shop management lives on Home or Shop Profile.
- Use existing `SoosBottomNav`: 34dp+ icons, always-visible >=15sp semibold labels, >=92dp bar + safe area, >=56dp touch targets, active **RED `#B42318`** with underline/selected semantics; inactive dark ink.
- SoOS Open Canvas: `#F4F7F5` canvas, white `#FFFFFF` panels, `#14B8A6` brand/action teal, `#10B981` success, `#2563EB` secondary information, text ink `#24332F`. Primary body >=17sp; readable large numeric amounts; predictable labels.
- No nested menus more than two levels deep for main tasks. One clear primary action per screen. Maximum **three primary inputs** before an advanced/optional details expansion wherever practicable. Never force typing a barcode, category, description, photo, or cost to complete basic item creation.
- Always show **offline/sync/publication state clearly** without blocking local work. Use simple vocabulary: `Available`, `Low`, `Out of stock`, `Customer owes`, `Saved on this device`, `Not yet published`.
- Numbers and money readable at a glance; amounts in **GH₵**. Follow accessibility text scaling at 200%, screen reader labels, 360dp narrow-phone layout, physical/soft keyboard, large tap targets, safe destructive confirmations. Never use color as the only status signal.
- A public shop URL is **not** needed to use the POS.

## 3. App screens & primary workflows

### 3.1 Home — Shop overview

- Visible shop name (not hardcoded), today’s gross sales, number of sales, outstanding customer credit, low-stock count. Staff see only cards authorized by role.
- Four large shortcuts: `New sale`, `Add item`, `Receive stock`, `Public shop`. Show offline/sync queue and last successful publication timestamp.
- `Insights` (rule-based DSS): reorder suggestions, best-selling items, slow/no sales, overdue credit, sales by method. Each insight is tappable to an actionable filtered list; include calculation basis and dates.
- Public shop widget: `Private`, `Ready to publish`, `Published`, `Changes pending`, `Failed`; owner can preview and publish/unpublish. Never imply "live stock" while offline.

### 3.2 Sell — Very fast counter sale

1. Search item by name, category, barcode (optional), or item number; display clear available quantity, unit, price.
2. Tap item to add to cart; easy +/- quantity, remove, show line total, subtotal, discount if authorized, final total; no quantity greater than known available stock unless an owner explicitly permits and audits an override.
3. Choose `Cash`, `MoMo`, or `Credit`. Cash: paid amount/change. MoMo: amount + optional payer/reference, staff verification status (`awaiting confirmation` vs `confirmed`) and safe correction; recording a reference is **not** proof of payment. Credit: select/create customer, confirm amount owed, optional due date.
4. Optional `Part payment` expands only when needed (e.g., GH₵20 cash + GH₵30 owed); ledger automatically creates payment allocations and outstanding balance. Payment allocations must sum to the sale total; no duplicate receipt.
5. Confirm sale => **single atomic local transaction** inserts sale, sale lines, payments, stock movements and credit entries, plus audit; show locally generated numbered receipt, share/print later if supported.
6. Cancellation before confirmation changes nothing; after confirmation use authorized **void/reversal or return**, not silent deletion or stock overwrite.

**Edge cases:** insufficient stock; 0 price (warn/owner controls); duplicate taps; near-expiry not in MVP; lost app focus; changed prices while item is in cart; partial MoMo; device time incorrect; rounding of fractional units.

### 3.3 Stock — One item, one place

- Tabs/filter chips (not bottom tabs): `All`, `Available`, `Low`, `Out`, `Hidden`, + owner's categories.
- Search by name/reference/barcode; large status and unit. Opening stock defaults zero; item can be saved without a photo and without a barcode.
- **Required to create:** product name, selling price, unit (defaults to `piece`). Owner-defined category optional; available quantity defaults to zero. Optional cost, barcode, description, reorder threshold, public visibility, photos.
- Quantities support piece/pack as whole counts and configurable decimal measure for kg/litre/metre. Internally use a specified integer quantity scale (e.g. milliunits), never binary floating point.
- `Receive +`, `Remove −`, `Count/Set` are separate **audited stock movements** with reason. `Count/Set` is owner/stock-manager only and requires confirmation. Sales and returns also affect stock via movements. No direct unlogged rewriting of `on_hand`.
- Quantity derives from sum of signed, idempotent movements. Low-stock threshold configurable per item. Never allow out-of-stock items to be sold quietly.
- Product has up to **3 pictures**: image 1 HERO, images 2 and 3 optional; local compression/thumbnail generation; can remove, reorder or replace. A photo is never required to sell.
- Owner can import or export items, export a **numbered Excel workbook**, export a photo manifest, or batch-link local photo files by reference. Do not pull arbitrary Google Photos gallery images automatically.

### 3.4 Credit — Local credit book / debtors

- Customer profile fields: name (required), phone (optional but recommended), shop-specific reference, notes, follow-up permission (default off). Support walk-in cash sales without recording customer identity.
- Main list: `All owing`, `Overdue`, `Due soon`, `Cleared`; show **outstanding owed to shop**, total, due date, last payment; text clarity: “Customer owes GH₵ X”.
- Tap a customer => credit sales and subsequent payments in date order, running balance, reference, notes, optional due dates.
- `Receive payment` => select Cash or MoMo, amount, date; allocate against oldest balance by default (reviewable). No overpayment; confirm, receipt, audited append-only entry. MoMo confirmation status retained.
- Credit granted in Sell automatically opens/updates account; partial payments reduce outstanding but never re-add sales income/revenue.
- `Remind customer` may prefill a message/share sheet **only after a person presses it and if contact/follow-up permission is recorded**; never mass-message automatically. All contact data stays private.
- An overdue amount is a risk signal, not a claim of bad debt.

### 3.5 Settings (header, NOT bottom tab)

**Shop profile:** Shop name, business category/freeform sector, owner/contact, WhatsApp (optional), Ghana region/district/town, physical description (no mandatory street address), opening hours, logo (optional), receipt footer, GHS currency, default low-stock threshold, optional tax configuration for later professional review. Logo upload must be **fast and nonblocking**: pick/crop/compress locally, preview, save profile even if image step fails; show image upload progress only for publication and allow retry. Never transfer logo while offline to a third-party endpoint.

**User management:** Separate owner/admin/cashier/stock-manager/viewer accounts with PIN/password authentication as appropriate, least privilege enforced at repository/use-case level, activity/audit log, lock/logout, staff activation/deactivation. Owner cannot delete last owner. No shared 'admin' account for real use. No guest access to credit/finance.

**Data portability:** Offline-first local data, encrypted full shop backup and restore with schema/shop-id validation and preview, CSV/XLSX product exports, Excel import with preview + mapping, CSV transaction/account exports restricted by role, and periodic manual backup reminders. No plaintext customer records by default; no silent account exports.

**Peer-to-peer data sharing:** Paired authorized devices on a trusted local Wi-Fi/hotspot network, QR/one-time code pairing, authenticated/encrypted transfers, device role, sync status, revoke, full snapshot or incremental change log. Define a v1 authority rule below to avoid false promises about simultaneous offline edits.

**Public shop:** Publish toggles, slug availability, public preview, category order, hidden products, updated timestamp, public URL sharing/QR (when online), revoke/unpublish, supported image sync, explicit consent/publish confirmation; nothing sensitive gets published.

## 4. Unique item numbering and photo matching

- Storage identity is an immutable random `item_id` (UUID or equivalent) **not shown to operators**. There is also an immutable human-readable **per-shop item reference**, example `OS-000001`, `OS-000002`; shop id scopes uniqueness. A retired number is **never reused**.
- Application auto-generates the next reference **transactionally on the primary inventory-authority device**. A shop may export a *numbered, reserved* Excel template (e.g. next 50 references) so the owner knows the numbers **before** photographing products. Reservation ledger prevents duplicate claims.
- Generic blank workbook also supported. User can enter their own temporary `photo_key` (e.g. `BAG001`) for photos named `BAG001-1.jpg` etc. After import, app assigns official `OS-000123` and exports an `Import Mapping` (photo_key ↔ item_ref). Avoid requiring user to type serial manually for normal in-app creation.
- Preferred long-term naming: `OS-000001-1.jpg` (**hero**), `OS-000001-2.jpg`, `OS-000001-3.jpg`. Accept JPG/PNG/WebP; validate format and content, block fourth picture, resize locally to a sensible max (e.g. 1200px long edge) and generate thumbnails. Files are copied to app-managed local storage and linked by `item_id`, not brittle shared links.
- Owner can **store numbered pictures in Google Photos for personal organization** and later select/download them using system photo picker/Files, or export a ZIP of numbered photos from their device for batch import. Do not claim Google Photos album numbering directly creates permanent public URLs. API Picker availability may be developed separately; arbitrary Google Photos base URLs **expire**, so cannot be used as permanent public image addresses.
- On publication, upload **explicitly selected** optimized product image copies to SoOS-controlled/approved public image storage; public pages use those durable hosted URLs, never temporary Google Photos URLs. Do not publish EXIF location metadata.

## 5. Excel template and import/export contract

Workbook delivered separately: `SnapPOS_Inventory_Import_Template_v1.xlsx`:

- `Instructions`: how to use, numbered/photo flows and import safety.
- `Items`: blank editable item rows, schema-aligned columns and data validation.
- `Stock Adjustments`: **separate** dated movements, never silently overwrite stock by re-importing item metadata.
- `Example Items`: demonstration-only rows (never import as real data).
- `Categories`: optional sector examples; shop owners may create any other category.

`Items` fields (ordered):

| Field | Required? | Rule |
|---|---|---|
| `item_ref` | No on creation | Blank -> auto-generate; filled -> reserved new reference OR existing item for update; shop scoped |
| `photo_key` | No | Optional temporary key for matching pre-numbered photos |
| `item_name` | **Yes** | Trim, 1–120 chars; case-insensitive duplicate suggestions, not arbitrary forced merges |
| `category` | No | Shop-defined free text, not hardcoded to any retail sector |
| `unit` | No | Default piece; choices piece, pack, box, kg, litre, metre, service |
| `selling_price_ghs` | **Yes** | Numeric, >=0, at most 2 decimal places; convert to integer pesewas |
| `cost_price_ghs` | No | Numeric >=0; hidden from unauthorized roles |
| `opening_qty` | No / CREATE ONLY | Numeric >=0, default 0; never resets existing item stock |
| `low_stock_qty` | No | Numeric >=0, default from profile |
| `barcode` | No | Preserve leading zeros, unique per shop where provided |
| `description` | No | Optional public text (no private details) |
| `status` | No | Active / Draft / Archived; default Active |
| `publish_online` | No | Yes / No; default **No** |
| `image_1_hero` | No | File name only, no temporary Google Photos URL |
| `image_2` | No | File name only |
| `image_3` | No | File name only |

`Stock Adjustments`: `item_ref`, `action` (Add/Remove/Count), `quantity`, `reason`, `effective_date`, `note`, `external_adjustment_key`. `Count` sets physical measured quantity by **creating an auditable difference movement**, not resetting stored history; manager-only. Duplicate adjustment keys must not apply twice. `service` item units may be marked non-stock-tracked; no forced negative stock.

Import always: file selected by operator -> header/schema validation -> column mapping & field errors -> duplicates and cross-shop checks -> count of adds/updates/skips -> preview -> authorized confirmation -> single local transaction or safe chunk checkpoints with rollback -> printable result and item↔photo mapping. Metadata update blank cells do **not** erase populated existing fields unless the user explicitly chooses `clear`. Exports retain stable item references. Never execute formula/macros from incoming spreadsheets, never treat spreadsheet text as executable code.

## 6. Storefront / public link specification

**Basic rule:** Private local inventory is the source of truth; online catalogue is a **deliberately published projection**, not a remotely editable master database.

- Owner gives explicit publication permission and chooses products/categories and public name. Only show public shop name, approved logo, intended contact, selected product name/description/price/unit/availability status, chosen photos, category, and **last published timestamp**. No staff names, purchase costs, stock counts by default, supplier data, debtors, receipts, transactions, device metadata or internal notes.
- Public site URL is a **configurable hosted URL with an owner-selected unique shop slug**; e.g. `https://<configured-host>/<shop-slug>` is illustrative, **not an assigned domain**.
- Owner can choose public availability visibility: `In stock` / `Low` / `Out of stock`, not precise stock unless explicitly authorized. On first publish and after changes, app builds sanitized snapshot with monotonic `publication_revision`, signs/authenticates upload, optimizes photos, then website renders responsive/mobile-first read-only catalogue.
- An offline change remains local and marked **“Not published yet.”** Site must show `Last updated: <timestamp>` and may display `Check availability with the shop` after staleness threshold. Do not pretend web availability is realtime if shop is disconnected. Unpublish requires connection; while offline present `Unpublish queued — site may remain visible until connected`.
- MVP does **not** process public purchases/payments or expose client debts. Optional `Call shop` / `WhatsApp shop` / `Enquire about item` uses operator-approved public contact and composes a message; shop contact only, no order promise.
- Restrict publication to authenticated owner/admin, validate `shop_id` boundaries on server, image/content limits, rate limiting, abusive content reporting, versioned snapshots and public cache invalidation. Token/session never embedded in site JavaScript.

## 7. Analytics and simple Decision Support System (DSS)

Only local, explainable calculations; no artificial “AI” predictions without adequate data.

| Card / insight | Calculation and action | Limit |
|---|---|---|
| Sales today / this week / month | Sum confirmed completed sale totals by local shop timezone; drill to receipt list | Count MoMo awaiting verification distinctly |
| Sales by payment method | Sum confirmed/recorded payment allocations by Cash, MoMo, Credit; distinguish amount **owed** from amount **received** | Never double-count credit collection as a fresh sale |
| Low / out-of-stock | on-hand <= owner reorder threshold; deep link to receiving stock | For P2P conflicts show “needs stock review” |
| Best sellers | Units or revenue sold in selectable last 7/30/90 days | Label metric and period |
| Slow/no sales | Items with no completed sales within X days, and in-stock quantity | Explicit “insufficient history” if new shop |
| Credit due / overdue | Sum open balances by due date; per-customer list | Missing due date => outstanding but not overdue |
| Gross margin (optional) | Sales less cost of goods sold **only for items with cost data**, with coverage percentage | Never label total sales as profit; exclude unsupported costs |
| Reorder suggestion | At/below threshold, suggested quantity using owner reorder target (optionally past sales rate later) | Advisory only; no automatic purchasing |

No unrelated gambling, crypto, SoOS openCoins, loans or financial-institution integrations in MVP.

## 8. Data model and invariants

Minimum entities:

- `Shop` (`shop_id`, public_slug?, profile, local_timezone `Africa/Accra`, currency `GHS`, settings, public_visible)
- `StaffUser`, `RoleAssignment`, `DeviceTrust`, `AuditEvent`
- `Item` (`item_id`, `shop_id`, `item_ref`, `photo_key?`, `category_id?`, names, sell/cost amounts in **pesewas**, unit, quantity_scale, low_stock_qty, status, publish flag)
- `ItemImage` (item_id, slot 1..3, local media hash/path, public object ref?, mime/size, order)
- `Category` (shop-defined), `StockMovement` (movement_id, item_id, signed quantity integer, type, reason, sale_id?, authorized_by, created_at, idempotency key)
- `Sale` (sale_id, receipt_no, status, amount subtotal/tax/discount/final integer pesewas, shop_id, device_id, created_by, time, reversal_of?)
- `SaleLine` (item_id, **item_name/unit/price snapshot**, quantity scaled int, discounted line total)
- `PaymentAllocation` (sale_id, customer?, method `cash|momo|credit`, amount integer pesewas, verification status, reference, collection_id?)
- `Customer` (shop_id, display name, phone?, permission, notes), `CreditEntry` (sale_id/payment_id, customer_id, signed amount, due_at?, idempotency key)
- `SyncEvent` / `PeerState` (monotonic local sequence, device_id, event_id, hash, ack, conflict status)
- `PublicationSnapshot`, `InventoryImportBatch`, `RefReservation`

**Atomic invariants:** `sum(line totals) == sale total` after recorded discounts; `sale total == confirmed payments + accepted credit + explicitly pending MoMo allocations`; pending MoMo is **not received cash** and must later transition to confirmed or be resolved; stock movement and sale committed together; a customer payment reduces debt without changing original sales revenue; each stock movement applied once; each image slot unique; up to three images; same `item_ref` cannot belong to two items in same shop; currency integer pesewas; fractional quantity integer scale; actions audited; no cross-shop IDs accessible.

**Unit of measure:** default piece; configurable decimal precision for measured stock (kg/litre/metre); define one canonical base quantity scale per item before first movement. Changing unit/scale after activity needs authorized migration/adjustment.

## 9. Offline-first storage, P2P sharing and conflict rules

- All CRUD, sales, stock, credit payments, analytics queries, import and secure backup operate locally without internet; use a tested **encrypted-at-rest SQLite-compatible data layer** with keys protected by platform secure storage. No network dependency on opening the app.
- Local repository is sole UI source of truth. Write local transaction + append durable sync event; synchronization is best effort and does not roll back legitimate offline sales.
- **Version 1 operational model:** one **primary inventory-authority device** owns item reference allocation, item metadata changes and public publishing. Other paired devices may sync authorized data, view, record sales/collections if their roles allow and edit only explicitly permitted fields. Item creations on peers while disconnected remain **drafts pending reference assignment**; they must not claim final `OS-000nnn` numbers or public photos until primary assigns.
- Transport: start with trusted same-local-network Wi-Fi/hotspot discovery or manual address + QR short-lived pairing code; authenticate peer, encrypt transfer, limit to assigned shop, replicate event envelopes and required product thumbnails. Bluetooth/Wi-Fi Direct are optional follow-on, **not assumed working merely because Flutter exists**.
- **Concurrent offline sale limitation:** two devices may each sell from the same stale available quantity. On sync, never quietly drop a valid sale or rewrite history. Merge immutable unique sale/stock events by ids, detect overdraw/negative availability, mark `Stock needs review`, reconcile via authorized stock count and audit. Do not claim impossible strong cross-device stock guarantees while separated.
- Customer credit payments and payment confirmations are idempotent by immutable transaction id, with duplicate reference review. Metadata concurrent edits resolved with explicit owner review; not blindly last-writer-wins for prices, permissions or credit.
- Sync statuses: `On this device`, `Waiting to share`, `Sharing`, `Up to date with [device]`, `Needs review`, `Disconnected`. Provide manual retry, peer last-seen, and revocation.
- Full encrypted backup/export/import: authorized only, KDF/key protocol, integrity check, versioned schema, shop identity check, preview and rollback. Never represent ordinary unencrypted file export as secure backup. All role checks enforced server-side for publication and repository-side for local use, not just hidden UI.

## 10. Role based access (baseline permissions)

| Action | Owner | Manager | Cashier | Stock clerk | Viewer |
|---|---|---|---|---|---|
| View product availability | Yes | Yes | Yes | Yes | Yes |
| Create/edit items and prices | Yes | Yes | No | **Quantity only** | No |
| Perform sales | Yes | Yes | Yes | No | No |
| Record credit sale | Yes | Yes | Configurable | No | No |
| Receive credit payment | Yes | Yes | Configurable | No | No |
| View customer debts | Yes | Yes | Assigned only | No | No |
| View purchase cost / profit | Yes | Yes (optional) | No | No | No |
| Adjust physical count | Yes | Yes | No | Yes with audit | No |
| Staff permissions/device pairing | Yes | No | No | No | No |
| Publish public catalogue | Yes | Optional explicit delegation | No | No | No |
| Full backup/restore/export debtors | Yes | Explicit delegation only | No | No | No |

Access enforced on service/domain and export/search boundaries. Shop isolation mandatory. Owner can choose fewer active roles in a one-person shop.

## 11. Error handling, privacy & performance

- Target older devices and intermittent network: fast launch without remote calls, locally indexed search, item list pagination/virtualization, image thumbnails not full images in grids, local draft autosave, good empty states, actionable errors.
- Lock local user sessions, encrypt customer phones and payment references at rest via secured database; minimize PII in logs/receipts and never upload credit books to the public storefront.
- Confirm destructive actions and item removals; provide undo where safe. Archiving instead of destructive deletion for referenced items/customers.
- Support GHS prices and phone entry without mandating Ghana-only phone syntax for customers without phone.
- No invented receipt taxation/mandatory electronic fiscal compliance. Taxes are owner-defined configuration until requirements have been independently validated.
- Operational shop data should be used for analytics strictly within that shop. No third-party analytics collection by default.

## 12. Implementation sequence (AI coding-agent work orders)

**P0 Foundation:** check monorepo, create app + `AGENTS.md`, reuse shared packages, four-tab shell and realistic seed/demo only; no fake “secure” indicators. Confirm Flutter builds/tests.

**P1 Local inventory & photo slots:** encrypted local DB infrastructure, item CRUD, categories, quantities, stock movement audit, serial reservation, numbered image import (0–3). Test restart persistence, duplicates and rollback.

**P2 Checkout & credit:** sales carts, atomic sale + stock, cash/MoMo/credit and partial split, customer ledger, repayments, reversals, usable receipt view. Test payment and stock invariants.

**P3 Settings/security/portability:** shop profile including fast logo, authenticated staff with real RBAC, encrypted backup/restore, XLSX/CSV import/export with previews, P2P pairing/sync, conflict review. Without encryption or authorization tests, block real deployment.

**P4 OpenShop public site:** publish projection, approvals, public URL/slug, inventory categories/hero images, stale state, unpublish, shop isolation, production hosting setup. Do not claim link is live until hosted.

**P5 Insights/polish:** actionable rules-based local analytics/DSS, accessibility testing (including 200% scale), low-end performance, non-technical tester walkthrough, release checklist.

Agent implements vertical slices one by one with tests; do not skip P3 security claims or simulate nonfunctional synchronization. An entirely demo-only prototype must be clearly marked **DEMO — NO REAL CUSTOMER DATA**.

## 13. Definition of done / executable acceptance scenarios

1. Airplane mode: create product, receive 8 pcs, sell 3 cash => on-hand 5 after app restart, local receipt; no network calls required.
2. Sell 2 items, pay GH₵10 cash and GH₵15 on credit => exactly one sale, two payment allocations, debt GH₵15, stock reduced once; later collecting GH₵5 leaves debt GH₵10 without a new sale.
3. Record MoMo reference but not verified => clearly pending; cannot silently label money as received.
4. Mark sale as reversed => auditable stock restoration, payment/credit correction, original receipt retained.
5. Two items may share display name but NOT item_ref; re-import same adjustment key does not double-add stock.
6. Add fourth photo => blocked with clear replace/remove instructions; slot 1 always hero.
7. Import 30 Excel rows with two invalid prices => preview reports exact rows; no partial silent corruption; user corrects and retries.
8. Export numbered template then import image files `OS-000001-1.jpg`, `OS-000001-2.jpg` => linked to correct item without typing the product name twice.
9. Offline catalogue change => live public site still reflects **last published** snapshot, owner app shows pending; site shows dated availability; no direct cross-store access.
10. User with `Cashier` role cannot access cost, staff settings, full credits, customer export or publish endpoints even via altered navigation/query.
11. Two peer devices disconnected both sell last item => sync flags inventory review; neither sale silently disappears; owner resolves with audited count.
12. Font size 200% and small screen: all 4 bottom tabs readable and tappable; Settings always reachable; red selected indicator is not color-only.
13. Backups are actually encrypted, tampered backup fails restore safely, wrong-shop restore is rejected/explicitly reconciled; revoked peer cannot resync.
14. Public site shows only owner-approved name, product data and contact, never customer/ledger/supplier or purchase-cost fields.

## 14. Explicit out-of-scope for v1

- Online customer shopping cart/checkout, delivery orchestration, public MoMo payment gateway, accounting general ledger, payroll, supplier purchase-order automation, bank reconciliation, AI forecasting, automatic WhatsApp blasting, unlimited photos, remote Google Photos albums as image CDN, multi-branch stock consolidation, and guaranteed realtime shared stock while disconnected.

## Reference notes (nonbinding to implementation versions)

- Flutter official offline-first guide: https://docs.flutter.dev/app-architecture/design-patterns/offline-first
- Google Photos API release notes (2025 access restrictions): https://developers.google.com/photos/support/release-notes
- Google Photos base URL caching / temporary URLs: https://developers.google.com/photos/overview/best-practices

**Product owner's guiding principle:** As simple as possible for an older local shopkeeper, but correct on money, stock, identity, and sharing.

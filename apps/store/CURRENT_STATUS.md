# Store App — Current Status

**Application:** Store (Point of Sale, Stock & Credit Book)  
**Target Domain:** `store.godsway-sackey.org` (Pages: `gs-store.pages.dev`)  
**Location:** `apps/store`  
**Current Milestone:** Production-Ready PWA Foundation  
**Last Updated:** November 2026  

---

## 1. Executive Summary

Store is a fast, responsive, offline-first point-of-sale (POS), inventory, and debt management application built for independent retail shops, pharmacies, corner groceries, and market stalls. It delivers rapid product lookups, cart checkout, thermal-style receipts, stock-in receiving, and customer credit ledger tracking without monthly SaaS fees or mandatory cloud accounts.

All operations persist in device persistent storage via `GsOfflineDatabase` (`gs_db_gs-store` with Web IndexedDB and local file storage on desktop/mobile), encrypted with AES-256-GCM. Boots into clean production mode without dummy data by default, with an optional administrator sample catalogue loader for evaluation. Incorporates PBKDF2 PIN hashing, module-level RBAC (`GsRole.storeAdmin`, `storeCashier`, `storeStockKeeper`, `storeCreditOfficer`), audited ledger reversals (`reverseExpense`, `reverseOtherIncome`), and `GsCloudAccountPanel` for optional sync.

---

## 2. Feature Completeness Audit

| Feature Area | Implementation Status | Completeness | Details |
|---|---|---|---|
| **Authentication & Shifts** | Complete | 100% | Screen 2 6-digit PIN keypad layout, PBKDF2 hashing, 5-attempt brute-force lockout, Ghana terms agreement checkbox, multi-role permissions (`storeAdmin`, `storeCashier`, `storeStockKeeper`, `storeCreditOfficer`). Full Shift Management dialog with float amount, cash count, variance calculation, and shift reports. |
| **Navigation & Layout** | Complete | 100% | Exactly 4 bottom tabs (`Home`, `Sell`, `Stock`, `Credit`) via `GsBottomNav` (>=92sp height, >=34sp icons, >=15sp text, active high-contrast `#B42318` marker). Settings accessible as top-bar header action. Fully responsive at 200% text scale. |
| **Point of Sale (Sell)** | Operational Foundation | 90% | Product catalog with category pills and search filter; Cart management with quantity modifiers; Cash, Mobile Money (MoMo QR & reference prompt), Bank Transfer, and Customer Credit payment methods. Instant POS receipt rendering with SHA-256 security hash, printable view, and shareable text. |
| **Inventory & Stock** | Operational Foundation | 90% | Product SKU, category, cost pesewas, selling price pesewas, reorder thresholds; Stock-in receiving workflows; Stock adjustments with reason codes (damage, loss, shrinkage, expiration, count audit); Low stock alerts; Duplicate CSV product import detection. |
| **Credit Book (Debt)** | Operational Foundation | 95% | Customer credit ledger; track customer names, phone numbers, total debt balance; log new credit sales with due dates; record partial or full debt repayments with receipt generation; overdue debt indicators. |
| **Financial Insights & Cashbook** | Operational Foundation | 90% | Daily gross sales, net profit calculations in integer pesewas, cash vs MoMo breakdown, inventory turnover highlights. Audited financial adjustments via ledger reversals (`reverseExpense`, `reverseOtherIncome`) with reason codes. |
| **Backup & Data Portability** | Complete | 100% | Authenticated AES-256-GCM encrypted JSON state export/import (`.gsbackup.json`) with rollback snapshots and SHA-256 checksums. CSV exports for Products, Sales, and Credit Book with formula injection protection. |
| **Offline Persistence** | Complete | 100% | Production persistent storage via `GsOfflineDatabase` (`gs_db_gs-store`). Zero data loss on refresh. Clean production boot (`seedSampleData: false`) with optional sample loader. |
| **Cloud Account & Sync** | Operational Foundation | 85% | `GsCloudAccountPanel` integrated with Firebase Authentication (`geesackey-2`) and `gs-api` backend. Outbox queue ready for sync dispatch. |
| **Deployment & PWA** | Ready for Deployment | 100% | Cloudflare Pages configuration targeting `gs-store.pages.dev` with custom subdomain `store.godsway-sackey.org`. Pre-caching Service Worker (`gs-sw.js`) and PWA web manifest. |
| **Hardware Printer Interop** | Mocked / Canvas | 35% | Thermal receipts rendered via Flutter canvas widgets and shareable text. Direct ESC/POS Bluetooth/USB protocol driver is planned for Phase 2. |
| **Barcode Scanning** | Semi-Manual | 40% | Supports physical USB barcode scanner keystroke input and text search, but lacks embedded live camera scanner (ZXing/ML Kit). |

---

## 3. Known Limitations & Technical Debt

1. **Direct Thermal Printing**: Receipts render in-app and print via browser system dialog; direct one-click ESC/POS printing to 58mm/80mm Bluetooth hardware requires native plugins.
2. **Camera Barcode Scanner**: Attendants currently type SKUs or use USB scanners; live mobile camera barcode scanning is scheduled for Phase 2.
3. **Multi-Batch Expiration**: Products have cost and price, but lack multi-batch tracking with expiration dates (critical for retail chemists and perishable food).

---

## 4. Verification & Testing

- Automated tests in `test/shop_store_test.dart`, `test/pos_receipt_test.dart`, and `test/app_smoke_test.dart` pass 24/24 test cases.
- Validates shift float tracking, inventory adjustments, POS receipt hash generation, customer credit payments, integer pesewas currency math, audited ledger reversals, and 200% text scale navigation.
- Repository structure conforms to `scripts/verify_structure.py`.

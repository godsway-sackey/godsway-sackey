# Store App — Roadmap to Full Completion

**Application:** Store (Point of Sale, Stock & Credit Book)  
**Target Domain:** `store.godsway-sackey.org` (Pages: `gs-store.pages.dev`)  
**Location:** `apps/store`  
**Target Maturity:** Production-Grade Retail POS & Inventory Engine  

---

## 1. Vision & Strategic Direction

Transform Store into a high-speed, battle-tested retail workstation that runs effortlessly on inexpensive Android phones, tablets, or desktop PCs. It will withstand erratic power and network blackouts, support real thermal printers and barcode scanners, track credit debts meticulously, and provide shop owners with watertight inventory accounting.

---

## 2. Phased Development Plan

```mermaid
flowchart LR
    P1["Phase 1: Persistent Offline Storage (Done)"] --> P2["Phase 2: ESC/POS Thermal Printing & Camera Scanner"]
    P2 --> P3["Phase 3: Batches, Expiration & Supplier Orders"]
    P3 --> P4["Phase 4: Multi-Terminal Wi-Fi Sync & Analytics"]
```

### Phase 1: Persistent Local Storage Engine (Completed ✓)
- **Persistent Database Layer (Done ✓)**:
  - Upgraded to `GsOfflineDatabase` (`gs_db_gs-store`) with Web IndexedDB and AES-256-GCM vault encryption.
  - Clean production startup (`seedSampleData: false`) with optional admin sample catalogue loader.
  - PBKDF2-HMAC-SHA256 PIN hashing with brute-force lockout.
  - Multi-role permissions (`storeAdmin`, `storeCashier`, `storeStockKeeper`, `storeCreditOfficer`) with module gates.
  - Audited ledger reversals (`reverseExpense`, `reverseOtherIncome`) preserving financial auditability.
  - `GsCloudAccountPanel` for Firebase Authentication (`geesackey-2`) and backend sync outbox.
- **PWA Deployment Configuration (Done ✓)**:
  - Cloudflare Pages configuration template aligned to `name = "gs-store"`, `APP_SUBDOMAIN = "store.godsway-sackey.org"`, and `PAGES_DOMAIN = "gs-store.pages.dev"`.
  - Cache-first Service Worker (`gs-sw.js`) and PWA web manifest.

### Phase 2: Hardware Printing & Fast Camera Barcode Scanner
- **Direct ESC/POS Thermal Printing**:
  - Implement native Bluetooth Low Energy (BLE), Classic Bluetooth, and USB ESC/POS thermal printer driver.
  - Support standard 58mm and 80mm paper widths with automatic paper cutter triggers and cash drawer kicks (`ESC p 0 25 250`).
  - Pre-render monochrome raster graphics for crisp shop logo printing on receipts.
- **Embedded Camera Barcode Scanner**:
  - Integrate live camera barcode stream scanning (EAN-13, UPC-A, Code 128, QR Code) with continuous scan mode for rapid checkout.

### Phase 3: Batches, Expiration Dates & Supplier Orders
- **Batch & Expiry Date Management**:
  - Multiple inventory batches per product with independent expiration dates and purchase costs.
  - Automated First-Expired, First-Out (FEFO) / FIFO picking recommendations.
  - "Expiring Soon" dashboard alert (30, 60, 90-day warning horizons) to enable promotional discounting before stock loss.
- **Supplier Purchasing & Stock-In**:
  - Purchase order creation and receiving workflow against suppliers.
  - Automatic calculation of weighted average unit cost on receiving new stock.

### Phase 4: Multi-Terminal Wi-Fi Sync & Cloud Backup
- **Local Wi-Fi Multi-Cashier Sync**:
  - Allow 2–5 cashier mobile phones to checkout simultaneously while synchronizing inventory levels and sales logs to a master shopkeeper tablet over local Wi-Fi without internet.
- **Customer SMS Debt Reminders**:
  - One-tap WhatsApp / SMS payment reminder with outstanding balance and MoMo payment instructions.
- **End-of-Day PDF Reconciliation**:
  - Daily audit sheet export comparing cashier shift floats, recorded sales, actual cash counted, and credit balance changes.

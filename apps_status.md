# Godsway Sackey Application Platform — Consolidated Status & Gap Analysis Report

> **Current scope correction — 2026-11-03:** This report contains historical, now-obsolete statements about dual-mode Wealth, MoMo quick-dial/trustee features, and test counts. The current source splits Wealth (pension/tax, blue, `apps/wealth`) and SmartSusu (savings, emerald, `apps/smartsusu`) into independent PWAs at `/wealth/` and `/smartsusu/` in the nine-app hub. Neither currently provides guaranteed returns or durable goal-record storage. For current facts use `docs/FINANCE_APP_SPLIT_SPEC.md`, the app-level `CURRENT_STATUS.md`, and CI results rather than the historical completion percentages below.

**Document:** Portfolio Applications Status & Gap Audit  
**Author:** Godsway Sackey Software Portfolio Engineering  
**Date:** November 2026  
**Repository:** `/Users/gee/Projects/godsway-sackey`  
**Automated Verification:** 125 Automated Tests Passing (0 Failures, 0 Regressions)  
**Verification Script:** `python3 scripts/verify_structure.py` &rarr; **PASS**  

---

## 1. Executive Summary & Architectural Posture

This document provides an exhaustive, forensic review of the operational status, feature completeness, architectural maturity, security posture, and developmental gaps across the entire **Godsway Sackey** application portfolio.

The portfolio is engineered around an **uncompromising offline-first, PWA-first architecture** designed for community administrators, small retail proprietors, independent researchers, and primary care health workers across Ghana and the Global South.

```mermaid
flowchart TD
    subgraph SharedCore["Shared Local Packages & Infrastructure"]
        GS_BRAND["packages/gs_brand<br/>Design Tokens & Themes"]
        GS_STORAGE["packages/gs_storage<br/>IndexedDB & AES-256 Vault"]
        GS_ADMIN["packages/gs_admin<br/>PBKDF2 PIN, RBAC, Backup & Auth"]
        GS_UI["packages/gs_ui<br/>Accessible GsBottomNav 2–4 Tabs"]
    end

    subgraph Tier1["Tier 1: Production-Ready PWAs"]
        CHURCH["Church (gs-church)<br/>church.godsway-sackey.org<br/>IndexedDB | Reversals | 18 Tests"]
        STORE["Store (gs-store)<br/>store.godsway-sackey.org<br/>IndexedDB | Shifts | 24 Tests"]
    end

    subgraph Tier2["Tier 2: Operational Prototypes"]
        WEALTH["Wealth (gs-wealth)<br/>wealth.godsway-sackey.org<br/>Susu & Pension | 13 Tests"]
        EXTRACT["Extract (gs-extract)<br/>extract.godsway-sackey.org<br/>Doc Reconstruction | 23 Tests"]
    end

    subgraph Tier3["Tier 3: Guarded & Demonstration"]
        QUALICODE["QualiCode (gs-qualicode)<br/>qualicode.godsway-sackey.org<br/>Gated CAQDAS | 7 Tests"]
        EMR["EMR (gs-emr)<br/>emr.godsway-sackey.org<br/>Synthetic Demo | 18 Tests"]
    end

    subgraph Tier4["Tier 4: Private Control Plane"]
        CONSOLE["GS Console (gs-console)<br/>console.godsway-sackey.org<br/>Owner CRM & Licensing | 3 Tests"]
    end

    subgraph Backend["Shared Cloud Backend"]
        API["Worker: gs-api.geesackey.workers.dev"]
        D1[("Cloudflare D1: gs-core")]
        FIREBASE["Firebase Auth: geesackey-2"]
    end

    SharedCore --> Tier1
    SharedCore --> Tier2
    SharedCore --> Tier3
    SharedCore --> Tier4
    Tier1 -. Optional Sync .-> API
    Tier2 -. Optional Sync .-> API
    Tier4 == Fail-Closed Owner Admin ==> API
    API --> D1
    API --> FIREBASE
```

### Key Architectural Milestones Achieved:
1. **Durable Local Storage Engine (`packages/gs_storage`)**: Eliminated memory resets and vulnerable plaintext storage on Web by providing `GsOfflineDatabase` backed by browser IndexedDB (`gs_db_<appId>`) and native files, wrapped in AES-256-GCM encryption.
2. **Hardened Security & Data Portability (`packages/gs_admin`)**: Landed PBKDF2-HMAC-SHA256 PIN hashing, 5-attempt brute-force lockout, granular role-based module gates (`canAccessModule`), authenticated `.gsbackup.json` exports with preflight rollback snapshots and SHA-256 checksums, and CSV injection formula neutralization.
3. **Dedicated Backend Worker (`services/gs-api`)**: Deployed `https://gs-api.geesackey.workers.dev` connected to Cloudflare D1 database `gs-core` (`WEUR` region), supporting client outbox sync, device activation, license issuance, and fail-closed owner authorization.
4. **Canonical Privacy Policy (Section 8)**: Deployed to `https://godsway-sackey.org/privacy-policy/` explicitly detailing edge analytics, IndexedDB persistence, Service Worker caching, and Firebase Auth tokens.

---

## 2. Per-Application Audit & Gap Analysis

Every application in the portfolio is evaluated below across its user-facing scope, technical foundation, test coverage, feature completeness, and identified gaps.

---

### App 1: Church (`apps/church`)
* **User-Facing Name:** Church (Member, Visitor, Attendance & Cashbook Management)
* **Canonical App ID:** `gs-church`
* **Target Domain:** `church.godsway-sackey.org` (Cloudflare Pages: `gs-church.pages.dev`)
* **Maturity Rating:** **Production-Ready PWA Foundation (95% Ready)**
* **Automated Test Coverage:** **18/18 tests pass** (`test/store_test.dart`, `test/app_smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | 6-digit PIN pad, PBKDF2-HMAC-SHA256 hashing, 5-attempt lockout, role-based presets (`churchPastor`, `churchTreasurer`, `churchSecretary`, `churchUsher`). |
| **Navigation & UI** | Complete | 100% | Exactly 4 bottom tabs (`Home`, `People`, `Attendance`, `Finance`) via `GsBottomNav` (>=92sp height, >=34sp icons, >=15sp text, active high-contrast `#B42318` marker). Header Settings. Responsive at 200% text scale. |
| **Congregation Registry** | Complete | 95% | Member profiles, Ghana 10-digit phone validation, address, baptismal status, duplicate CSV detection. |
| **Visitor Retention** | Complete | 95% | Independent visitor register; 1-click visitor-to-member conversion preserving historical attendance logs. |
| **Meeting Attendance** | Complete | 95% | Service selector (Sunday, Midweek, Youth), 1 mark per person per meeting, historical attendance rate tracking. |
| **Cashbook & Ledgers** | Complete | 95% | Double-entry cashbook in **integer pesewas**. Reversal-based correction model (`reverseTransaction`) preserving audit trails. Module access gate. |
| **Offline Persistence** | Complete | 100% | `GsOfflineDatabase` (`gs_db_gs-church`) with Web IndexedDB and AES-256-GCM encryption. Zero data loss across reloads. |
| **Data Portability** | Complete | 100% | Encrypted `.gsbackup.json` export/import with preflight rollback. Full CSV exports for Members, Attendance, and Cashbook. |
| **Cloud Sync Hook** | Complete | 85% | `GsCloudAccountPanel` integrated with Firebase Auth (`geesackey-2`) and `gs-api` outbox sync. |
| **Pastoral Follow-Up** | Missing | 0% | No automated SMS/WhatsApp templates for first-time visitor greetings or pastoral welfare reminders. |
| **Tithe Envelopes** | Missing | 10% | Lacks envelope numbering system linked to individual member contribution statements. |

#### Identified Technical & Functional Gaps:
1. **SMS/WhatsApp Gateway**: No direct gateway integration to dispatch automatic SMS greetings to visitors on Day 1.
2. **Tithe Envelope Tracking**: Currently records general tithe income; needs member-linked envelope numbering for annual contribution certificates.
3. **Local Wi-Fi Peer Sync**: Collaboration between pastor and treasurer currently relies on cloud sync or file import; local subnet sync is needed for internet-blackout areas.

---

### App 2: Store (`apps/store`)
* **User-Facing Name:** Store (Point of Sale, Stock & Credit Book)
* **Canonical App ID:** `gs-store`
* **Target Domain:** `store.godsway-sackey.org` (Cloudflare Pages: `gs-store.pages.dev`)
* **Maturity Rating:** **Production-Ready PWA Foundation (92% Ready)**
* **Automated Test Coverage:** **24/24 tests pass** (`test/shop_store_test.dart`, `test/pos_receipt_test.dart`, `test/app_smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | 6-digit PIN pad, PBKDF2 hashing, 5-attempt lockout, role-based presets (`storeAdmin`, `storeCashier`, `storeStockKeeper`, `storeCreditOfficer`). |
| **Navigation & UI** | Complete | 100% | Exactly 4 bottom tabs (`Home`, `Sell`, `Stock`, `Credit`) via `GsBottomNav`. Header Settings. Responsive at 200% text scale. |
| **Point of Sale (Sell)** | Complete | 95% | Rapid category search, cart modifiers, multiple tenders (Cash, MoMo with QR reference, Credit, Bank). POS receipt with SHA-256 audit hash. |
| **Shift Management** | Complete | 100% | Shift open with opening float, shift close with physical cash count, variance calculation, cashier shift reports. |
| **Inventory & Stock** | Complete | 90% | SKU tracking, integer pesewas cost and retail prices, stock adjustments with reason codes (damage, loss, count audit), low stock warnings. |
| **Customer Credit Book** | Complete | 95% | Customer debt ledger, due date tracking, partial and full debt repayments with receipt issuance, overdue flags. |
| **Financial Insights** | Complete | 90% | Daily gross sales, net profit in integer pesewas, cash vs MoMo breakdown, audited expense/income reversals (`reverseExpense`, `reverseOtherIncome`). |
| **Offline Persistence** | Complete | 100% | `GsOfflineDatabase` (`gs_db_gs-store`) with Web IndexedDB and AES-256-GCM encryption. Clean production boot (`seedSampleData: false`) with optional sample loader. |
| **Data Portability** | Complete | 100% | Encrypted `.gsbackup.json` export/import with preflight rollback. Full CSV exports for Products, Sales, and Credit Book. |
| **Cloud Sync Hook** | Complete | 85% | `GsCloudAccountPanel` integrated with Firebase Auth (`geesackey-2`) and `gs-api` outbox sync. |
| **Hardware Printing** | Incomplete | 35% | Renders visual thermal receipts and system print dialog; direct ESC/POS Bluetooth thermal printing driver not yet embedded. |
| **Barcode Scanning** | Semi-Manual | 40% | Supports physical USB scanner keystrokes and text search; live camera barcode scanner (ZXing/ML Kit) not yet integrated. |

#### Identified Technical & Functional Gaps:
1. **Direct Thermal Printing (ESC/POS)**: Requires native Bluetooth Low Energy / USB ESC/POS driver to kick cash drawers and print directly to 58mm/80mm thermal printers without browser dialogs.
2. **Camera Barcode Scanning**: Requires embedded camera scanner for rapid mobile cashier checkouts.
3. **Multi-Batch & Expiration Dates**: Products lack multi-batch cost tracking and expiration date alerts (vital for pharmacies and food stores).

---

### App 3: Wealth (`apps/wealth`)
* **User-Facing Name:** Wealth (Informal Susu Wealth Builder & Pension Tax Planner)
* **Canonical App ID:** `gs-wealth`
* **Target Domain:** `wealth.godsway-sackey.org` (Cloudflare Pages: `gs-wealth.pages.dev`)
* **Maturity Rating:** **Working Prototype / Operational Foundation (80% Ready)**
* **Automated Test Coverage:** **13/13 tests pass** (`test/calculator_test.dart`, `test/wealth_store_test.dart`, `test/app_smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | 6-digit PIN pad, Ghana terms agreement checkbox, local lead telemetry consent. |
| **Navigation & UI** | Complete | 100% | Exactly 4 bottom tabs (`Growth`, `Goals`, `Planner`, `Advisors`) via `GsBottomNav`. Header Settings. Responsive at 200% text scale. |
| **Dual Mode Switcher** | Complete | 100% | Seamless toggle between **Susu Wealth Builder** (informal) and **Pension Tax Planner** (formal salaried) with dedicated visual styling. |
| **Susu Wealth Engine** | Complete | 95% | Micro-savings compound calculator, frequency (daily/weekly/monthly), integer pesewas math, capital vs interest forecast. |
| **Pension Tax Engine** | Complete | 95% | 2026 Ghana GRA progressive PAYE income tax brackets, Tier 3 voluntary contribution tax shield (up to 16.5% cap), monthly tax cut calculation, age 60 nest egg forecast. |
| **Trustee Quick Dial** | Complete | 90% | Dynamic MoMo Quick Dial card (`*714*333#`) appears when user selects an enrolled trustee company in Settings; privacy-shielded advisor contact. |
| **Advisory Lead Flow** | Complete | 85% | Local lead logging and non-blocking telemetry dispatch to backend for consultant follow-up. |
| **Offline Persistence** | Incomplete | 30% | Currently operates in-memory via `WealthStore`. Saved goals and selected trustee reset upon browser reload unless exported. |
| **Payment Execution** | Mocked | 35% | Displays USSD code with copy button; lacks direct `tel:*714*333%23` platform dialer intent launch and GhQR payment verification. |
| **Trustee API Connect** | Missing | 0% | Does not connect to live corporate trustee APIs (Axis, Enterprise, Petra, Databank) for read-only statement fetching. |

#### Identified Technical & Functional Gaps:
1. **Storage Migration to `GsOfflineDatabase`**: `WealthStore` must be migrated from in-memory lists to `GsOfflineDatabase` (`gs_db_gs-wealth`) to persist saved goals, custom contribution schedules, and enrolled trustees.
2. **Native Phone Dialer Intent**: Tapping the MoMo Quick Dial card should trigger `tel:*714*333%23` directly on mobile devices.
3. **Inflation-Adjusted Purchasing Power**: Add a toggle comparing nominal cedi returns against Bank of Ghana historical inflation (15–20%) to show real purchasing power.

---

### App 4: Extract (`apps/extract`)
* **User-Facing Name:** Extract (Document Metadata Extraction & Record Processing)
* **Canonical App ID:** `gs-extract`
* **Target Domain:** `extract.godsway-sackey.org` (Cloudflare Pages: `gs-extract.pages.dev`)
* **Maturity Rating:** **Working Prototype / Operational Foundation (75% Ready)**
* **Automated Test Coverage:** **23/23 tests pass** (`test/domain_test.dart`, `test/app_smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | 6-digit PIN pad, Ghana data protection agreement checkbox, administrator session profile. |
| **Navigation & UI** | Complete | 100% | Exactly 3 bottom tabs (`Capture`, `Review`, `Records`) via `GsBottomNav`. Header Settings. Responsive at 200% text scale. |
| **Document Profiles** | Complete | 90% | Pre-bundled extraction profiles for Ghana Health line lists, invoices, receipts, and national IDs. |
| **Tabular Review Grid** | Complete | 90% | Line-by-line review, confidence scoring (High/Med/Low), in-place correction, row state machine (`captured` &rarr; `reconstructed` &rarr; `reviewed` &rarr; `exported`). |
| **Field Validation** | Complete | 85% | Rule-based validators for dates, integer amounts, Ghana phone numbers, and required columns. |
| **Export Formats** | Complete | 95% | Export to CSV, JSON, and Markdown tables with export audit logging (timestamp, user, job ID). |
| **Embedded Local OCR** | Incomplete | 25% | Uses `UnavailableOcrEngine` with manual text paste fallback; on-device WASM Tesseract or ML Kit is not yet embedded. |
| **Offline Persistence** | Incomplete | 30% | Currently operates in-memory via `ExtractStore`. Captured jobs disappear upon page refresh unless exported. |
| **Visual Bounding Boxes** | Missing | 20% | UI lacks split-screen overlay highlighting scanned image bounding boxes corresponding to tabular cells. |
| **Visual Template Studio** | Missing | 10% | No drag-and-drop tool to draw bounding boxes on new blank paper forms; profiles currently require Dart code. |

#### Identified Technical & Functional Gaps:
1. **Storage Migration to `GsOfflineDatabase`**: `ExtractStore` must be migrated to `GsOfflineDatabase` (`gs_db_gs-extract`) to retain scanned jobs, images, and in-progress tabular reviews across restarts.
2. **On-Device OCR Integration**: Embed WebAssembly Tesseract.js (on Web) and Google ML Kit (on native) to deliver true zero-network image-to-text extraction.
3. **Split-Screen Cell Snapping**: Interactive canvas showing original document image on the left and data table on the right with cell-to-image highlight snapping.

---

### App 5: QualiCode (`apps/qualicode`)
* **User-Facing Name:** QualiCode (Qualitative Research & Survey Codebook Management)
* **Canonical App ID:** `gs-qualicode`
* **Target Domain:** `qualicode.godsway-sackey.org` (Cloudflare Pages: `gs-qualicode.pages.dev`)
* **Maturity Rating:** **Architectural Foundation / Prototype Shell (45% Ready)**
* **Automated Test Coverage:** **7/7 tests pass** (`test/session_setup_test.dart`, `test/vault_cipher_test.dart`, `test/app_smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | 6-digit PIN pad, Ghana research ethics agreement checkbox, session isolation model. |
| **Navigation & Brand** | Complete | 100% | Exactly 4 bottom tabs (`Projects`, `Data`, `Coding`, `Analysis`) via `GsBottomNav`. Header Settings. Responsive at 200% text scale. |
| **Project Setup** | Complete | 85% | Project creation (Title, Study Type [IDI, FGD, Mixed], Methodological Approach [Codebook Thematic, Reflexive, Framework]). |
| **Cryptographic Envelope** | Complete | 85% | `VaultCipher` unit-tested with AES-256 GCM authenticated encryption for portable session export. |
| **Data Workspace** | Guarded | 15% | Gated with `_UnavailableFeaturePage`. Transcript importing, audio playback, and storage are disabled until audited storage lands. |
| **Coding Workspace** | Guarded | 10% | Gated with `_UnavailableFeaturePage`. Text segment selection, code assignment, and coding stripes are not yet interactive. |
| **Codebook Manager** | Incomplete | 20% | Code taxonomy structures defined, but visual tree editor (inclusion/exclusion criteria, exemplar quotes) not yet built. |
| **Analysis & Matrix** | Guarded | 10% | Gated with `_UnavailableFeaturePage`. Framework synthesis matrix unavailable. |
| **REFI-QDA Interop** | Missing | 0% | No REFI-QDA Codebook XML (`.qdc`) or Project (`.qdpx`) import/export. |

#### Identified Technical & Functional Gaps:
1. **Interactive Text Coding Canvas**: Build fluid text selection and coding stripe margin visualization for desktop and touch devices.
2. **Encrypted Source Vault (`GsOfflineDatabase`)**: Persist sensitive informant transcripts and audio files locally in `gs_db_gs-qualicode` with AES-256-GCM encryption.
3. **Visual Codebook Manager**: Hierarchical code tree editor with operational definitions, inclusion/exclusion criteria, and exemplar quotes.
4. **Inter-Coder Reliability**: Multi-coder agreement scoring (Cohen's Kappa) for academic research rigor.

---

### App 6: EMR (`apps/emr`)
* **User-Facing Name:** EMR (Primary Healthcare Electronic Medical Records & GHS Registers)
* **Canonical App ID:** `gs-emr`
* **Target Domain:** `emr.godsway-sackey.org` (Cloudflare Pages: `gs-emr.pages.dev`)
* **Maturity Rating:** **Working Prototype / Synthetic Demonstration Mode (80% Ready)**
* **Automated Test Coverage:** **18/18 tests pass** (`test/clinical_rules_test.dart`, `test/xlsform_test.dart`, `test/patient_id_test.dart`, `test/emr_store_test.dart`, `test/app_smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | 6-digit PIN pad, Ghana health pilot agreement checkbox, facility profile setup, RBAC (Facility Head, Clinician, Records Officer, Supervisor). |
| **Navigation & UI** | Complete | 100% | Exactly 4 bottom tabs (`Home`, `Patients`, `Registers`, `Sync`) via `GsBottomNav`. Header Settings. Responsive at 200% text scale. |
| **Master Patient Index** | Complete | 95% | 13-character human-readable Modulo-36 code generator (`FFRRYYNNXXC`) integrated with `package:gs_mpi`. Longitudinal patient dossier. |
| **22 Official GHS Registers**| Complete | 95% | Seeded with all 22 official GHS registers (OPD, ANC, PNC, CWI, FP, Delivery, Nutrition, Malaria, TB, etc.); patient forms and tally sheets. |
| **9 Standard GHS Reports** | Complete | 95% | Automated real-time aggregation of official GHS monthly returns (OPD Attendance, Top 10 Morbidities, Maternal Health Returns, EPI). |
| **Dynamic Form Builder** | Complete | 90% | Visual register builder; bidirectional XLSForm CSV import and export. |
| **Sync & Interoperability** | Complete | 85% | Offline JSON sync bundle export and merge with UUID deduplication; scannable MPI QR codes. |
| **Offline Persistence** | Incomplete | 30% | Currently runs in-memory via `EmrStore`. Patients and encounter records reset on page reload unless exported via sync bundles. |
| **Dispensary Stock Link** | Incomplete | 35% | Prescriptions recorded as register entries, but do not deduct stock from a live pharmacy inventory. |
| **National DHIMS2 Export** | Missing | 10% | Sync bundles use custom JSON; lacks direct export into Ghana DHIMS2 XML/ADX standard. |

#### Identified Technical & Functional Gaps:
1. **Regulatory Demonstration Boundary**: **MANDATORY**: Must remain strictly labeled and gated as **Synthetic Demonstration Mode** until clinical review, NHIS data licensing, and MOH certification are attained. Real patient data must never be entered into uncertified builds.
2. **Storage Migration to `GsOfflineDatabase`**: Migrate `EmrStore` to encrypted `GsOfflineDatabase` (`gs_db_gs-emr`).
3. **Dispensary & Lab Interlock**: Link consultation prescriptions to pharmacy inventory balances and laboratory diagnostic orders.
4. **DHIMS2 Export**: One-click generation of Ghana DHIMS2 XML monthly aggregate return payloads.

---

### App 7: GS Console (`apps/gs-console`)
* **User-Facing Name:** GS Console (Universal App Management, Licensing & CRM Console)
* **Canonical App ID:** `gs-console`
* **Target Domain:** `console.godsway-sackey.org` (Internal / Gated from Public Deployment)
* **Maturity Rating:** **Operational Owner Console (88% Ready)**
* **Automated Test Coverage:** **3/3 tests pass** (`test/universal_licensing_crm_test.dart`, `test/owner_session_errors_test.dart`, `test/smoke_test.dart`)

#### Feature Completeness Matrix
| Capability | Status | Completeness | Assessment & Mechanics |
|---|---|---|---|
| **Owner Authentication Gate** | Complete | 100% | Authenticates via Firebase Auth (`geesackey-2`). Fails closed (403) for non-owner UIDs. Unauthenticated bypass completely eliminated. |
| **Navigation & UI** | Complete | 100% | 4 primary tabs (`Overview`, `Clients`, `Licenses`, `Requests`) via `GsBottomNav`. Header Settings. |
| **Client Dossier CRM** | Complete | 85% | Directory of client organizations (churches, shops, clinics, researchers); subscription status, device counts, contact history. |
| **Universal License Generator**| Complete | 90% | Issues cryptographic activation codes; sets entitlement flags (max records, cashbook module, multi-terminal sync). |
| **Payment & Renewal Review** | Complete | 80% | Reviews MoMo and bank transfer references submitted by clients; approves license term extensions. |
| **Backend Worker Integration**| Complete | 100% | Direct integration with `gs-api` (`https://gs-api.geesackey.workers.dev`) backed by Cloudflare D1 (`gs-core`). |
| **Public Deployment Gate** | Complete | 100% | Explicitly excluded from public Cloudflare Pages deployment to prevent public reconnaissance. |
| **Automated MoMo Webhooks** | Incomplete | 20% | Payments verified manually; lacks automated Paystack/Hubtel payment webhook reconciliation. |
| **Ed25519 Signed Licenses** | Incomplete | 35% | Currently uses structured activation strings; needs Ed25519 digital cryptographic signing. |

#### Identified Technical & Functional Gaps:
1. **Cloudflare Access Zero-Trust Tunnel**: Deploy `console.godsway-sackey.org` behind Cloudflare Access with mandatory FIDO2 hardware keys and email OTP.
2. **Automated Mobile Money Webhooks**: Connect Paystack/Hubtel webhooks to `gs-api` to instantly approve licenses upon confirmed cedi settlement.
3. **Ed25519 Digital License Signatures**: Issue offline-verifiable cryptographic license certificates.

---

### Apps 8 & 9: HealthOS (`apps/HealthOS`) & myHealth (`apps/myHealth`)
* **Ecosystem Role:** **Separate Commercial Healthcare Systems (Outside Core PWA Portfolio)**
* **Target Scope:** Multi-facility enterprise hospital operating system (`HealthOS`) and personal health/patient portal (`myHealth`).
* **Current Posture:**
  - `apps/HealthOS`: Undergoing enterprise UI simplification. Uses facility invitation workflows and Firebase Auth. Requires verified institutional health provider contracts.
  - `apps/myHealth`: Consumer/patient sidecar allowing patients to view records shared by HealthOS facilities.
  - **Boundary Notice:** As established in project directives, `HealthOS` and `myHealth` operate on independent infrastructure and commercial release tracks, distinct from the lightweight standalone PWAs published under the Godsway Sackey consultancy portfolio.

---

## 3. Cross-Cutting Gap Analysis Across the Fleet

| Architectural Capability | Church | Store | Wealth | Extract | QualiCode | EMR | Console | Platform Target Standard |
|---|:---:|:---:|:---:|:---:|:---:|:---:|:---:|---|
| **Durable IndexedDB Persistence** | **YES** | **YES** | NO (RAM) | NO (RAM) | NO (RAM) | NO (RAM) | N/A (API) | `GsOfflineDatabase` with AES-256-GCM |
| **PBKDF2 PIN Hashing (No Plaintext)** | **YES** | **YES** | NO | NO | NO | NO | N/A (Owner) | PBKDF2-HMAC-SHA256 + 5-attempt lockout |
| **Module-Level RBAC Gates** | **YES** | **YES** | N/A | N/A | N/A | Partial | **YES** | `GsRole.canAccessModule` checks |
| **Audited Ledger Reversals** | **YES** | **YES** | N/A | N/A | N/A | N/A | N/A | No hard deletes; integer pesewas math |
| **Authenticated Backup (.gsbackup.json)** | **YES** | **YES** | NO | NO | Partial | NO | N/A | AES-256 `.gsbackup.json` + rollback snapshot |
| **CSV Injection Protection** | **YES** | **YES** | NO | NO | NO | NO | N/A | Prepend tab/quote on `=`, `+`, `-`, `@` |
| **PWA Service Worker (`gs-sw.js`)** | **YES** | **YES** | Planned | Planned | Planned | Planned | Gated | Cache-first precaching offline shell |
| **Cloud Account & Outbox (`gs-api`)** | **YES** | **YES** | Partial | Partial | NO | Partial | **YES** | Shared Worker + D1 idempotent sync |

---

## 4. Master Deployment Tiers & Release Roadmap

```mermaid
flowchart TD
    subgraph T1["Tier 1: Ready for Immediate Public PWA Deployment"]
        D1["gs-church (church.godsway-sackey.org)"]
        D2["gs-store (store.godsway-sackey.org)"]
    end

    subgraph T2["Tier 2: Operational Prototypes (Next Storage Migration)"]
        D3["gs-wealth (wealth.godsway-sackey.org)"]
        D4["gs-extract (extract.godsway-sackey.org)"]
    end

    subgraph T3["Tier 3: Guarded Local Demonstrations"]
        D5["gs-qualicode (qualicode.godsway-sackey.org)"]
        D6["gs-emr (emr.godsway-sackey.org - Synthetic Demo)"]
    end

    subgraph T4["Tier 4: Private Control Plane"]
        D7["gs-console (Internal Owner Only)"]
    end

    T1 -->|Verified Offline Durability| PROD[Production Launch]
    T2 -->|Migrate to GsOfflineDatabase| T1
    T3 -->|Implement Core Engines| T2
```

### Deployment Strategy:
1. **Tier 1 (Immediate Production PWA Release)**:
   - `Church` (`gs-church.pages.dev`) and `Store` (`gs-store.pages.dev`) possess complete IndexedDB persistence, PBKDF2 authentication, audited reversals, and 42 passing unit/smoke tests. Ready for Cloudflare Pages direct upload and DNS mapping.
2. **Tier 2 (Next Development Sprint — Storage Migration)**:
   - `Wealth` and `Extract` have complete UI calculators, workflows, and smoke tests (36 tests), but must have their state engines migrated from RAM to `GsOfflineDatabase` before public deployment.
3. **Tier 3 (Guarded Demonstrations & Research Workstations)**:
   - `QualiCode` (CAQDAS) and `EMR` (GHS clinical registers) must remain local demonstrations until their underlying storage vaults and domain modules are built and medically/ethically certified.
4. **Tier 4 (Owner Administration)**:
   - `GS Console` remains strictly blocked from public deployment, accessed exclusively via localhost or authenticated Cloudflare Access tunnel.

---

## 5. Automated Verification Summary

Every package and application has been verified using Flutter/Dart automated test runners:

```text
Packages:
  - packages/gs_storage:  5/5 tests passed (100%)
  - packages/gs_admin:   14/14 tests passed (100%)

Applications:
  - apps/church:         18/18 tests passed (100%)
  - apps/store:          24/24 tests passed (100%)
  - apps/wealth:         13/13 tests passed (100%)
  - apps/extract:        23/23 tests passed (100%)
  - apps/qualicode:       7/7 tests passed (100%)
  - apps/emr:            18/18 tests passed (100%)
  - apps/gs-console:      3/3 tests passed (100%)

Total Automated Tests: 125 passed across 9 suites (0 failures).
Repository Governance: python3 scripts/verify_structure.py -> PASS.
Cloud Services: gs-api (https://gs-api.geesackey.workers.dev) -> HEALTHY (D1 gs-core bound).
```


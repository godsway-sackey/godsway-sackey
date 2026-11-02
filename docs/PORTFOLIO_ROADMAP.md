# Godsway Sackey Software Portfolio — Master Engineering Roadmap

**Publisher:** Godsway Sackey  
**Target:** Independent, Accessible, Low-Dependency Production Software  
**Scope:** `church`, `store`, `qualicode`, `extract`, `emr`, `wealth`  
**Last Updated:** November 2026  

---

## 1. Portfolio Vision & Architecture

The Godsway Sackey software portfolio consists of six independent, lightweight, accessible digital tools built for community administrators, small business proprietors, healthcare workers, and everyday citizens across Ghana and the broader Global South.

```mermaid
graph TD
    subgraph Shared Core ["Local Local Local (Shared Packages)"]
        soos_brand["soos_brand (Design Tokens & Theming)"]
        soos_ui["soos_ui (Accessible SoosBottomNav, Keypad & Controls)"]
        soos_admin["soos_admin (PIN Auth, Roles, Telemetry)"]
        mpi["mpi (Universal Patient Identity & Exchange)"]
    end

    subgraph Apps ["Independent Applications"]
        church["Church (Parish Management & Cashbook)"]
        store["Store (POS, Inventory & Debt Book)"]
        qualicode["QualiCode (Qualitative Codebook & Research)"]
        extract["Extract (On-Device OCR & Document Tables)"]
        emr["EMR (Primary Care EMR & 22 GHS Registers)"]
        wealth["Wealth (Susu Builder & Pension Tax Planner)"]
    end

    SharedCore --> Apps
```

---

## 2. Shared Portfolio Infrastructure Needs

Across all six applications, our audit identified four common foundational architectural needs required to advance these applications from working prototypes to finished, production-grade tools:

### A. Unified Offline Encrypted Persistence Engine
- Currently, several apps (`church`, `store`, `extract`, `emr`, `wealth`) utilize in-memory reactive stores (`*DemoStore`).
- **Target Solution:** A lightweight, unified local database driver layer (SQLite/Drift for native platforms; IndexedDB for PWAs) with AES-256 GCM vault encryption, derived from the user's 6-digit PIN. Every user mutation auto-commits instantly to local disk.

### B. Hardware Device Drivers (Thermal Printing & Scanning)
- Retail (`store`), clinic administration (`emr`), and financial records (`church`) benefit from direct hardware interoperability:
  - ESC/POS thermal printer driver for 58mm/80mm Bluetooth receipt printers.
  - Native camera barcode scanner for product checkout and patient wristbands.

### C. Zero-Network Peer-to-Peer Wi-Fi Sync
- Applications should allow multiple staff devices in the same physical building (e.g., two store cashiers and a manager; a triage nurse and a consulting doctor; a pastor and a treasurer) to synchronize data securely over local Wi-Fi without sending confidential local records to commercial cloud servers.

### D. Lead Generation & Commission Attribution Backend
- The `identity-api` backend already houses migration table `0006_onboarding_telemetry.sql`. We will maintain non-blocking telemetry and direct advisor commission pipelines for advisory leads generated through `wealth`.

---

## 3. Application Roadmap Summary Matrix

| Application | Phase 1 (Core Persistence) | Phase 2 (Operational Tools) | Phase 3 (Advanced Logic) | Phase 4 (Ecosystem & Interop) |
|---|---|---|---|---|
| **Church** | Encrypted local SQLite/IndexedDB | Hash-chained financial audit ledger & tithe envelopes | 4-week visitor care pipeline & cell ministry groups | Encrypted local Wi-Fi sync & giving statements |
| **Store** | Atomic SQLite POS sales transaction engine | ESC/POS Bluetooth receipt printing & camera barcode scanner | Multi-batch inventory with expiration dates (FEFO) | Multi-terminal local Wi-Fi sync & WhatsApp debt reminders |
| **QualiCode** | Encrypted transcript repository & PII anonymizer | Rich text transcript coder with visual coding stripes | Visual hierarchical codebook tree & framework matrix | Independent double-coding, Cohen's Kappa, REFI-QDA export |
| **Extract** | On-device WebAssembly / ML Kit OCR engine | Interactive split-screen visual bounding-box overlay | Drag-and-drop custom register template designer | Direct Excel (`.xlsx`) & relational database connectors |
| **EMR** | Persistent encrypted clinical database & Ghana Card lookup | Stock-linked dispensary formulary & laboratory orders | Pediatric IMCI dosing & maternal emergency triage alerts | Automated DHIMS2 monthly aggregate XML/ADX export |
| **Wealth** | Persistent goals vault & native `tel:` USSD dial intent | Deposit logbook with streaks & GhQR merchant barcodes | Inflation-adjusted purchasing power modeling | Certified trustee API connectors & advisor commission portal |

---

## 4. Execution Principles

1. **Accessibility First (`AGENTS.md`)**: No feature addition may violate the hard UX rules (2–4 bottom tabs, >=92sp height, >=34sp icons, >=15sp labels, active `#B42318` marker, settings top-right header action, and 200% text scaling resilience).
2. **Data Minimization**: Never collect or expose personal data across application boundaries without explicit, granular user consent.
3. **No Unimplemented Fake Controls**: Every UI element must perform a concrete, working action or remain explicitly disabled with explanatory labels.

---

## 5. Deferred Legacy Branding & Identifier Cleanup

**Status:** Deliberately Deferred (Preserve Compatibility)  
**Priority:** Low / Post-Consolidation Backlog

To maintain 100% receipt verification, barcode scanner compatibility, and historical record integrity, legacy internal prefixes and references are preserved in current releases and scheduled for graceful migration:

1. **Receipt Identifier Prefix (`SOOS-`)**:
   - **Locations:** `apps/store/lib/widgets/pos_receipt.dart` (line 334) and `apps/store/test/pos_receipt_test.dart` (line 57).
   - **Detail:** Barcode generation formats receipts as `SOOS-<SALE_ID>-<TOTAL>`. Modifying this string breaks existing customer receipt barcodes and physical thermal scan reconciliation. Migration will introduce a backward-compatible parser before prefix retirement.
2. **Internal Package Names & Legacy Comments**:
   - Historical references in comments, test fixtures, or legacy package naming (`soos_*` / `gs_*`) are deferred from mass-find-and-replace to prevent regressions across active builds during the HealthOS training period.



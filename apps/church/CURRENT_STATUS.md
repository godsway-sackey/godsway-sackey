# Church App — Current Status

**Application:** Church Management & Cashbook  
**Target Domain:** `church.godsway-sackey.org` (Pages: `gs-church.pages.dev`)  
**Location:** `apps/church`  
**Current Milestone:** Production-Ready PWA Foundation  
**Last Updated:** November 2026  

---

## 1. Executive Summary

Church is an accessible, offline-first church administration tool tailored for small community assemblies, independent ministries, and nontechnical church secretaries. It simplifies congregation member tracking, visitor retention, meeting attendance, and cashbook management without dense spreadsheets, accounting jargon, or subscription locks.

All records are stored directly in device persistent memory via `GsOfflineDatabase` (`gs_db_gs-church` with IndexedDB on Web and local file storage on native/desktop), with full AES-256-GCM encryption at rest, automatic legacy `localStorage` migration, PBKDF2-HMAC-SHA256 PIN hashing, and lockout brute-force protection. Optional paid cloud backup connects to the shared backend Worker `gs-api`. Backup/restore (.gsbackup.json with SHA-256 checksums) and CSV data portability are fully operational.

---

## 2. Feature Completeness Audit

| Feature Area | Implementation Status | Completeness | Details |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | Screen 2 6-digit PIN keypad layout, PBKDF2-HMAC-SHA256 hashing (no plaintext storage), 5-attempt brute-force lockout, Ghana terms & privacy agreement checkbox, role-based access with `GsRole` app presets (`churchPastor`, `churchTreasurer`, `churchSecretary`, `churchUsher`). |
| **Navigation & Accessibility** | Complete | 100% | Exactly 4 bottom tabs (`Home`, `People`, `Attendance`, `Finance`) using `GsBottomNav` (>=92sp height, >=34sp icons, >=15sp text, active high-contrast `#B42318` marker). Settings accessible as top-bar header action. Fully responsive at 200% text scaling. |
| **Member Management** | Operational Foundation | 90% | Add, edit, search, and list members. 10-digit Ghana phone number validation (`024 478 9900`), address persistence. Soft-deletion and role flags. Duplicate CSV import detection. |
| **Visitor Retention** | Operational Foundation | 95% | Separate visitor tracking; visitor conversion preserves historical attendance records without duplicating total member counts in overview metrics. |
| **Attendance Tracking** | Operational Foundation | 95% | Meeting selector (Sunday Service, Midweek Prayer, Youth Ministry, etc.); single attendance mark per person per meeting; retroactive date entry; live attendance rate and metrics computation. |
| **Cashbook & Finance** | Operational Foundation | 95% | Double-entry cashbook stored strictly in **integer minor units** (pesewas) to eliminate floating-point rounding errors. Separate income and expense ledgers. Reversal-based corrections (`reverseTransaction`) preserving audit history. Module-level RBAC (`canAccessModule`). |
| **Backup & Data Portability** | Complete | 100% | Authenticated AES-256-GCM encrypted JSON state export/import (`.gsbackup.json`) with rollback snapshots and SHA-256 checksums. CSV exports for Members, Attendance, and Finance with CSV formula injection shielding. |
| **Offline Persistence** | Complete | 100% | Persistent `GsOfflineDatabase` (`gs_db_gs-church`) with Web IndexedDB and AES-256-GCM vault encryption. Auto-migrates legacy localStorage data. Zero data loss on refresh. |
| **Cloud Account & Sync** | Operational Foundation | 85% | `GsCloudAccountPanel` integrated with Firebase Authentication (`geesackey-2`) and `gs-api` backend. Outbox queue ready for sync dispatch. |
| **Deployment & PWA** | Ready for Deployment | 100% | Cloudflare Pages configuration targeting `gs-church.pages.dev` with custom subdomain `church.godsway-sackey.org`. Pre-caching Service Worker (`gs-sw.js`) and PWA web manifest. |
| **Financial Audit Chain** | Operational Foundation | 80% | Corrections enforced strictly via reversal transactions with reasons; immutable historical records without physical deletion. |
| **Messaging & Follow-Up** | Missing | 0% | No automated SMS or WhatsApp templates for first-time visitor follow-up, pledge reminders, or pastoral check-ins. |

---

## 3. Known Limitations & Technical Debt

1. **Messaging Integration**: Lacks automated SMS/WhatsApp gateway for visitor welcome messages and tithe notifications.
2. **Pledges & Envelopes**: Tithe envelope numbering and pledged project tracking are pending Phase 2 implementation.
3. **Multi-Leader Wi-Fi Sync**: Data currently syncs via cloud or file export; local subnet peer-to-peer sync is planned for Phase 4.

---

## 4. Verification & Testing

- Automated tests in `test/store_test.dart` and `test/app_smoke_test.dart` pass 18/18 test cases.
- Validates integer pesewas parsing, visitor conversion, attendance metrics, CSV duplicate detection, backup integrity checksums, reversal audit trail, and 200% text scaling navigation.
- Repository structure conforms to `scripts/verify_structure.py`.

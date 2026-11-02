# Extract App — Current Status

**Application:** Extract (Document Metadata Extraction & Record Processing)  
**Target Domain:** `extract.godsway-sackey.org`  
**Location:** `apps/extract`  
**Current Milestone:** Working Prototype / Operational Foundation  
**Last Updated:** November 2026  

---

## 1. Executive Summary

Extract is a specialized offline document digitization and metadata extraction tool designed for processing community register tally sheets, paper medical clinic registers, field invoices, receipts, and identity documents into clean, structured digital tables. It guarantees data sovereignty by running extraction and validation entirely on the user's local device, preventing confidential institutional paper records from being routed to untrusted third-party vision APIs.

The current implementation provides a working tabular review workflow, sample document profiles, deterministic field validators, and multi-format exporters, operating in memory via `ExtractStore`.

---

## 2. Feature Completeness Audit

| Feature Area | Implementation Status | Completeness | Details |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | Screen 2 6-digit PIN keypad layout, Ghana data protection terms agreement checkbox (`terms_agreement_checkbox`), session administrator profile. |
| **Navigation & Layout** | Complete | 100% | Exactly 3 bottom tabs (`Capture`, `Review`, `Records`) via `SoosBottomNav` (>=92sp height, >=34sp icons, >=15sp text, active high-contrast `#B42318` marker). Settings accessible as top-bar header action. Fully responsive at 200% text scaling. |
| **Document Capture** | Operational Foundation | 80% | Image file picker and manual text entry fallback; pre-bundled extraction profiles (Ghana Health Register line lists, Receipts, Invoices, National ID Cards). On-device OCR notice dialog explicitly alerts user when hardware OCR engine is unavailable. |
| **Tabular Review Grid** | Complete | 90% | Interactive line-by-line review; field confidence indicators (High, Medium, Low); in-place field correction; row additions and deletions; explicit transition state machine (`captured` -> `reconstructed` -> `reviewed` -> `exported`). |
| **Field Validation** | Operational Foundation | 85% | Rule-based validators (`FieldValidator`) checking dates, integer amounts, Ghana phone numbers, and required columns. Highlight errors with remediation suggestions. |
| **Export Service** | Complete | 95% | Export reviewed data to CSV, JSON, and Markdown tables; export audit logging capturing timestamp, actor, job ID, and record count. |
| **Privacy Policy Engine** | Operational Foundation | 85% | Evaluates sensitivity levels (`confidential`, `restricted`, `public`); enforces zero-cloud-transmission policy for health and confidential records. |
| **On-Device OCR Engine** | Incomplete / Stubbed | 25% | Ships with `UnavailableOcrEngine` with manual text paste fallback. Local WASM or ML Kit OCR is not yet compiled into the bundle. |
| **Offline Persistence** | Prototype Limitation | 30% | Currently operates in-memory via `ExtractStore`. Captured jobs and review history disappear upon application restart. |
| **Template Builder** | Incomplete | 35% | Relies on hardcoded extraction profiles in `ProfileRepository`. No user-facing visual bounding-box template designer. |

---

## 3. Known Limitations & Technical Debt

1. **Embedded OCR Missing**: Users currently must type or paste text or use pre-extracted fixtures; real optical character recognition requires embedding a zero-network on-device OCR engine.
2. **Session Memory**: All jobs, extracted rows, and review histories reside in RAM; closing the browser tab loses all in-progress jobs unless exported.
3. **Bounding-Box Visualization**: The UI does not yet render an interactive overlay on top of the scanned image showing where each extracted cell was clipped.
4. **Custom Schema Creation**: New extraction schemas currently require Dart code updates in `ProfileRepository` rather than a GUI form builder.

---

## 4. Verification & Testing

- Automated tests in `test/domain_test.dart` and `test/app_smoke_test.dart` pass 23/23 test cases.
- Validates profile parsing, extraction state transitions, review editing, CSV/JSON exports, audit event logging, and 200% text scale navigation.
- Repository structure conforms to `scripts/verify_structure.py`.


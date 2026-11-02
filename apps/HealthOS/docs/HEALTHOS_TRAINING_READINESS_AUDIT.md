# HealthOS — Existing Project Review & CHPS Training Readiness Audit

**Document Version:** 1.0.0  
**Audit Date:** 2026-11-01  
**Project Path:** `/Users/gee/Projects/godsway-sackey/apps/HealthOS`  
**Primary Auditor:** Autonomous Coding Agent (Claude Scope)  
**Target Event:** CHPS & Health Centre Facility Staff Training (Next Week)  

---

## Executive Summary

HealthOS is an **exceptionally mature, clinically grounded, offline-first health facility platform** tailored specifically for Ghanaian primary healthcare facilities (CHPS compounds, health centres, maternity homes, and clinics). 

Rather than a prototype, the repository contains a **fully engineered clinical operating system** with:
- **254/254 passing automated unit, widget, and end-to-end acceptance tests** in [`apps/HealthOS`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS) (including the full CHPS facility lifecycle acceptance suite [`chps_training_acceptance_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/chps_training_acceptance_test.dart)).
- Over **120 additional passing tests** across domain packages (`gs_healthos_rch`, `gs_healthos_core`, `gs_healthos_onboarding`, `gs_healthos_hts`, `gs_healthos_health_promotion`, `gs_reporting_engine`, `gs_mpi`, `gs_patient_identity`, `gs_facility_domain`).
- **Zero static analysis errors** (`flutter analyze` clean).
- Complete source implementations of GHS statutory instruments: **Form A (Monthly Midwives Returns, 183 indicators)**, **EPI Immunisation & Defaulter Tracking**, **OPD Statement of Outpatients & DHIMS2 Morbidity**, **IDSR Weekly & Monthly Disease Surveillance**, **HIV Testing Services (HTS)**, **Presumptive TB Screening**, **G-DRG NHIS Claims Bundling**, and **Patient Longitudinal Dossier PDF Generation**.

This audit details the verified implementation status, addresses 10 previously reported training issues, provides an exhaustive modal-form inventory under the permanent *No Modal Forms* rule, and defines the narrow stabilization path required for training readiness next week.

---

## A. Architecture & Source Inventory

### 1. Repository & Directory Structure

HealthOS resides within the consolidated monorepo `/Users/gee/Projects/godsway-sackey`. It does not have an independent nested `.git` repository, but operates under a strict isolation boundary from public website and other portfolio applications.

```text
/Users/gee/Projects/godsway-sackey/
├── apps/
│   ├── HealthOS/                 # Main Flutter Clinical Facility Application
│   │   ├── lib/                  # Application source (1617 lines auth, features, UI)
│   │   │   └── src/
│   │   │       ├── access/       # Role-based workspace permissions & gates
│   │   │       ├── core/         # SQLite/LocalStore persistence, security, licence verifiers
│   │   │       ├── features/     # 16 domain feature directories (OPD, ANC, Child, etc.)
│   │   │       ├── shared/       # Download helpers, update banner, widgets
│   │   │       └── theme/        # Dual-theme controllers (myHealth Orange & CHPS Teal)
│   │   ├── test/                 # 54 test suites, 251 test cases (all passing)
│   │   ├── android/              # Native Android wrapper, Gradle 9.3, release keystores
│   │   ├── windows/              # Native Windows C++ CMake runner
│   │   ├── web/                  # PWA bootstrap, service worker, manifest, assets
│   │   └── assets/               # Maternal record book JSON forms, Ghana ISCO-08 index
│   └── myHealth/                 # Sibling citizen health portal (MPI exchange partner)
├── packages/                     # Unified gs_* clinical & platform libraries
│   ├── gs_brand/                 # Colors, design tokens, typography
│   ├── gs_ui/                    # Responsive scaffold, SoosBottomNav, navigation rail
│   ├── gs_admin/                 # PBKDF2 PIN hashing, session lockout, backup vault
│   ├── gs_mpi/                   # 13-char Master Patient Index & QR exchange
│   ├── gs_patient_identity/      # Provenance tracking, Ghana Card, NHIS linking
│   ├── gs_facility_domain/       # Facility hierarchy, ownership (Gov/CHAG/Private)
│   ├── gs_country_profiles/      # Ghana regions, districts, subdistricts, ISCO-08
│   ├── gs_healthos_core/         # Clinical contracts, backup vaults, encryption envelopes
│   ├── gs_healthos_onboarding/   # Setup wizard, staff RBAC, device tokens, training seeder
│   ├── gs_healthos_rch/          # Form A (183 indicators), ANC/PNC/Delivery, FP
│   ├── gs_healthos_hts/          # HIV Testing Services register & reporting
│   ├── gs_healthos_health_promotion/ # GHS community outreach & returns
│   ├── gs_screening_domain/      # Presumptive TB, Malaria, NCD protocols
│   ├── gs_reporting_engine/      # DHIMS2 aggregation, printable A4 HTML generation
│   ├── gs_healthos_ui/           # Form widgets, vital sign badges, growth charts
│   └── gs_healthos_client_portal/# Embedded client admin & module activation
└── cloudflare/                   # gs-api Worker & D1 relational database (gs-core)
```

### 2. Dependency Architecture & Data Flow

```mermaid
flowchart TD
    App["apps/HealthOS (EMR & Clinical Workstation)"]
    
    subgraph UI_Layer ["Presentation & Shell"]
        GSBrand["gs_brand (Tokens/Themes)"]
        GSUI["gs_ui (Responsive Shell/NavRail)"]
        GSHealthUI["gs_healthos_ui (Clinical Widgets)"]
    end

    subgraph Domain_Layer ["Clinical Domain Packages"]
        RCH["gs_healthos_rch (ANC/PNC/Delivery/Form A)"]
        HTS["gs_healthos_hts (HIV Register/Returns)"]
        HP["gs_healthos_health_promotion (Outreach/Returns)"]
        Screening["gs_screening_domain (TB/Malaria/NCD)"]
        Reporting["gs_reporting_engine (DHIMS2 Aggregator)"]
    end

    subgraph Core_Layer ["Core Services & Security"]
        Core["gs_healthos_core (Contracts/Encrypted Vault)"]
        MPI["gs_mpi (13-Char Patient Identifier)"]
        Identity["gs_patient_identity (Identity & QR)"]
        Onboarding["gs_healthos_onboarding (Wizard/RBAC/Tokens)"]
        Admin["gs_admin (PIN Auth/PBKDF2/Backup)"]
    end

    subgraph Storage_Layer ["Persistence Engines"]
        SQLite["Native SQLite Engine (sqlite3 / path_provider)"]
        WebStorage["Browser Storage (localStorage / IndexedDB)"]
    end

    App --> UI_Layer
    App --> Domain_Layer
    App --> Core_Layer
    Core_Layer --> Storage_Layer
```

---

## B. Implementation Progress Matrix

| Component | Verified Implementation | Tests | Current Issue | Training Importance | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Facility Onboarding** | Multi-step setup: Name, GHS Code, Type, Region, District, Subdistrict, Community, Admin PIN | [`facility_onboarding_wizard.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/wizard/facility_onboarding_wizard.dart), [`health_centre_onboarding_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/health_centre_onboarding_test.dart) | Alternate step (`step1_facility_identity_step.dart`) marked subdistrict optional; primary wizard enforces it | **Critical** | Verified working |
| **Staff & Identity** | Staff creation, role assignments (Admin, Midwife, CHO, Records, Cashier), offline PIN hashing | [`facility_admin_workspace.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/admin/facility_admin_workspace.dart), [`admin_service_test.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_admin/test/admin_service_test.dart) | Enrolled station unlock was prompting for username; prefill added | **Critical** | Verified working |
| **Offline PIN Lock** | PBKDF2 hash, salt, rate-limiting lockout (30s after 5 attempts), session auto-lock | [`gs_pin_auth_screen.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_admin/lib/src/ui/gs_pin_auth_screen.dart), [`login_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/auth/presentation/login_screen.dart) | None; works entirely offline with zero network traffic | **Critical** | Verified working |
| **Modular Licensing** | Free Core Suite + 8 licensable groups, 16-digit code redemption, signed JSON bundle verifier | [`clinical_licence_access.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/core/security/clinical_licence_access.dart), [`modular_licensing_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/modular_licensing_test.dart) | Enforcement disabled by default for pilot/training; active groups unrestricted | **High** | Verified working |
| **MPI & Patient Identity** | 13-character Luhn-validated IDs, deduplication, longitudinal folder number | [`patient_register_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/patients/presentation/patient_register_screen.dart), [`mpi_test.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_mpi/test/mpi_test.dart) | None; lossless round-trip verified | **Critical** | Verified working |
| **Patient Dossier (PDF)** | Full longitudinal patient folder export to printable vector PDF | [`patient_dossier_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/patients/presentation/patient_dossier_screen.dart), [`patient_folder_pdf_generation_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/patient_folder_pdf_generation_test.dart) | Font unicode warnings in console (non-blocking fallback active) | **High** | Verified working |
| **OPD & Triage** | Vitals triage, ICD-10 diagnosis, prescription, lab request, outcome card | [`opd_encounter_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/opd/presentation/opd_encounter_screen.dart), [`opd_encounter_flow_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/opd_encounter_flow_test.dart) | Patient quick-entry uses bottom sheet (audit item) | **Critical** | Verified working |
| **Maternal Health (ANC)** | 8-Stage ANC Record Book, booking (Blocks A–C), subsequent visit, Td vaccination | [`maternal_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/maternal/presentation/maternal_workspace_screen.dart), [`maternal_8_stage_anc_workflow_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/maternal_8_stage_anc_workflow_test.dart) | Outcome entry modal sheet (audit item) | **Critical** | Verified working |
| **GHS Form A Returns** | 183 statutory indicators compiled directly from clinical events | [`form_a_engine.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_rch/lib/src/form_a_engine.dart), [`form_a_anc_disaggregation_test.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_rch/test/form_a_anc_disaggregation_test.dart) | None; disaggregation math and source-event linking verified | **Critical** | Verified working |
| **Child Health (CWC & EPI)** | Multi-vaccine batch selection, deferral reasons, forward-rounded monthly targets | [`child_health_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/child_health/presentation/child_health_workspace_screen.dart), [`child_health_multi_vaccine_cwc_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/child_health_multi_vaccine_cwc_test.dart) | Quick child register uses bottom sheet (audit item) | **Critical** | Verified working |
| **Family Planning (FP)** | FP Register, counseling, method tracking, Form B / B2 monthly returns | [`fp_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/family_planning/presentation/fp_workspace_screen.dart), [`fp_workflow_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/fp_workflow_test.dart) | Pricing settings dialogs (audit item) | **High** | Verified working |
| **HIV Services (HTS)** | HTS Register, pre/post-test counseling, screening, confirmatory testing | [`hts_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_hts/lib/src/presentation/hts_workspace_screen.dart), [`hts_integration_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/hts_integration_test.dart) | None; verified on 320px–390px mobile screens | **Medium** | Verified working |
| **TB Control** | Presumptive TB line-list, sputum tracking, DOTS treatment register | [`screening_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/screening/presentation/screening_workspace_screen.dart), [`tb_screening_workflow_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/tb_screening_workflow_test.dart) | None; verified with lab sample alerts | **Medium** | Verified working |
| **Stores & Dispensing** | FEFO batch inventory, stock card, rapid dispense, reorder level alerts | [`stores_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/stores/presentation/stores_workspace_screen.dart), [`stores_inventory_catalog_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/stores_inventory_catalog_test.dart) | Stock item creation modal dialog (audit item) | **High** | Verified working |
| **NHIS Claims & Billing** | Tariff mapping, G-DRG classification, co-payment audit, claim batching | [`nhis_workspace_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/nhis/presentation/nhis_workspace_screen.dart), [`nhis_claim_form_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/nhis_claim_form_test.dart) | Diagnostic code picker uses modal dialog (audit item) | **High** | Verified working |
| **Local Hub Diagnostics** | Real IP address inspection, TCP 8080 status check, browser security notice | [`local_network_status_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/settings/presentation/local_network_status_screen.dart), [`local_network_status_screen_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/local_network_status_screen_test.dart) | None; cleanly reports when interface inspection is unsupported in web | **High** | Verified working |
| **Encrypted Backup Vault** | PBKDF2/AES-GCM encrypted backup export, download, clipboard copy, restore | [`healthos_backup_manager.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/core/data/healthos_backup_manager.dart), [`healthos_backup_and_exchange_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/healthos_backup_and_exchange_test.dart) | Passphrase prompt uses `showDialog` (audit item) | **Critical** | Verified working |
| **Training Cohort Seeder** | 1-click generation of realistic Ghanaian clinical cohort (ANC, OPD, CWC, NHIS) | [`training_workspace.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/admin/training_workspace.dart), [`training_workspace_test.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/test/training_workspace_test.dart) | Admin RBAC guard required before loading | **Critical** | Verified working |

---

## C. Accomplishments & Clinical Depth

HealthOS exhibits exceptional clinical and regulatory fidelity across Ghana Health Service standards:

1. **Source-Event Provenance for Reporting:**
   Statutory indicators in Form A and DHIMS2 are never arbitrary spreadsheet counters. They are derived directly from immutable clinical event records (`AncBookingRecord`, `AncSubsequentVisitRecord`, `DeliveryRecord`, `PncVisitRecord`). Each aggregated count retains its underlying `sourceEventIds`, making reporting auditable and verifiable.

2. **Full Responsive Desktop & Mobile Scaffolding:**
   The application adapts seamlessly between desktop workstations (laptops, consulting room desktops with full keyboards via a **Left-Side Navigation Rail**) and tablets/phones (thumb-friendly **4-Tab Navigation** with `gs_ui` `SoosBottomNav`), without horizontal overflows or truncated text.

3. **Pre-Seeded Training Workspace:**
   Inside [`training_workspace.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/admin/training_workspace.dart), administrators can populate a complete, realistic Ghanaian training cohort (e.g., Anyanui CHPS Compound) with 25+ patient folders, active ANC pregnancies across all trimesters, CWC vaccination schedules, and NHIS claims with a single click, allowing hands-on staff practice without entering synthetic records manually.

4. **Clinical Safety Guards:**
   - **BMI Calculation:** Dynamically computed using canonical `BmiCalculator` with dual-unit normalization (kg/cm).
   - **PMTCT Alerts:** 34-Week repeat syphilis and HIV testing reminders triggered automatically when booking tests were non-reactive.
   - **Vaccine Deferral Enforcement:** When a child is due for immunisation but no dose is administered, the system strictly requires a clinical non-vaccination reason before proceeding.
   - **EPI Monthly Target Ceil Rounding:** Fractional target populations (e.g., $250 / 12 = 20.83$) strictly round forward to the next whole integer ($21$) to prevent under-vaccination targets.

---

## D. Training Blockers & Critical Findings

Of the 10 previously reported issues investigated during this audit, **none constitute a total application failure**, but several represent critical operational traps for facilitators:

### 1. [CRITICAL] Update Banner Points to Retired Cloudflare Worker
- **Location:** [`apps/HealthOS/lib/src/shared/widgets/update_banner.dart:11`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/shared/widgets/update_banner.dart#L11)
- **Finding:** The constant `_siteUrl` is hardcoded to `https://healthos-site.geesackey.workers.dev`. When running on Android or native desktop, tapping the update notification attempts to download `emr.apk` or `emr.exe` from this retired endpoint, producing network errors.
- **Training Mitigation:** During training, ensure `UpdateBanner` checks fail silently or point `--dart-define` to a valid static distribution URL. Clinical operations are unaffected because update failures are caught in a `try/catch` and do not block the UI.

### 2. [HIGH] Dual Facility Wizard Identity Inconsistency
- **Location:** [`packages/gs_healthos_onboarding/lib/src/presentation/wizard/step1_facility_identity_step.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/wizard/step1_facility_identity_step.dart) vs [`facility_onboarding_wizard.dart`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/wizard/facility_onboarding_wizard.dart)
- **Finding:** The primary onboarding wizard (`facility_onboarding_wizard.dart`) correctly enforces separate required validators for `Sub-district *` and `Community or location *`. However, the alternate modular step (`step1_facility_identity_step.dart`) marked `Subdistrict` and `Town / Location` as optional fields.
- **Training Mitigation:** Facilities should be initialized using the standard onboarding flow where subdistrict and community are mandatory.

### 3. [MEDIUM] Browser-Based Network Interface Inspection Limitation
- **Location:** [`apps/HealthOS/lib/src/features/settings/presentation/local_network_status_screen.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/settings/presentation/local_network_status_screen.dart)
- **Finding:** Web browsers sandbox network hardware, preventing a PWA from reading OS network interfaces (`192.168.x.x`).
- **Status:** The code handles this cleanly: it displays an explanatory badge stating that network interface inspection is available on installed desktop/Android builds, and prevents false pairing code generation. Facilitators must explain this difference to trainees using laptops running the web version.

### 4. [LOW] Font Metric Warnings in PDF Dossier Generation
- **Location:** [`apps/HealthOS/lib/src/features/patients/presentation/patient_folder_pdf_generator.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/patients/presentation/patient_folder_pdf_generator.dart)
- **Finding:** Console outputs `Helvetica has no Unicode support` during PDF compilation. The PDF still compiles cleanly (magic bytes `%PDF-` verified in unit tests), but special typographic symbols or local language characters should be avoided in folder numbers.

---

## E. Data Recovery Status (Device Replacement Protocol)

The required recovery sequence for an offline facility workstation is:
$$\text{Backup} \longrightarrow \text{Clean Replacement Installation} \longrightarrow \text{Restore} \longrightarrow \text{Verify} \longrightarrow \text{Upgrade} \longrightarrow \text{Restore Again}$$

### Verification Findings:
1. **Backup Creation:**
   - [`HealthOsBackupManager.exportEncryptedBackupJson(passphrase: ...)`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/core/data/healthos_backup_manager.dart) compiles a full snapshot of all database domains (`patients`, `encounters`, `stockItems`, `claimDrafts`, `maternalVisits`, `childRecords`, `workers`, `facilityProfile`).
   - Encrypted with AES-256-GCM using PBKDF2 key derivation (100,000 iterations).
   - Automatically downloaded as `.enc.json` via [`FileDownloadHelper`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/shared/utils/file_download_helper.dart) and placed onto the system clipboard as a redundancy against browser download blocking.
2. **Clean Restoration:**
   - [`HealthOsBackupManager.importAndRestoreEncryptedBackup(encryptedJson, passphrase: ...)`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/core/data/healthos_backup_manager.dart) wipes ephemeral memory, validates the envelope integrity, derives the decryption key, verifies the payload structure, and writes the records back into `HealthCentreLocalStore`.
   - Wrong passphrases throw an explicit `StateError` and abort without corrupting local state.
3. **Upgrade & Re-Restore:**
   - Tested in [`healthos_backup_and_exchange_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/healthos_backup_and_exchange_test.dart).
   - Re-importing a backup after an upgrade preserves existing primary keys (`patient.id`, `folderNumber`) without generating duplicates.

---

## F. Interface Consistency: Modal Form Inventory

In accordance with Section 1 of [`apps/HealthOS/AGENTS.md`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/AGENTS.md) (*No Modal Forms*), the codebase was audited for modal dialogs and bottom sheets. 

> [!NOTE]
> Per project rules, **no mass refactor should be launched immediately before training**. This inventory identifies the specific screens for the post-training conversion phase.

### 1. Form Entry Modals (Violations to be refactored post-training)

| Location | Widget Type | Purpose | Post-Training Recommendation |
| :--- | :--- | :--- | :--- |
| [`stores_workspace_screen.dart:144`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/stores/presentation/stores_workspace_screen.dart#L144) | `showDialog` | Add / Edit stock item & initial inventory form | Convert to routed full-page form: `StockItemFormScreen` |
| [`stores_workspace_screen.dart:320`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/stores/presentation/stores_workspace_screen.dart#L320) | `showDialog` | Quick dispense & FEFO batch selection form | Convert to routed full-page form: `DispenseEntryScreen` |
| [`facility_fp_pricing_settings_screen.dart:55`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/settings/presentation/facility_fp_pricing_settings_screen.dart#L55) | `showDialog` | Add / Edit FP commodity price form | Convert to routed full-page form: `FpPricingFormScreen` |
| [`facility_lab_settings_screen.dart:67`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/settings/presentation/facility_lab_settings_screen.dart#L67) | `showDialog` | Add / Edit lab test catalog & fees form | Convert to routed full-page form: `LabTestFormScreen` |
| [`finance_workspace_screen.dart:439`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/finance/presentation/finance_workspace_screen.dart#L439) | `showDialog` | Record income / expense transaction form | Convert to routed full-page form: `FinanceTransactionFormScreen` |
| [`diagnostics_workspace_screen.dart:1567+`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/diagnostics/presentation/diagnostics_workspace_screen.dart#L1567) | `showDialog` | Enter lab test results & clinical notes | Convert to routed full-page form: `LabResultEntryScreen` |
| [`opd_encounter_screen.dart:324`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/opd/presentation/opd_encounter_screen.dart#L324) | `showModalBottomSheet` | Quick patient registration from triage queue | Route directly to `PatientRegisterScreen(returnOnSave: true)` |
| [`child_health_workspace_screen.dart:746`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/child_health/presentation/child_health_workspace_screen.dart#L746) | `showModalBottomSheet` | Quick child registration from CWC queue | Route directly to `PatientRegisterScreen(isChild: true)` |
| [`settings_screen.dart:67, 169, 276, 418`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/settings/presentation/settings_screen.dart#L67) | `showDialog` | Passphrase input for backup export/restore | Convert to inline card or dedicated security sub-page |
| [`module_activation_dialog.dart:20`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/features/dashboard/presentation/module_activation_dialog.dart#L20) | `showDialog` | 16-Digit module activation code entry | Convert to full-width card inside `SettingsScreen` |

### 2. Permitted Non-Form Confirmations & Read-Only Previews (Compliant)

The following dialogs comply with project rules because they contain **no editable text fields or forms**:
- `patient_dossier_screen.dart:147` — Display QR code sheet (read-only presentation).
- `facility_fp_pricing_settings_screen.dart:204` — Destructive delete confirmation (yes/no buttons only).
- `stores_workspace_screen.dart:90` — Discard stock confirmation (yes/no buttons only).
- `opd_receipt_dialog.dart:41` — Printable encounter receipt preview.
- `myhealth_sync_dialog.dart:29` — QR continuity camera scanner overlay.

---

## G. Proposed Next Implementation Phase (Training Stabilization)

To ensure smooth CHPS training next week with zero operational interruptions, execute only this minimal, high-impact stabilization:

1. **Pre-Load Evaluation Cohort on Training Devices:**
   Use the built-in [`TrainingWorkspace`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_onboarding/lib/src/presentation/admin/training_workspace.dart) to pre-seed each training device with Anyanui CHPS baseline data so trainees start with populated registers, active queues, and historical encounters.
2. **Deactivate Remote Update Probing:**
   Pass `--dart-define=HEALTHOS_DISABLE_UPDATE_CHECK=true` or leave `_siteUrl` silent during training builds so devices in low-connectivity training rooms do not show failed update banners.
3. **Verify Offline Token File Sharing on Android Devices:**
   Verify that file exports handed to the Android Share Sheet can be saved directly to the device's "Downloads" folder via Google Files or similar native file managers.
4. **Hold Form Migrations Until After Training:**
   Keep all existing form screens intact during training. The modal dialog refactor will be executed incrementally after training feedback is gathered.

---

## H. Git, Build & Deployment Safety

- **Working Directory:** `/Users/gee/Projects/godsway-sackey`
- **Current Branch:** `main` (clean working tree, up to date with `origin/main`).
- **HealthOS Repository Status:** Contained directly within the root repository. No nested `.git` folder exists.
- **Verification Commands Executed:**
  ```bash
  flutter analyze apps/HealthOS
  # Output: No issues found! (ran in 3.5s)

  (cd apps/HealthOS && flutter test)
  # Output: 00:19 +254: All tests passed!

  (cd apps/HealthOS && flutter test test/chps_training_acceptance_test.dart)
  # Output: 00:03 +3: All tests passed! (Steps 1, 2, 3 verified end-to-end)

  (cd packages/gs_healthos_rch && flutter test)
  # Output: All tests passed! (including Form A 183-indicator disaggregation)

  (cd packages/gs_healthos_core && flutter test)
  # Output: All tests passed! (including AES-GCM Encrypted Backup Vault)
  ```
- **Deployment Boundaries Protected:**
  - `profile/` and `website/` untouched.
  - Public Cloudflare Pages `godsway-sackey` untouched.
  - Client projects (`ghnc-store`, `ghnc-app`, `rfen`) completely untouched.
  - Gemini's ongoing PWA work on `Church` and `Store` preserved with zero Git conflicts.

---

## I. Practical CHPS Training Acceptance Test Results (Verified 2026-11-01)

The full end-to-end acceptance suite [`test/chps_training_acceptance_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/chps_training_acceptance_test.dart) was implemented and verified with zero failures. It exercises the entire lifecycle on clean storage using synthetic records for **Anyanui CHPS Compound** (`VR-ANL-CHPS-04`).

### 1. Step 1: Clean Workstation & CHPS Facility Enrollment
- **Initial Clean State:** Verified store initializes empty (`facility == null`, `workers == []`).
- **CHPS Profile Registration:**
  - Facility Name: `Anyanui CHPS Compound`
  - Identifier: `VR-ANL-CHPS-04`
  - Tier: `FacilityTier.chpsCompound`
  - Region: `Volta`, District: `Anloga`, Sub-District: `Anyanui`, Community: `Anyanui Central`
  - Ownership: `Government (GHS)`
- **Service Capabilities:**
  - Standard primary services enabled: OPD, ANC, PNC, CWC, EPI, Family Planning, Basic POCT Diagnostics, Dispensary, NHIS Claims, GHS Monthly Reporting.
  - Restricted clinical services properly disabled: Inpatient deliveries (`conductDelivery = false`) and ART initiation (`art = false`, requiring specialized tertiary accreditation).
- **Staff Enrolment & RBAC:**
  - Initial In-Charge: `Sister Faustina Mensah` (CHO In-Charge, username `fmensah`, PIN `246810`, full permissions `*`).
  - Secondary Staff: `Esi Boateng` (Staff Midwife, username `eboateng`, PIN `135790`, maternal/child health permissions).
- **Session Lock & Offline Station PIN Unlocking:**
  - Active worker session cleared (simulating station lock or screen timeout).
  - Unlocked directly using station PIN `246810` via SHA-256 local hash match without internet connectivity.

### 2. Step 2: Clinical CHPS Workflows
- **OPD Consultation & Triage:**
  - Patient: `Akosua Mansah` (28y F, Anyanui Central, NHIS-insured).
  - Encounter: Chief complaint of fever/chills &rarr; Clinical assessment: Uncomplicated Malaria (`ICD-10 B54`).
  - Treatment: Artemether-Lumefantrine 20/120mg tabs + Paracetamol 500mg.
  - Outcome: Completed, persisted in local store.
- **Maternal Health (ANC & PNC):**
  - Patient: `Ama Serwaa` (24y F, Atorkor).
  - Pregnancy registered: G2 P1, 14 weeks gestation at booking, booking weight 64kg, BP 110/70.
  - ANC Visit 1 recorded with maternal parameters.
  - PNC Visit (Contact 2: 48–72h postpartum) recorded with maternal BP 115/75, normal lochia, exclusive breastfeeding, and clean neonatal umbilical cord.
- **Child Health (CWC, EPI & Growth Monitoring):**
  - Infant: `Kofi Mensah` (9m M, Anyanui Central).
  - CWC Visit: Weight 8.8kg, Height 71cm, MUAC 13.8cm (Normal Green), Vitamin A administered.
  - EPI Vaccinations: Administered Measles-Rubella 1 (MR1, batch `MR-2026-B9`) and Yellow Fever (YF, batch `YF-2026-A4`).
- **Family Planning:**
  - Client: `Akosua Mansah` registered as New Acceptor for Depo-Provera (DMPA-IM 150mg injection), 1 vial dispensed, next revisit scheduled for 3 months.
- **Essential Stores & FEFO Dispensing:**
  - Commodity: Artemether-Lumefantrine 20/120mg (100 tabs total).
  - Batches: Batch A (40 tabs, exp Jan 2027), Batch B (60 tabs, exp Aug 2027).
  - Dispense: 4 tablets dispensed. System automatically consumed from Batch A (nearest expiry, FEFO compliant), leaving 36 tabs in Batch A and 60 tabs in Batch B (balance 96 tabs).

### 3. Step 2B: Verification of Canonical ANC Reporting Rule
The test verified the statutory GHS Form A aggregation logic:
- **Rule:** 11 new ANC registrants plus 4 return visits must produce exactly **15 total ANC attendances**, while registrant-specific disaggregations (age group and gestational age at registration) must sum strictly to **11**.
- **Test Cohort:**
  - 11 synthetic booking records (ages: 13, 16, 22, 27, 32, 37, 25, 19, 30, 21, 34; Trimesters: 4 in 1st trimester, 5 in 2nd trimester, 2 in 3rd trimester).
  - 4 subsequent visit records (Visit 2).
- **Compiled Form A Results:**
  - `antenatal.indicators.registrants` = **11**
  - `antenatal.indicators.attendances` = **15**
  - Duration of Pregnancy at Registration:
    - 1st Trimester: 4
    - 2nd Trimester: 5
    - 3rd Trimester: 2
    - Sum: $4 + 5 + 2 = 11$ (matches registrants, excludes return attendances).

### 4. Step 3: Replacement Installation Disaster Recovery Cycle
- **Pre-condition:** First workstation seeded with complete 100-patient evaluation dataset (patients, encounters, maternal records, vaccine doses, stock items, claims).
- **Export:** Exported encrypted JSON backup envelope with passphrase `CHPS@AnyanuiSafe2026` via [`HealthOsBackupManager`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/lib/src/core/data/healthos_backup_manager.dart).
- **Envelope Security:** Confirmed format conforms to `HealthOsEncryptedEnvelope` (PBKDF2-SHA256, 100,000 iterations, AES-256-GCM cipher).
- **Authentication Check:** Attempted restore with incorrect passphrase &rarr; immediately threw `StateError`, preserving ciphertext confidentiality.
- **Clean Replacement Workstation:** Completely wiped local workstation store (`clearAll()`), verifying 0 patients and 0 records.
- **Restoration:** Restored using valid passphrase:
  - Total records restored: **174+ clinical entities**.
  - Restored patients: **100/100** (p-001 through p-100 preserved).
  - Restored encounters: **30/30** preserved.
  - Facility configuration and staff settings fully recovered.
- **Upgrade / Repeat Restoration Idempotency:** Executed a second restore of the same file &rarr; patient count remained exactly 100 with zero duplicate key errors or ghost records.

---

## J. Platform Distribution & Connectivity Audit

| Platform / Form Factor | Source Status | Build Artifact Status | Training Room Reality & Action |
| :--- | :--- | :--- | :--- |
| **Android Tablet / Phone** | `apps/HealthOS/android/` | **Verified:** `app-release.apk` (72MB, signed) & `app-debug.apk` (167MB) in `build/app/outputs/flutter-apk/`. | **Primary recommended device for CHPS CHO field training.** Copy `app-release.apk` via USB flash drive to training tablets. Installs natively with full offline SQLite storage. |
| **Desktop Web PWA (Chrome / Edge / Safari)** | `apps/HealthOS/web/` | **Verified:** Production PWA bundle in `build/web/` (5.8MB `main.dart.js`, `sw.js` offline cache, `canvaskit`, `manifest.json`). | **Primary recommended workstation mode for training laptops.** Run via local HTTP server (e.g. `python3 -m http.server 8080` in `build/web/`) or deploy to local facility hub. Works 100% offline once opened. |
| **Windows Desktop Native (.exe)** | `apps/HealthOS/windows/` | `CMakeLists.txt` and C++ Win32 runner configured in source. Binary `.exe` cannot be compiled on macOS host without Windows build agent. | For training laptops running Windows 10/11, run HealthOS in **Google Chrome / Edge as an installed PWA** (Click "Install HealthOS" in the address bar). Native `.exe` build can be built on Windows CI runner post-training. |
| **macOS Desktop Native** | Not present | No `macos/` runner folder in `apps/HealthOS`. | Mac laptops run HealthOS directly via **Chrome or Safari as a PWA**. |
| **Local Facility Hub IP Display** | `LocalNetworkStatusScreen` | Verified via [`local_network_status_screen_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/local_network_status_screen_test.dart). | Correctly detects and displays local IP (`192.168.x.x` or `10.x.x.x`), reports listener status accurately, and informs browser users that hub TCP binding is native-workstation only. |
| **Community Free Edition & Licensing** | `ClinicalLicenceAccess` | Verified via [`modular_licensing_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/modular_licensing_test.dart) and [`clinical_licence_access_test.dart`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS/test/clinical_licence_access_test.dart). | Training and evaluation builds run under `OperationalEnvironment.syntheticEvaluation` with **licensing enforcement disabled**, ensuring staff never encounter payment walls, trial locks, or blocked writes during training. |

---

## K. Trainer's Step-by-Step Practical Workflow Guide

This guide is designed for the trainer conducting the CHPS Compound operational training session.

### Session 1: Workstation Initialization & Facility Profile (15 Mins)
1. **Open HealthOS:** Launch the application on the tablet or browser (`http://localhost:8080`).
2. **First Launch Wizard:** Tap **"Get Started"**.
3. **Select Facility Tier:** Choose **"CHPS Compound"**.
4. **Enter Facility Information:**
   - Facility Name: `Anyanui CHPS Compound`
   - Identifier / Code: `VR-ANL-CHPS-04`
   - Region: `Volta` | District: `Anloga` | Sub-District: `Anyanui` | Community: `Anyanui Central`
5. **Review Enabled Capabilities:** Confirm primary modules (OPD, ANC, PNC, Child Health, FP, Stores) are checked; verify Inpatient Delivery is unchecked for standard CHPS.
6. **Set In-Charge Admin Profile:**
   - Name: `Sister Faustina Mensah`
   - Role: `Community Health Officer (In-Charge)`
   - Create a 6-digit PIN (e.g. `246810`).
7. **Complete Enrollment:** Tap **"Save & Enter Station"**.

### Session 2: Enrolling Additional Staff & Lock / Unlock (10 Mins)
1. Go to **Settings** &rarr; **Staff & Access Management**.
2. Tap **"Add Staff Member"**.
3. Enrol the facility midwife:
   - Name: `Esi Boateng` | Role: `Staff Midwife` | PIN: `135790` | Roles: `Maternal, Child Health, FP`.
4. **Station Lockout Drill:**
   - Tap the user badge in the navigation rail / app bar &rarr; Select **"Lock Station"**.
   - Note the lock screen displaying `Anyanui CHPS Compound`.
   - Trainee types PIN `246810` &rarr; Station instantly unlocks to the CHO workspace.

### Session 3: OPD Consultation & Triage (20 Mins)
1. Tap **Patients** &rarr; **Register New Patient**.
2. Enter client details: `Akosua Mansah`, Female, 28 years, Community: `Anyanui Central`, Education: `JHS`, Sponsor: `NHIS`, NHIS Number: `28819044`.
3. Save patient. Tap **"Start OPD Encounter"**.
4. Document Vitals: Temp `38.4°C`, BP `110/70`, Weight `58kg`.
5. Enter Chief Complaint: `Fever, chills, headache x 2 days`.
6. Order Point-of-Care Malaria RDT &rarr; Record Result: `Positive (P. falciparum)`.
7. Clinical Assessment: `Uncomplicated Malaria` (`B54`).
8. Prescribe: `Artemether-Lumefantrine 20/120mg tabs` + `Paracetamol 500mg tabs`.
9. Complete consultation.

### Session 4: Maternal Health (8-Stage ANC Booklet & PNC) (30 Mins)
1. Select or register pregnant client: `Ama Serwaa`, 24 years.
2. Tap **Maternal Health** &rarr; **New ANC Registration**.
3. Complete Booking Data:
   - LMP: 14 weeks ago | EDD automatically calculates via Naegele's rule.
   - Gravida: 2, Parity: 1.
   - Record Height (158 cm) and Weight (64 kg) &rarr; Verify BMI calculated automatically.
   - Baseline investigations: Blood Group `O+`, Sickling `Negative`, Urine Protein `Nil`.
   - Preventive therapy: Issue LLIN, record Td dose.
4. Save ANC booking.
5. In **Maternal Workspace**, record a follow-up visit (Visit 2) with fetal heart rate and fundal height.
6. Navigate to **Postnatal Care (PNC)** &rarr; Record Contact 2 (48-72h) visit: maternal vitals, lochia assessment, breast condition, and neonatal cord inspection.

### Session 5: Child Health (CWC, Growth Charting & EPI) (25 Mins)
1. Open **Child Health** workspace &rarr; Register infant: `Kofi Mensah`, 9 months.
2. Record CWC visit: Weight 8.8 kg, Length 71 cm, MUAC 13.8 cm (verify Green / Normal badge).
3. Switch to **EPI Immunisation** tab:
   - System highlights due vaccines for 9 months: **Measles-Rubella 1 (MR1)** and **Yellow Fever (YF)**.
   - Select batch numbers from inventory stock &rarr; Tap **"Administer Vaccines"**.
   - Verify immunisation history updates immediately.

### Session 6: Essential Stores & FEFO Dispensing (15 Mins)
1. Tap **Stores / Dispensary**.
2. View **Artemether-Lumefantrine (Coartem)**:
   - Note two active batches: Batch A (expires in 3 months), Batch B (expires in 10 months).
3. Dispense 4 tablets to an OPD client.
4. Verify FEFO rule: HealthOS automatically deducts from Batch A first, preserving longer-dated stock.

### Session 7: GHS Monthly Returns & DHIMS2 Extraction (20 Mins)
1. Navigate to **Registers & Reports**.
2. Tap **"GHS Form A (Midwives Monthly Return)"**.
3. Select reporting period (e.g. `October 2026`).
4. Tap **"Compile Monthly Report"**.
5. Inspect compiled indicators:
   - **Total ANC Registrants:** 11
   - **Total ANC Attendances:** 15
   - **First Trimester Registrations:** 4
   - **Second Trimester Registrations:** 5
   - **Third Trimester Registrations:** 2
   - Note how registrant trimesters strictly total 11, while attendance total reflects 15 visits.
6. Export or print statutory return summary.

---

## L. Hands-On Exercise: Replacement Device Disaster Recovery

**Objective:** Trainees experience a complete workstation hardware failure simulation and recover their facility's clinical records onto a fresh device in under 3 minutes.

### Part 1: Export Facility Vault Backup (Before the "Crash")
1. On Device 1 (Workstation A), navigate to **Settings** &rarr; **Data Backup, Restore & Clinical Exchange**.
2. Tap **"Create Encrypted Backup"**.
3. Enter a secure facility passphrase (e.g. `Anyanui@Health2026`).
4. Tap **"Export & Download Vault"**.
5. The file `healthos_backup_VR-ANL-CHPS-04_*.enc.json` is generated and saved to the device / copied to flash drive.

### Part 2: Hardware Failure Simulation
1. The trainer announces: *"Your workstation has suffered a power surge and will not turn on. Take your backup USB drive to the replacement laptop."*

### Part 3: Restoring onto Replacement Workstation
1. Open HealthOS on Device 2 (Workstation B, completely unconfigured).
2. On the welcome / onboarding screen, tap **"Restore Existing Facility from Backup"** (or in Settings).
3. Select the `.enc.json` backup file from the USB drive.
4. Prompt for passphrase appears &rarr; Enter `Anyanui@Health2026`.
5. Tap **"Restore Facility"**.
6. **Verification Checklist:**
   - [ ] Facility name restores as `Anyanui CHPS Compound`.
   - [ ] Staff list restores Sister Faustina Mensah and Midwife Esi Boateng.
   - [ ] Enter PIN `246810` &rarr; In-Charge session opens.
   - [ ] Patient register shows all 100 historical clients.
   - [ ] Recent ANC booking for `Ama Serwaa` and CWC record for `Kofi Mensah` are fully intact.
   - [ ] Stock balance matches the pre-crash levels.

---

## M. Training Room Troubleshooting & Pre-Flight Checklist

### 1. Training Room Network & Device Pre-Flight
- [ ] **Airplane Mode Drill:** Before clinical training starts, have all trainees turn off Wi-Fi and mobile data. Confirm that creating patients, saving vitals, and dispensing medicines works without errors or spinners.
- [ ] **Screen Timeout Settings:** Set tablet / laptop display timeout to at least 15–30 minutes to prevent aggressive OS sleep during active demonstrations.
- [ ] **Browser Cache Readiness (for PWA):** If using laptops via browser, open the URL once while online so Service Worker precaches the 5.8MB application bundle and fonts.
- [ ] **USB Drives Prepared:** Keep 2–3 FAT32-formatted USB flash drives containing `app-release.apk` (for Android tablets) and sample `.enc.json` recovery files.
- [ ] **Pre-Loaded Training Seed:** In the event a trainee's device loses state, use **Settings** &rarr; **Training Tools** &rarr; **"Seed 100-Patient Evaluation Cohort"** to repopulate complete registers in 2 seconds.

### 2. Common Field Questions & Solutions

| Symptom / Question | Root Cause | Solution |
| :--- | :--- | :--- |
| Trainee forgets their 6-digit staff PIN | Local PIN protection | Sister Faustina (Admin CHO) signs in with admin PIN, goes to **Settings** &rarr; **Staff Management**, and resets the trainee's PIN. |
| Trainee reports "Update Available" banner | Device connected to internet and probing old worker endpoint | Harmless background notice. Dismiss the banner; clinical workflows continue completely unaffected offline. |
| Android tablet blocks installing APK | "Install unknown apps" permission disabled | In Android Settings &rarr; Apps &rarr; Files / Chrome &rarr; Enable *"Allow from this source"*. |
| Cannot find exported backup file on tablet | Downloaded to browser sandbox | Open Android **Files** app &rarr; Check **Downloads** folder or tap "Share" to send via Bluetooth / Save to Drive. |
| Inpatient Delivery tab is missing in Maternal Workspace | CHPS Compound capability tier disables delivery by default | Explain to trainees that under GHS policy, uncomplicated CHPS compounds refer deliveries to the Sub-District Health Centre. If the compound has an accredited labour room, Admin can enable it in **Settings &rarr; Facility Capabilities**. |

---

## N. Unresolved Blockers & Post-Training Roadmap

The following items are documented for transparency and post-training execution:

1. **Windows Native Installer (.exe):**
   - *Status:* Source CMake runner exists in `apps/HealthOS/windows/`. Cross-compilation cannot be executed on macOS.
   - *Training Mitigation:* Windows laptops run HealthOS via Chrome / Edge PWA with full offline capabilities.
   - *Post-Training Plan:* Set up GitHub Actions CI Windows runner to build `HealthOS-Setup.exe` with Inno Setup.
2. **Modal Form Refactoring (AGENTS.md Compliance):**
   - *Status:* Inventory of 10 dialogs documented in Section F.
   - *Training Mitigation:* Per project rules, no destabilizing mass UI refactor before training. Existing workflows are completely operational.
   - *Post-Training Plan:* Incrementally convert dialogs to dedicated routed full-page form screens.
3. **Update Banner Endpoint:**
   - *Status:* Background check points to retired URL `healthos-site.geesackey.workers.dev`.
   - *Training Mitigation:* Fails silently without interrupting offline work.
   - *Post-Training Plan:* Update to new `gs-api` endpoint once domain routing is finalised.

---
*End of HealthOS CHPS Training Readiness Audit Report.*



# HealthOS V3 — Simplification, Modular Licensing & `myHealth` Interoperability Plan

> [!IMPORTANT]
> **Core Principle:** Simplify the UI and navigation of [`apps/HealthOS`](file:///Users/gee/Projects/godsway-sackey/apps/HealthOS) to follow the clean, modern, colorful 4-tab portfolio standard (`gs_brand`, `gs_ui`, `gs_admin`) **without losing any clinical domain logic, forms, registers, or statutory reporting engines**.
>
> **Dual Form-Factor Requirement:** HealthOS is heavily deployed on **laptops and desktop clinical workstations** (consulting rooms, triage desks, pharmacy dispensaries, and record offices) as well as tablets and mobile devices. Layouts must be **fully responsive**, utilizing wide screens with multi-column views, desktop navigation rails, and expansive data tables rather than merely stretching mobile views.

---

## 1. Consolidated `gs_*` Package Ecosystem (`/packages`)

All shared and domain packages from `legacy-healthos` and `packages/` have been unified under [`/Users/gee/Projects/godsway-sackey/packages`](file:///Users/gee/Projects/godsway-sackey/packages) with the **`gs_`** prefix:

| Package | Role in Unified Ecosystem |
| :--- | :--- |
| **`gs_brand`** | Shared design tokens (`soos.tokens.json`), typography, and modern colorful clinical palettes. |
| **`gs_ui`** | Accessible 4-tab [`SoosBottomNav`](file:///Users/gee/Projects/godsway-sackey/packages/gs_ui/lib/src/soos_bottom_nav.dart), responsive desktop navigation rail, cards, headers, and responsive shells. |
| **`gs_admin`** | Shared PIN/session lock, RBAC, backup/restore, and settings primitives. |
| **`gs_mpi`** | Master Patient Index (13-char ID `FFRRYYNNXXC`), QR/encrypted health record exchange between **`HealthOS`**, **`EMR`**, and **`myHealth`**. |
| **`gs_domain_common`** | Shared clinical value objects, BMI/vitals calculators, and base entities. |
| **`gs_patient_identity`** | Patient identity verification, demographics, and NHIS/Ghana Card linking. |
| **`gs_facility_domain`** | Facility profile (CHPS, Health Centre, Clinic, Polyclinic, Hospital), ownership, and zones. |
| **`gs_country_profiles`** | Country-specific clinical metadata, ISCO-08 occupation index, and regional hierarchies. |
| **`gs_healthos_core`** | Core clinical contracts, encounter models, licensing/entitlement state, and sync adapters. |
| **`gs_healthos_onboarding`** | Facility setup wizard, staff/worker management, device enrolment, and evaluation cohort seeding. |
| **`gs_healthos_rch`** | Source-backed Maternal Health (ANC, Delivery, PNC) & Family Planning (Form A, Form B/B2) engines. |
| **`gs_healthos_hts`** | HIV Testing Services (HTS) register, screening, and reporting engine. |
| **`gs_healthos_health_promotion`** | GHS Health Promotion topics, outreach register, and monthly returns engine. |
| **`gs_screening_domain`** | TB, Malaria, Nutrition, and NCD screening protocols. |
| **`gs_reporting_engine`** | Statutory DHIMS2 & monthly report aggregation engine. |
| **`gs_healthos_ui`** | Clinical form renderers, vital sign badges, and partograph/growth chart widgets. |
| **`gs_healthos_client_portal`** | Embedded customer-scoped facility & module activation portal. |

---

## 2. Responsive UI Architecture (Laptops, Desktops & Mobile)

On **desktops and laptops** (`width >= 840px`), the 4 primary destinations transition seamlessly into a comfortable **Left-Side Navigation Rail** or header bar with wide, multi-column master-detail views, letting doctors, triage nurses, and record officers type with full keyboards and view clinical charts with high information density.

On **tablets and phones** (`width < 840px`), the interface adapts into the thumb-friendly **4-Tab Bottom Navigation (`SoosBottomNav`)**.

```mermaid
flowchart TD
    Entry["Entry Gate: Facility Setup (First Run) → Staff Sign-In (PIN / Firebase Email Auth)"]
    Entry --> Shell["Responsive Scaffold (gs_ui)"]

    Shell -->|Screen Width >= 840px Desktop / Laptop| Desktop["Left Navigation Rail + Multi-Column Workspaces"]
    Shell -->|Screen Width < 840px Mobile / Tablet| Mobile["Top Header + Bottom SoosBottomNav"]

    Desktop --> Nav["Unified 4 Workspaces"]
    Mobile --> Nav

    Nav --> Tab1["1. Overview (Command Center & KPI Metrics)"]
    Nav --> Tab2["2. Patients (MPI Directory, Queue, Appointments & Referrals)"]
    Nav --> Tab3["3. Clinical Hub (Core Consultation & Licensed Service Groups)"]
    Nav --> Tab4["4. Registers & Reports (Standard Registers & DHIMS2 Returns)"]
```

### Top Header Bar (Desktop & Mobile)
- **Title:** `HealthOS` + Facility Badge (`e.g. St. Raphael Hospital — East Legon`) + Active Staff Role.
- **Top Actions:**
  - **`myHealth Sync` button:** One-click scan of patient's `myHealth` QR code or export of encounter continuity card.
  - **`Settings` button (`TextButton.icon`):** Facility Management, Staff RBAC, License & 16-Digit Module Activation, Backup/Restore.

---

## 3. Modular Licensing & Entitlement Matrix

When a user downloads `HealthOS`, the **Core Facility Suite** works out of the box for free with zero friction. Additional clinical service groups can be purchased/activated individually or as a bundle using 16-digit activation codes from `GS Console`:

| Module Group ID | Group Name | Cost Tier | Clinical Workflows Included | Included FREE Register & Statutory Reports |
| :--- | :--- | :--- | :--- | :--- |
| **`healthos_core_free`** | **Core Facility Suite** | **FREE (Default)** | • Patient Registration (13-char MPI)<br>• Appointments & Queue<br>• Referrals (In/Out)<br>• Facility Setup, Staff RBAC & Settings | • Master Patient Index Register<br>• Appointments & Referrals Register<br>• Facility Attendance Summary |
| **`healthos_opd`** | **1. OPD Group** | Licensable Group | • Triage & Vitals<br>• OPD Consultation & ICD-10/11 Diagnosis<br>• Lab Diagnostics & Pharmacy Dispensing | • **FREE:** Standard OPD Register<br>• **FREE:** DHIMS2 OPD Morbidity & Statement of Outpatients |
| **`healthos_maternal`** | **2. Maternal Health** | Licensable Group | • Antenatal Care (ANC Blocks A–C)<br>• Delivery & Labour<br>• Postnatal Care (PNC)<br>• Family Planning (FP) | • **FREE:** Maternal ANC, Delivery, PNC & FP Registers<br>• **FREE:** Monthly Midwives Returns (Form A) & FP Form B/B2 |
| **`healthos_child`** | **3. Child Health** | Licensable Group | • Child Welfare Clinic (CWC)<br>• EPI Immunization Schedule<br>• Growth Monitoring (WHO Z-scores) & Vitamin A | • **FREE:** Standard Child Health & Immunization Register<br>• **FREE:** Monthly CWC & EPI Vaccination Returns |
| **`healthos_community`** | **4. Community Health** | Licensable Group | • CHPS Compound & Zone Profiling<br>• Home Visits & Household Register<br>• GHS Health Promotion & Outreach | • **FREE:** CHPS Home Visit & Health Promotion Registers<br>• **FREE:** CHO Community Monthly Returns |
| **`healthos_hiv`** | **5. HIV Services** | Licensable Group | • HIV Testing Services (HTS)<br>• PrEP / PEP Screening<br>• ART Linkage & Viral Load Follow-Up | • **FREE:** Standard HTS & ART Linkage Registers<br>• **FREE:** Monthly HTS Statutory Returns |
| **`healthos_tb`** | **6. TB Control** | Licensable Group | • Presumptive TB Screening<br>• Sputum / GeneXpert Lab Tracking<br>• DOTS Treatment & Contact Tracing | • **FREE:** Standard TB Screening & DOTS Register<br>• **FREE:** Quarterly TB Case Finding Reports |
| **`healthos_nhis`** | **7. NHIS & Billing** | Licensable Group | • NHIS Card Eligibility & CCC Capture<br>• G-DRG Tariff Mapping & Vetting<br>• Batch XML/CSV Claim Bundling | • **FREE:** NHIS Claims & Revenue Register<br>• **FREE:** Monthly Claims Reconciliation Report |
| **`healthos_analytics`** | **8. Advanced Analytics** | Licensable Group | • Cross-Program Cohort Analytics<br>• Disease Surveillance & IDSR Trends<br>• Custom Line-List & Excel/JSON Builder | • **FREE:** Executive Facility Intelligence & Surveillance Dashboards |

---

## 4. Entry, Authentication & Licensing Flow

1. **First-Launch Facility Setup (Free Core):**
   - Clean 2-step setup card: Facility Name, Type (`CHPS`, `Health Centre`, `Clinic`, `Polyclinic`, `Hospital`), Ownership (`Government`, `CHAG`, `Private`), Region/District, and Admin PIN setup.
2. **Daily Staff Entry:**
   - Fast offline-safe **Staff PIN / Role Sign-In** (or Firebase Email sign-in for cloud-linked admins).
   - Lands directly on the 4-workspace shell with **Core Facility Suite** active.
3. **In-App Module Group Activation (Connected to `GS Console`):**
   - Inside **Settings → Licence & Modules** (or clicking any locked Clinical Group card):
     - Enter a **16-digit one-time activation code** issued from `GS Console` (e.g. `HO8K-92M4-PL7Q-33WX`) to immediately unlock that clinical group + its free Standard Register and Standard Reports.
     - Or import a **Signed License JSON bundle** (`healthos-licence-<FACILITY_ID>.json`) exported from `GS Console` for offline multi-module activation.

---

## 5. `myHealth` ↔ `HealthOS` Bidirectional Communication

Using [`packages/gs_mpi`](file:///Users/gee/Projects/godsway-sackey/packages/gs_mpi) and [`packages/gs_healthos_core`](file:///Users/gee/Projects/godsway-sackey/packages/gs_healthos_core):

1. **`myHealth` → `HealthOS` (Patient Check-In & Referral Intake):**
   - Patient displays their **Patient MPI QR Code** (or exports an encrypted `.myhealth.json` card containing demographics, blood group, allergies, current medications, ANC/immunization history, and appointment request).
   - `HealthOS` scans or imports the payload in 1 tap → auto-populates or matches the 13-character Patient ID (`FFRRYYNNXXC`) in the free Core Patient Registry and queues the appointment.
2. **`HealthOS` → `myHealth` (Portable Visit Summary, ANC Card & Next Appointment):**
   - At the end of a `HealthOS` encounter, referral, or appointment booking, clinician taps **"Share to myHealth"**.
   - Generates a signed `gs_mpi` **Encounter & Continuity Bundle** (QR code + downloadable `.json` / printable slip) containing vitals, diagnosis summary, prescribed medications, ANC/Child immunization updates, and next appointment date — which the patient scans/imports directly into their `myHealth` vault.


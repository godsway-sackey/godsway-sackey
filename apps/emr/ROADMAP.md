# EMR App — Roadmap to Full Completion

**Application:** EMR (Primary Healthcare Electronic Medical Records & GHS Registers)  
**Target Domain:** `emr.godsway-sackey.org`  
**Location:** `apps/emr`  
**Target Maturity:** Production-Grade Offline-First Health Centre & Hospital EMR  

---

## 1. Vision & Strategic Direction

Elevate EMR into Ghana's most reliable, intuitive, and zero-cost offline clinical workstation for primary healthcare workers. It will seamlessly bridge the gap between bedside patient care and national epidemiological surveillance by eliminating manual paper tallying, enforcing clinical decision safety, and synchronizing clinical records between community clinics and district hospitals.

---

## 2. Phased Development Plan

```mermaid
flowchart LR
    P1["Phase 1: Persistent Encrypted Clinical DB"] --> P2["Phase 2: Dispensary Inventory & Lab Orders"]
    P2 --> P3["Phase 3: Clinical Decision Support & Triage"]
    P3 --> P4["Phase 4: DHIMS2 / e-Tracker Interoperability"]
```

### Phase 1: Persistent Encrypted Database Engine (High Priority)
- **Persistent Storage**:
  - Replace in-memory `EmrStore` with SQLite/Drift encrypted via SQLCipher / AES-256 GCM.
  - ACID transactions for clinical encounter entry, register tally updates, and patient dossier changes.
  - Multi-facility database partitioning allowing district health directorates to review clinic branches cleanly.
- **Biometric & National ID Card Integration**:
  - Direct lookup and validation of Ghana Card PIN (`GHA-XXXXXXXXX-X`) and NHIS card numbers.
  - Scannable patient QR wristbands / health cards generated directly from the 13-character MPI code.

### Phase 2: Dispensary Inventory & Laboratory Specimen Management
- **Integrated Dispensary Module**:
  - Formulary based on the official Ghana National Essential Medicines List (EML).
  - Prescriptions written in consultation automatically route to the dispensary queue.
  - Dispensing medications automatically deducts from pharmacy inventory with batch and expiry tracking.
- **Laboratory & Diagnostics Tracking**:
  - Request investigation orders (Malaria RDT, Hemoglobin, Blood Glucose, Urinalysis, Sputum AFB).
  - Enter test results with automated abnormal range flags (critical lows and highs).

### Phase 3: Clinical Decision Support (CDS) & Emergency Triage
- **Integrated Management of Childhood Illness (IMCI)**:
  - Automated pediatric dosage calculator based on patient weight and age.
  - Red-flag danger sign prompts (lethargy, chest indrawing, stridor, severe acute malnutrition).
- **Maternal Health Early Warning System**:
  - Automatic alerts during ANC/Labour for pre-eclampsia (elevated systolic/diastolic BP + proteinuria), hemorrhage risk, or obstructed labour.
- **Automated Immunization Scheduler**:
  - Calculates exact vaccine due dates based on the GHS Expanded Programme on Immunization (EPI) schedule (BCG, OPV, Penta, Rota, Measles-Rubella).

### Phase 4: National DHIMS2 & Inter-Facility Sync
- **DHIMS2 Aggregate Export**:
  - 1-click export of the 9 monthly reports directly into Ghana DHIMS2 XML/ADX format for zero-manual-entry data submission to the District Health Administration.
- **Peer-to-Peer Facility Sync (Community to Hospital Referral)**:
  - Encrypted Wi-Fi or USB sync bundle exchange between rural CHPS compounds and District General Hospitals, enabling longitudinal patient continuity of care.


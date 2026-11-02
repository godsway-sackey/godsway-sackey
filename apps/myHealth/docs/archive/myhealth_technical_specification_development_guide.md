# Technical Specification & Development Guide: myHealth Platform

## 1. Executive Summary
**myHealth** is an offline-first, patient-centric mobile application acting as a digital health vault. It leverages a Master Patient Index (MPI) to generate a globally unique Universal Health ID (UUID) for each user. The app aggregates FHIR-compliant health records and interfaces directly with a connected suite of enterprise health OS platforms: **ClinicOS, PharmacyOS, Diagnostics OS, and WellReach**. 

A core differentiator is its deep hardware integration, allowing zero-connectivity data portability via encrypted QR, NFC, and Bluetooth Low Energy (BLE) transfers.

---

## 2. Frontend Architecture (Mobile Client)
The frontend will be built using **Flutter**, targeting iOS and Android from a single codebase, ensuring consistency across high-end smartphones and low-cost Android devices prevalent in remote areas.

### 2.1 Core Tech Stack
*   **Framework:** Flutter (Dart)
*   **State Management:** Riverpod (Recommended for scalable, reactive state) or BLoC.
*   **Local Database (Offline Vault):** **Isar Database** (Extremely fast, NoSQL Flutter DB, perfect for querying FHIR JSON offline) or **SQLite**.
*   **Secure Storage:** `flutter_secure_storage` (To store the user's private encryption keys, biometric tokens, and JWTs in the device's native Keystore/Keychain).
*   **Networking:** `dio` (For advanced HTTP requests, interceptors, and robust retry-logic when online).

### 2.2 Hardware & Sensor Integrations
*   **Camera/QR:** `mobile_scanner` (Fastest barcode scanning for device pairing).
*   **Bluetooth (BLE):** `flutter_blue_plus` (For peer-to-peer payload transfer to ClinicOS tablets).
*   **NFC:** `nfc_manager` (For rapid "tap-to-share" functionality).
*   **Biometrics:** `local_auth` (FaceID/Fingerprint required to open the app or initiate a data export/share).

### 2.3 UI/UX Structure
*   **Design System:** Material 3 adapted with the custom Tailwind-style aesthetic (Brand Yellow, Dark Gray cards) established in the HTML prototype.
*   **Navigation:** Persistent bottom navigation (Home, Records, Services, Profile).
*   **Offline Indicators:** Clear visual cues when the app is operating from the local cache vs. actively syncing with the cloud.

---

## 3. Backend Architecture
The backend serves as the orchestration layer, syncing data between the mobile app's offline vault and the four primary ecosystem apps.

### 3.1 Core Tech Stack
*   **API Gateway / Microservices:** **Node.js with NestJS** (TypeScript) or **Go**. NestJS is highly recommended if your ecosystem apps are web-based (React/Angular), allowing code sharing.
*   **Primary Database (MPI & Relations):** **PostgreSQL**. Handles the Master Patient Index, UUID generation, user accounts, and Family Tree linking.
*   **Health Data Store:** **MongoDB** or **Google Cloud Healthcare API**. FHIR (Fast Healthcare Interoperability Resources) data is heavily nested JSON. A document database or a managed FHIR server is required here.
*   **Message Broker (For Event-Driven Features):** **RabbitMQ** or **Apache Kafka**. Crucial for the "AI Guardian" feature to listen to events across the OS ecosystem in real-time.

### 3.2 Master Patient Index (MPI) & Universal ID
*   **Format:** System-generated UUID (e.g., `UUID-84A-92F-11C`).
*   **Resolution:** The Backend MPI service resolves this UUID across all fragmented databases. When a user presents their UUID at a ClinicOS facility, the MPI routes their historical data from Diagnostics OS and PharmacyOS to that specific clinic instance.

---

## 4. Security & Offline Portability Protocols (Crucial)
This is the core engineering challenge: moving data securely without the internet.

### 4.1 Data at Rest (On Device)
*   All FHIR records stored in the local Isar database are encrypted using **AES-GCM-256**.
*   The decryption key is stored in the device Keystore/Keychain and requires biometric authentication to unlock.

### 4.2 Offline Peer-to-Peer Transfer Flow (QR + BLE)
*As established in the prototype's "Share Data" flow:*
1.  **Selection:** User selects records (e.g., Vitals, Meds).
2.  **QR Generation (Handshake):** The myHealth app generates an ephemeral (temporary) public key and a random session ID, displaying them as a QR code.
3.  **Scan (Verification):** The doctor's ClinicOS tablet scans the QR code.
4.  **BLE Connection:** The tablet uses the scanned data to securely pair with the patient's phone via Bluetooth Low Energy.
5.  **Encrypted Payload:** myHealth encrypts the selected FHIR JSON payload using the session keys and transmits it over BLE.
6.  **Self-Destruct (Optional):** The payload header contains a `Time-To-Live` (TTL) timestamp. ClinicOS is programmed to delete the record locally after 24 hours unless officially ingested into their main EHR.

---

## 5. Technical Implementation of Future Features

### 5.1 AI "Guardian" Conflict Alerts
*   **Architecture:** Event-Driven. 
*   **Flow:** When a doctor submits a prescription via ClinicOS, an event is published to RabbitMQ. The AI Guardian microservice consumes this event, queries the user's latest labs (Diagnostics OS) and active meds (PharmacyOS), and runs a rules engine (e.g., using an API like First Databank or ClinicalKey). If a conflict is found, it synchronously blocks the ClinicOS submission and alerts the doctor.

### 5.2 USSD / SMS Emergency Ping
*   **Integration:** Twilio or Africa's Talking API.
*   **Flow:** Paramedic dials `*123*UUID#`. The telecom provider routes this to your backend webhook. The backend verifies the paramedic's registered phone number, pulls the emergency subset of the patient's FHIR record (Blood type, Allergies), and returns it as a formatted SMS string.

### 5.3 Decentralized Clinical Trials (DCT)
*   **Data Pipeline:** Implement a secure Data Anonymization pipeline. When a user opts-in via the mobile app, their data is stripped of PII (Personally Identifiable Information), tagged with demographic markers, and moved to an isolated "Research Data Warehouse" (e.g., Snowflake or AWS Redshift) where researchers can query aggregates.

---

## 6. Development Phases (Roadmap)

### Phase 1: MVP & Foundation (Months 1-3)
*   **Backend:** Set up PostgreSQL (MPI), basic authentication, and FHIR document storage.
*   **Mobile (Flutter):** Build UI (Home, Records, Profile). Implement local secure storage and basic profile fetching.
*   **Integration:** Basic API connections to mock instances of ClinicOS and Diagnostics OS.

### Phase 2: The Offline Vault & Portability (Months 4-6)
*   **Mobile:** Implement Isar DB for offline caching.
*   **Hardware:** Build the QR code generation, Camera scanning, and BLE/NFC data transfer protocols.
*   **Ecosystem:** Build the receiving end on ClinicOS (tablet app) to accept offline payloads.

### Phase 3: Ecosystem Automation & Family Management (Months 7-9)
*   **Backend:** Implement relational database structures for Master/Sub UUIDs (Family management).
*   **Event-Driven:** Set up message brokers for cross-app automation (e.g., WellReach flagging high BP -> ClinicOS appointment queued).

### Phase 4: Advanced Features (Months 10+)
*   **AI Integrations:** AI Guardian conflict alerts and predictive wellness scoring.
*   **Telecom:** USSD emergency access integration.
*   **Monetization:** Build out the anonymous clinical trial matching portal.
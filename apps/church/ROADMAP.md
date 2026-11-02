# Church App — Roadmap to Full Completion

**Application:** Church Management & Cashbook  
**Target Domain:** `church.godsway-sackey.org` (Pages: `gs-church.pages.dev`)  
**Location:** `apps/church`  
**Target Maturity:** Production-Grade Independent Church Application  

---

## 1. Vision & Strategic Direction

Elevate Church from an in-memory prototype into an uncompromising, production-grade, zero-subscription digital parish record. The system provides unbreakable offline data persistence, cryptographic financial integrity, automated visitor care pipelines, and seamless multi-device collaboration for church leaders.

---

## 2. Phased Development Plan

```mermaid
flowchart LR
    P1["Phase 1: Persistent Offline Storage (Done)"] --> P2["Phase 2: Cryptographic Ledger & Envelopes"]
    P2 --> P3["Phase 3: Pastoral Care & Follow-Up"]
    P3 --> P4["Phase 4: Encrypted Peer Sync & Statements"]
```

### Phase 1: Persistent Local Storage Engine (Completed ✓)
- **Persistent Database Layer (Done ✓)**:
  - Upgraded to `GsOfflineDatabase` (`gs_db_gs-church`) with Web IndexedDB and AES-256-GCM vault encryption at rest.
  - Automatic legacy `localStorage` migration without data loss.
  - PBKDF2-HMAC-SHA256 PIN hashing with brute-force lockout.
  - Role-based access control with `GsRole` app presets and module-level gate (`canAccessModule`).
  - Integrated `GsCloudAccountPanel` for Firebase Authentication (`geesackey-2`) and `gs-api` backend.
- **PWA Deployment Configuration (Done ✓)**:
  - Cloudflare Pages configuration template aligned to `name = "gs-church"`, `APP_SUBDOMAIN = "church.godsway-sackey.org"`, and `PAGES_DOMAIN = "gs-church.pages.dev"`.
  - Cache-first Service Worker (`gs-sw.js`) and PWA web manifest.
  - Clean web compilation with `flutter build web --release`.

### Phase 2: Cryptographic Financial Ledger & Tithe Envelopes
- **Immutable Transaction Chain & Reversals (Partially Done ✓)**:
  - Reversal-based correction model implemented (`reverseTransaction`); physical transaction deletion prohibited.
  - *Next:* Implement hash-chained ledger entries: each new transaction includes `SHA-256(previous_hash + entry_payload)`.
- **Tithe Envelopes & Giving Categories**:
  - Member envelope numbering system linked to member profiles.
  - Category breakdown: Tithes, First Fruits, Building Fund, Welfare, Missions, Thanksgiving, Special Appeal.
- **PDF Financial Statements**:
  - One-click branded PDF generation for quarterly congregational meetings and annual financial reviews.

### Phase 3: Pastoral Care, Groups & Visitor Follow-Up
- **Structured Visitor Care Pipeline**:
  - 4-week visitor engagement pipeline:
    - *Day 1:* Welcome SMS / WhatsApp greeting.
    - *Week 1:* Pastoral welfare call.
    - *Week 3:* Invitation to cell group / ministry fellowship.
    - *Month 2:* Conversion to full membership with history preservation.
- **Ministries & Cell Groups**:
  - Organize members into Home Cells / Small Groups, Choir, Ushers, Youth, Men's & Women's Fellowships.
  - Cell leaders take local group attendance on their phones.

### Phase 4: Encrypted Peer Sync & Giving Receipts
- **Multi-Device Local Wi-Fi Sync**:
  - Synchronize data between pastor's tablet and treasurer's laptop over local church Wi-Fi without uploading unencrypted member records to third-party cloud servers.
- **Digital Giving Receipts**:
  - Printable and shareable PDF/image contribution statements for donors (annual tax relief / church records).
- **Automated Offline Backup Reminder**:
  - Periodic prompts to export encrypted backup files to external USB drives or SD cards.

# GS portfolio date and data-management standard

**Last updated:** 2026-11-03  
**Status:** Shared standard with first implementation in EMR and myHealth. Other apps must be migrated form by form; this document does not certify universal deployment.

## Date and age UX: all apps

- Every **visible** date, date input, confirmation, report, filter and accessible date label is **DD-MM-YYYY** (e.g. 03-11-2026), with a selectable **calendar picker** wherever the user enters a date. A keyboard option is equally important. Avoid confusing numeric month-first formats.
- Use `GsDate.format`, `GsDate.parse`, and `GsDateField` from `packages/gs_ui`; never infer dates from browser locale. Validate days/months, leap years, future birthdays, and acceptable clinical/business ranges. Dates only (birthdays, appointment days) are calendar dates; timestamps retain their instant, UTC and facility timezone.
- **Transport and persistence remain ISO-8601**, preserving existing file formats, database schema, event timing and external integration contracts. Format only at the presentation boundary. Do **not** change ISO JSON into DD-MM-YYYY.
- For every form with both DOB and age, show **Date of birth first**. On a valid DOB, calculate complete age using birthday-relative year difference and make the calculated age read-only. When DOB is unknown, allow **Estimated age** as an explicitly labelled, validated fallback. **Never fabricate a date such as 01 January from an estimated age**. Save estimated age only if DOB is absent. If exact DOB is later entered, clear the estimated-age field. Support infants/under-one-year cases with an age of 0 years and clear child-specific age units when clinically relevant.
- On read views, prefer an exact DOB-derived age whenever DOB exists, including legacy records that also contain a conflicting estimated age. Invalid future DOB must not produce a negative age.

## Shared data-management choices

Present one clear screen per app, with grouped actions rather than a combined page full of open QR frames, JSON text areas and cloud credentials:

| Choice | User-facing function | Required protection |
|---|---|---|
| **Send records** | Choose **all** or selected patients/records/data categories; review recipient and scope | Explicit authorisation + consent + AES-GCM encrypted JSON file + separate passphrase |
| **Receive records** | Select file, enter passphrase, inspect counts/scope, then import | Authenticated decryption, exact app/facility/member scope, version validation, non-destructive conflict handling |
| **Backup** | Save complete versioned encrypted local snapshot | Independently restorable .enc.json file, passphrase guidance and tested recovery |
| **Restore** | Verify encrypted backup and show non-destructive preview | Transactional restore or conservative merge with conflict review, integrity and rollback |
| **QR** | Reference / discover verified local pairing / short-lived invitation only | No clinical JSON, medical details or hundreds of successive QR frames; QR itself is never authorisation |
| **External CSV** | Purpose-limited de-identified line list only | Remove direct identifiers, exact DOB/dates, geolocation, free text and metadata that can identify people; small-data suppression and final human approval |
| **Optional private cloud** | Contact provider for a paid, separately hosted backup offering | No automatic data upload or trial code claiming cloud sync worked; customer consent, isolation and contract |

Never equate generating a file with delivery. Never expose a raw clinical payload in clipboard, QR, default unencrypted file export or verbose logs. Only permit the actual authorised user/facility to share data. For cross-organisation exchange, the sender and recipient must agree on a verified identity/consent mechanism and versioned format. Signing/encryption alone does not establish clinical authorisation.

### GS encrypted JSON wire envelope (v1)

The shared `gs_data_exchange` format is `gs-encrypted-exchange-v1`. It binds `app_id`, `facility_id` and `purpose` as associated authenticated data. Confidential contents use AES-256-GCM with random nonce/salt and PBKDF2-HMAC-SHA256; no plaintext patient fields are in the header. Initial app implementations require a recovery passphrase of at least 12 characters.

- Files may be saved/transferred over USB, local share sheet or offline Wi-Fi file transfer; no internet is required for file encryption/decryption.
- This format is **not** an identity certificate, invitation, LAN node, online activation or secure patient matching system. The passphrase must go through another trusted channel.
- Legacy myHealth `gs-myhealth-vault-encrypted-v2` backups are a different existing format; preserve old restore support. The new selected-record exchange is deliberately separate.
- Inter-app compatibility is **not automatic**. MyHealth exports `gs-myhealth` envelopes scoped to the selected facility, EMR exports `gs-emr` envelopes scoped to its facility; HealthOS must implement and test a deliberate `gs-myhealth` intake rather than disabling application binding.
- Do not claim complete offline sync from simple JSON merge: production requires consent, cross-device identities, local durable event journal, idempotence, conflict preview, atomic import and reconciliation. EMR currently has an in-memory demo store and timestamp-based merges; no real patient data until these are hardened.

### Clinical CSV warning

Even de-identified row-level data can be re-identified from rare attribute combinations or tiny cohorts. The first EMR external file contains **only row number, categorical sex and broad age bands**, and blocks exports with fewer than five records. This is minimal risk reduction, **not anonymous certification**. External sharing still requires permission, applicable ethics/privacy review and final manual scrutiny. Detailed identity-bearing CSV remains only for authorised internal operations, never the generic external-sharing action.

## Implementation inventory

| App | Date format | Data exchange / backup |
|---|---|---|
| EMR | `GsDateField` DOB-first registration added; other date fields remain to migrate | First encrypted JSON share/backup/receive and limited de-identified external CSV added; legacy internal merge safety incomplete |
| myHealth | Existing DD-MM-YYYY profile utilities; audit other input dates for calendar/age consistency | Existing encrypted-vault backup retained; selected-record share result now uses shared encrypted exchange; HealthOS receiver pending |
| HealthOS | Audit all dozens of clinical date controls and age logic against this standard; do not alter health calculations blindly | Existing clinical export/offline tools need scoped security, pairing and full native-node validation |
| Church / Store / Wealth / SmartSusu / Extract / QualiCode / GS Console | Shared widget available; migrate visible date fields with business-specific ranges | Each needs app-specific permission and storage-aware adapters; do not create patient-specific fields in unrelated apps |

## Release gates

- Review screenshots at 320, 390, 768 and 1280 logical px; accessibility and two-line button labels.
- Calendar picker + manual input; DOB known/unknown; birthday today/tomorrow; leap day; invalid future DOB; local time zone at midnight.
- Encrypt/decrypt, tamper, wrong key, wrong app, wrong facility, large files, file-cancel, read/write permission, platform-native file save and browser file download.
- Consent/selected vs full payload; no PII in QR or unencrypted clipboard; small CSV suppression.
- Restore into a **new** device and with duplicate/conflicting IDs; no silent data corruption; no fabricated sync-success state.
- Do not release clinical real-data mode until durable persistence, PIN hashing, RBAC and transaction-safe storage are proven. No Cloudflare backend deployment is implied by a front-end change.

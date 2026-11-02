# HealthOS / GHS ANC Register — two linked schemas (v1.1)

**Source:** User-provided photograph `ANC Register(2).jpg`, compared with earlier ClinicOS `anc_register.form.json`. This is a **source-mapped development schema**, not a certified reproduction of a complete GHS register or a substitute for clinical policy approval.

## Correct workflow

- Select an existing woman from the shared patient register; do not create a second patient identity.
- When the woman books for this pregnancy, create exactly **one pregnancy registration and exactly one ANC encounter, Visit 1**. Registration and Visit 1 share the same date.
- A patient can have more than one pregnancy over time, each with a different `pregnancyId` and ANC registration number.
- Every return visit is a separate `anc_subsequent_visit` record with the **same pregnancy ID**, numbered Visit 2, Visit 3, etc. Revisit records do **not** generate another registration.
- Capture actual observations, testing, counselling, prophylaxis and referrals as dated events, not merely as booleans on an aggregate register row.
- The original ANC Register view is a **projection** of one booking plus many visits. Form A counts registrations once and ANC attendances once per qualifying completed visit. Do not count a draft, voided event, test attempt or registration header as an additional attendance.

## Clarification: all clinical service groups are available at Visit 1 and later visits

- **Visit 1 is the first ANC attendance**, on the same date as registration: record demographics plus any measurements, initial and repeatable laboratory tests, PMTCT and preventive care performed or assessed at booking. Nothing is automatically marked performed.
- **Visit 2 onward reuses the same set of clinical service groups** (BP, weight, pregnancy assessment, lab investigations, PMTCT, Td/TT, IPT, ITN, referrals, follow-up), but records only what is done or assessed on that date. Clinical eligibility/timing must be checked against verified protocols.
- **Height** is generally a historical measured value displayed from the patient/previous visit; do not force re-entry or report an old value as a fresh measurement. Allow repeat measurement when clinically needed.
- **New schemas prefer `labProfile` for both visit types**, while `initialLabProfile` is accepted solely for compatible old data. Preserve older follow-up `haemoglobinGdl` and `labEventIds` but deduplicate on the same underlying lab event.
- Maintain one pregnancy registration per pregnancy, one Visit 1 linked to it, and one numbered record per subsequent attendance. Do not count the register header as a second visit.

## Files

- `ghs_anc_registration_visit1.schema.json`: one pregnancy booking **plus Visit 1**.
- `ghs_anc_subsequent_visit.schema.json`: one subsequent encounter, **visitNumber >= 2**.
- `example_booking_visit1.json` and `example_subsequent_visit2.json`: synthetic compatible fixtures (fictional and not patient data).
- `ghs_anc_photo_crosswalk.json`: field-by-field heading map, including low-confidence subheadings that need review.

## Source comparison notes

Visible on the left page: **S/No, Date, Reg. No, Name, Full Residential Address & Telephone No., Age, Parity, BP, WT (kg), HT (m), Gestation Age, EDD**, plus lab/PMTCT/preventive-care blocks. The right page has repeated columns for dated **Subsequent Visits** and visit-specific measures.

The earlier ClinicOS schema documents haemoglobin at registration and at 36 weeks, blood group, sickling, VDRL, PMTCT counselling/result/ARV, TT, IPT 1–3, ITN use and follow-up BP, weight, fundal height, fetal heart and referral. Some fine-print headings are not unambiguously legible in this image. They are labelled `photo_plus_prior_clinicos` in the crosswalk and **must be checked on a clearer original paper copy** before declaring exact field coverage.

The paper's first column within its **Subsequent Visits** block represents the next attendance following booking (digital Visit 2); subsequent-column numbering and actual ANC visit numbering must be mapped explicitly when printing.

The earlier ClinicOS form limits `subsequentVisits` to 12, but a fixed 12-visit upper bound is **not imposed** in the new schemas; the register can be extended through continuing encounters, without discarding care.

**HB at 36 weeks** is not universally a booking-day value. It can be recorded on Visit 1 if registration occurs at that stage and it is actually measured, or during any later visit. Render the original register column from that dated test event.

## Safety and data handling

- Screen display and manual entry dates: **dd-MM-yyyy**; JSON date-only storage: **YYYY-MM-DD** (ISO 8601). `format: date` requires format checking in the JSON Schema validator and strict calendar validation in application code.
- IDs in examples are fictional. UUIDv7, MPI linkage and folder IDs come from shared HealthOS identity services. ANC `REG. NO.` is distinct from the patient folder number and register row serial.
- No fabricated birth date from an approximate age; no automatically recorded clinical measurements.
- PMTCT details need restricted HTS access; use linked confidential events where possible and never expose raw HIV results in unrestricted ANC lists.
- The demonstrated status values do not substitute for facility/staff permissions or clinical sign-off.
- Do not assume `false` from a blank source cell; unknown, not tested and not applicable require distinct states.
- Save boundary validations: patient/facility/pregnancy link must agree; unique visit IDs; `visitNumber=1` is unique for pregnancy; booking `firstVisit.visitDate == registration.registrationDate`; subsequent visit numbering starts at 2, with no duplicate visit numbers per pregnancy; date must not precede booking; no claiming attendance for drafts or voided records. Cross-record checks require application/repository logic, not just JSON Schema.
- Do not display the current WHO or Ghana ANC recommended service as performed unless recorded. Clinical reference/eligibility algorithms require separate validation.

## Flutter integration

Use **one shared RCH ANC service** in `HealthOS/packages/healthos_rch`, consumed by both CHPS and Health Centre. UI steps: select woman → choose/new pregnancy → booking details → Visit 1 service data → Save / Complete; thereafter select pregnancy → Visit 2+ → review/save. Forms are single-column on mobile and tablet; the register table/print layout follows the validated original GHS paper source.

For back-entry of historical paper folders, support captured source serial/reg number and original field text, preserve provenance, and flag inconsistent transcription rather than silently overwrite it.

# myHealth Agent Instructions

Reviewed against local source and manifests: **15 September 2026**.
Read `../AGENTS.md` first. This directory belongs to the Health-root Git worktree;
inspect its status, branch, and HEAD and preserve unrelated changes. Existing
status/roadmap claims need checking against current source and tests.

Read `../docs/MYHEALTH.md` and relevant local `docs/`. myHealth is the free
Flutter/native patient companion, separate from the ClinicOS operational database.
It does not require a commercial product licence; binding and authorization still
control institutional exchange.

`lib/main.dart` starts the app. `lib/src/models/`, `presentation/`, `services/`,
and `theme/` contain its implementation. The services include native/web local
store and vault-path variants; preserve platform separation and patient-owned
local data. `pubspec.yaml` references sibling packages under `../packages/`.
Check those package consumers before changing shared Dart APIs.

Preserve package `myhealth`, native application IDs, vault/storage names, exchange
versions, consent state, and binding identities. myHealth can bind to sites operating under GS-SPACE3 90-day evaluation licenses. Do not give the companion direct
access to a site's private database or embed institutional privileged credentials.
Do not claim QR, Bluetooth, online sync, encryption, or a native release is verified
merely because a planned flow or platform directory exists.

## Validation

Use `flutter pub get` when dependency resolution is needed, `flutter analyze`,
and `flutter test`. For affected platform code, validate the appropriate native
or web target as well. Check restart/persistence, consent/revocation, and the
specific import/export/binding boundary with synthetic patient data.

## Patient companion grouped dashboard — 2026-11-03

The home screen uses grouped factual rows and four circular action shortcuts for Records, Family/Share, Facilities and NHIS. Keep the active dependent/profile boundary prominent, and **do not expose health record details across profiles**. Existing personal and family record retrieval, sharing/consent, emergency actions, tracking and facility handoff stay unchanged. The bottom navigation retains three destinations while managing a dependent and four for self; the rounded bar uses the *current* Godsway/alternate brand theme without forcing EMR crimson. Do not replace safety, medical forms or HealthOS bridge contracts for visual uniformity. Use actual record counts, not simulated health claims, and test phone/tablet/desktop and accessible text scaling.

## Updated simple UI and encrypted sharing — 2026-11-03

Do not reinstate the duplicated Records/Family bottom-navigation quick-action row on myHealth home. Primary Home/Records/Family/More navigation stays persistent and the current GS theme remains. Keep a distinct Share records action because it is not a bottom tab. Settings uses short, comprehensible labels.

`MyHealthShareBundle` continues to select and retain exactly consented fields and records, but the result screen must not expose full raw JSON in a technical preview or offer an unencrypted clipboard share. Prepare an authenticated encrypted .enc.json file through `gs_data_exchange`; the recipient must have a matching facility ID and a tested importer. Preserve legacy `gs-myhealth-vault-encrypted-v2` backup compatibility. Current HealthOS does not yet import `gs-myhealth` encrypted envelopes; do not claim cross-app transfer complete. Follow `docs/GS_DATE_DATA_MANAGEMENT_STANDARD.md` for all future dates, DOB/estimated age and external CSV.

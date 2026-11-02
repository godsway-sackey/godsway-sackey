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

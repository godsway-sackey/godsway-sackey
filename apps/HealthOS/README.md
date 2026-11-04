# HealthOS — local administration and clinical workstation (controlled preview)

HealthOS is a Flutter clinical information system for CHPS compounds, clinics and health centres. **Use synthetic/demo records only** until clinical safety, persistence, licence, access controls, backup and LAN-node reviews are complete.

## One simple initial setup

When there is no local administrator:
1. Select **Set Up a Facility** on the welcome screen (this legacy welcome label now opens **administrator setup first**, not a facility-registration form).
2. Enter **administrator name, username, PIN and PIN confirmation**. No facility, district, email or cloud password is required.
3. The PIN is stored using the shared GS **random-salt PBKDF2-HMAC-SHA256** utility. The newly created account is verified locally, then opens **HealthOS Administration** within the same session.
4. Administration offers **Single site** or **Multiple sites**, one **Facilities** list and **Add facility** action. The six required reporting fields are **Facility name, Facility type, Ownership, Region, District, and Sub-district**. They are collected here, not during first-time administrator/PIN setup.
5. Single site allows only one local facility. That facility may enter the existing licensed clinical workspace. On restart, unlock with the short local Username + PIN screen.
6. Multiple sites stores facility names and references in a local directory. **Only the primary site has a clinical store on this device.** Additional sites are marked **directory only** until independently isolated clinical data, secure device/node provisioning, and cross-site permissions are implemented (#47). Never switch clinical records between sites in a shared store.

There is no duplicate Quick Actions row in the optional online account portal. Local administrators do not need to enter that portal to manage their facilities. The portal remains secondary for approved remote account and invitation workflows, not a way to infer LAN connectivity.

## Test without changing production

From the repository's `apps/HealthOS` directory:

```sh
flutter pub get
flutter analyze
flutter test test/first_launch_screen_test.dart
flutter test test/navigation_simplification_test.dart
flutter test test/app_smoke_test.dart
flutter run -d chrome
```

Use a separate clean browser profile for new-install testing. **Do not clear actual browser records, change a live facility, or test with real patient records.**

## Security and deployment boundary

- Only the persisted worker account's salted PBKDF2 hash verifies PINs; inactive workers are rejected. No portal metadata, email, default PIN or plaintext onboarding credential can create an authenticated local worker.
- The provisioned primary facility saves all six reporting fields in the existing typed `Facility` record and JSON persistence (`name`, `facilityType`, `ownership`, `region`, `district`, `subdistrict`). Additional directory-only sites save their equivalent fields in the versioned local facility directory (`name`, `type`, `ownership`, `region`, `district`, `subdistrict`). These field values can be included in future facility-scoped reports.
- The facility directory is management metadata, not a second tenant-isolated clinical database; no new SQL table, remote database, aggregate analytics or cross-site clinical reporting engine is created by this change.
- The first facility is the only local clinical data store; it retains signed-licence and module gates.
- No on-premise LAN server, router/hotspot pairing, offline cross-device sync, multi-site record replication, or Cloudflare upload is created by administration.
- The older preview code still requires clinical-grade storage, durable authentication throttling, encrypted backups, and independent security testing before production use.
- The web browser adapter now uses `package:web` rather than deprecated `dart:html`.

For the multi-site/node security plan, see [Issue #47](https://github.com/godsway-sackey/godsway-sackey/issues/47).

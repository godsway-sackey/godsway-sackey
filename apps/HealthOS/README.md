# HealthOS — offline-first facility workstation (controlled preview)

HealthOS is the Flutter clinical workstation for CHPS compounds, clinics and health centres. **Use synthetic/demo records only** until the full clinical data, security, backup, licensing, multi-device and independent release gates are cleared.

## First launch

On a device without a registered facility and worker:
1. **Set Up a Facility** — enter facility name/type, then the local administrator's name, username and PIN. Internet or an email account is not required.
2. **Join Existing Facility** — opens the existing verified-account/invitation path. This does not claim that a local LAN node is already paired or available.
3. **Online account or recovery** — an optional secondary route.

New local worker PIN hashes use **random-salt PBKDF2-HMAC-SHA256** via the shared `gs_storage` utility. The initial admin is not automatically signed in: after setup, enter the chosen **Username + PIN** to unlock. Returning enrolled devices also start with this simple PIN form, not the old email-first portal. Only the persistently enrolled worker is trusted, and any remembered session is cleared at app start.

The old fallback that fabricated an administrator and/or supplied a `000000` PIN from unverified portal metadata has been removed from clinical entry and profile loading.

## Try locally (synthetic environment)

From `apps/HealthOS/`:

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test test/first_launch_screen_test.dart
flutter test test/navigation_simplification_test.dart
flutter run -d chrome
```

Test in a new, **isolated browser profile** to avoid an existing facility/worker record making the device appear already enrolled. **Do not clear an existing browser profile or local clinical data to force first launch.**

The first-run setup uses the existing local facility/worker store, not a new backend account. Facility enrolment is guarded against overwriting any old stored facility or worker. The signed licence and clinical write gates are not bypassed by setup.

## Deliberate limitations

- No verified on-premise desktop/laptop LAN node is automatically created. Router/hotspot, node identity, encrypted multi-device exchange, pairing, single-/multi-site identities and conflict reconciliation are tracked in [Issue #47](https://github.com/godsway-sackey/godsway-sackey/issues/47).
- No automatic Cloudflare sync or remote backup; paid modules continue behind their licence checks.
- Full per-device brute-force protections, recovery and health-record-grade persistence still need separate security review before any live clinical use.

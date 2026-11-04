# HealthOS offline entry — approved two-state UI

## Visual baseline

Keep the existing HealthOS logo, **CHPS green/teal (#0D9488)**, light
background, outlined input fields, rounded cards and green primary buttons.
Use the active Material theme and respect the user's saved palette selection.
Do not add online/email/password fields to either offline entry page.

## Only two entry states

**1. Device has no locally enrolled worker:** show **Set up this device**.

- **Set up a facility** → local administrator registration (name, username,
  salted-PBKDF2 PIN), then HealthOS Admin → grouped Overview → register
  facility → manage staff and their entitlements.
- **Import staff access file** → dedicated import screen, not a login form.

**2. Device has at least one locally enrolled worker:** show **Welcome back
· Offline login** with username + PIN. Signing out returns here; no setup
wizard, email fields, browser token or online account needed.
- A secondary **Import access file on this device** action can be used when
  switching to a new administrator-issued account; it must not bypass the
  current PIN and facility isolation rules.

## Security/feature gate

Offline enrolment by .healthos file remains **disabled** in this UI change.
Existing v1 self-contained transfer tokens authenticate their HMAC using the
facility key that the token itself contains, meaning a recipient could alter
claims and recompute the HMAC. Encrypted-file integrity alone does not prove
which administrator issued a staff role. A real import needs independent
administrator signature verification, facility binding, device authorization,
role scope, expiry/reissue and conflict handling. Never enable import by
removing the existing fail-closed gate or by accepting hard-coded PINs or
fabricated facility metadata.

No LAN sync, patient transfer, cloud registration or token activation is
claimed by this branch. Test flows entirely offline using synthetic records.

## Local QA (do not rely on GitHub Actions)

```bash
cd apps/HealthOS
flutter pub get
flutter analyze
flutter test test/first_launch_screen_test.dart
flutter test test/fast_first_screen_startup_test.dart
flutter test
flutter build web --release --base-href /healthos/
```

When testing UI, verify mobile 320/390px, desktop, 2× text scaling, new device,
returning device, wrong PIN, logout, unsupported import and unchanged local
records. Deploy to Cloudflare preview only after manual local QA.

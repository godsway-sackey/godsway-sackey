# 09. Android/iOS native features, biometric vault and release security

## 9.1 Release model
One Flutter app capable of Android and iOS store distribution with offline mode and platform integration. Native functionality must be capability-detected and user-permissioned; "use all device features" does **not** mean request all device permissions. Ask only when a relevant feature is enabled. Web/PWA has a separate security capability matrix and cannot be represented as equivalent to native device key protection.

## 9.2 Biometrics and local unlock
- For native iOS use **LocalAuthentication** (Face ID/Touch ID) and **Keychain** access controls; appropriate Secure Enclave support where available; include `NSFaceIDUsageDescription` and user-facing rationale. The application receives success/failure, not raw biometric templates.
- On Android use **BiometricPrompt** with the appropriate `CryptoObject` and **Android Keystore**, using strong biometrics or device credential fallback according to risk; verify key authentication policies and enrolment changes. Do not store fingerprints, face maps or voiceprints in app databases.
- Flutter integration may use maintained `local_auth` for OS prompts and platform-native secure key-gating as needed; a Boolean "authenticated" returned by a UI prompt is insufficient by itself to claim a medical data-encryption key is protected.
- Account authentication (passkey/OIDC or appropriately secure authentication) is separate from local unlock and cross-device recovery. Biometrics are optional for device capability; secure alternative required. Six-digit PIN may unlock under a protected key gate with abuse controls; it is never sole entropy protecting a copyable encrypted backup or sole remote login.
- Reauthenticate on external share, export, change backup destination, changing caregiver rights, sensitive family record access and new device recovery. Device enrollment/revocation and lost-device playbook are mandatory.

Sources: https://developer.apple.com/documentation/localauthentication/accessing-keychain-items-with-face-id-or-touch-id and https://developer.android.com/identity/sign-in/biometric-auth .

## 9.3 Encryption and key lifecycle
Use a cryptographically random high-entropy data encryption key and audited AEAD (e.g. AES-256-GCM) with unique nonces and key version metadata; protect/wrap keys through platform Keystore/Keychain when possible. Rotate credentials/key-encryption wrappers with migration. Never use a raw or simply hashed short PIN as the sole vault key. App backups are encrypted **before** leaving trusted device storage and authenticated with tamper detection, using a separate recovery mechanism not brute-forceable through six-digit PIN attempts. Define threat limits against rooted/jailbroken/compromised devices and stolen unlocked devices; show limitations accurately. No sensitive data in app logs, crash reports, clipboard by default, deep links, notifications or screenshots where avoidable. Follow OWASP MASVS storage, crypto, auth, network, platform and privacy controls (https://mas.owasp.org/MASVS/).

## 9.4 Cross-device backup/recovery and sharing
Encrypt exported archive with a high-entropy user recovery key or other approved independent cryptographic recovery system; document custody (self, trusted recovery provider, escrow only if chosen). The server's ability to decrypt must be explained; never claim E2EE without a verified E2EE architecture. Restore must verify account identity, package version, archive MAC/signature, profile/consent scope, import duplicates, key rotation and post-restore encryption. Remote backups to an approved cloud object store need short-lived access tokens, strict retention, regional location disclosure, tested restore and revocation; device-local archive needs explicit user-chosen save location and warning about external copies. Research data export is not a backup.

## 9.5 Supported device features and permission matrix
| Capability | User-facing feature | Safeguard/test |
|---|---|---|
| OS biometrics/passkeys | Local vault unlock, step-up consent, account sign-in | Key gating, alternate auth, lockout and cancellation tests |
| Notification scheduler | Check-in, intervention and outcome reminders | Consent/settings, time-zone/quiet-hours, lock-screen redaction |
| Calendar | Optional personal schedule integration | Permission only on user action; non-essential |
| Health Connect (Android)/HealthKit (iOS) | Opt-in import of relevant steps/sleep/vitals | Separate read/write permissions per data type; source provenance and availability |
| Bluetooth Low Energy | Supported certified measurement devices | Pairing trust, device identity, unit validation, no generic scanning by default |
| Camera/photo | QR facility pairing and intentional wound/receipt capture | Permission just-in-time; photo redaction/EXIF management |
| Files/share sheet | CSV/JSON export and encrypted backup archive | Explicit content preview, destination confirmation; prevent unprotected automatic share |
| Local secure storage | Encrypted observation vault | Keystore/Keychain and device-lifecycle tests |
| Background tasks | Sync and scheduled local reminders | OS scheduling is best-effort; never promise precise execution while phone off |
| NFC / additional sensors | Only if a verified future workflow requires them | Not an automatic entitlement; feature flag and permissions review |
| Localisation/accessibility | Large text, TalkBack/VoiceOver, screen reader read-aloud | Platform semantic labels; no inaccessible audio-only content |

Never silently import HealthKit/Health Connect data or promote consumer wearable estimates to clinically verified values. Device permission rejection must leave manual tracking usable. Validate store health-data policies and OS version constraints at release time.

## 9.6 Mobile hardening and app-store launch gates
Release builds must have pinned dependencies, reproducible signed artifacts, SBOM, SAST/secrets/dependency audits, Android App Bundle and Apple archive validation, full privacy declarations/labels, clear medical app positioning and appropriate disclaimers, data deletion/account deletion path, privacy contact, data safety disclosures and minimal permissions. Use privacy and security penetration testing and real-device recovery/lock/unlock tests. Runtime safeguards: TLS, optional certificate pinning with rotation strategy where justified, authentication expiry, least privilege, rooted/jailbroken risk assessment, backups excluded from unencrypted automatic cloud backup, no hardcoded production secrets, integrity and telemetry controls. App-store acceptance does not equal clinical approval or medical device certification. Clinical device/software classification and local regulatory approvals require professional review when app functions move from tracking to diagnosis/treatment recommendations.

## 9.7 Tests and unsupported states
iOS: Face ID supported/not supported, biometric enrollment changes, device passcode fallback, app background lock, keychain after reinstall, backup restore, lost device and restored account. Android: hardware-backed vs software-backed Keystore, authenticator classes, enrollment changes, reboot, biometric lockout, passkey flow, background notifications, Android version compatibility and permission denial. Both: offline airplane mode, cache eviction, low storage, simultaneous subject switching, invalid share token and deidentification leak tests. Mark web only as lower-assurance where applicable, rather than silently falling back to unencrypted local storage.

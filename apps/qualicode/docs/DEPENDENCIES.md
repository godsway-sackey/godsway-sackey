# OpenQual dependency review

This application stays low-dependency. The packages below are the minimum
required for the encrypted-vault phase; they are not used for telemetry,
networking, AI, recording, or analytics.

| Package | Version constraint | Purpose | License / maintenance | Portability and security notes |
| --- | --- | --- | --- | --- |
| `cryptography` | `^2.9.0` | AES-256-GCM authenticated encryption and key handling for vault payloads. | Apache-2.0; maintained by dint.dev. | The vault format stores a fresh nonce and authentication tag with each ciphertext. Authentication failure must stop reads; it must never be treated as an empty vault. |
| `cryptography_flutter` | `^2.3.4` | Uses Android/iOS native cryptography for supported operations. | Apache-2.0; companion to `cryptography`. | Mobile-only performance implementation; application logic remains testable against the base library. |
| `flutter_secure_storage` | `^11.2.0` | Stores the randomly generated vault key in Android Keystore-backed storage and iOS Keychain. | BSD-3-Clause; maintained by steenbakker.dev. | Android backup is disabled because restored encrypted preferences may not be decryptable on another device. It is not a project backup mechanism. |
| `path_provider` | `^2.1.6` | Finds the app-private application-support directory for encrypted vault ciphertext. | BSD-3-Clause; published by flutter.dev. | The vault never uses external storage, the media gallery, downloads, or a plaintext temporary file. |

Sources reviewed 2026-10-15: [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage), [cryptography](https://pub.dev/packages/cryptography), and [path_provider](https://pub.dev/packages/path_provider).

Before release, dependency versions, native implementation behaviour, CVEs,
Android/iOS backup behaviour, and the encrypted-vault migration path require a
separate security review.

# SoOS app contracts

Versioned Dart models and validation for the public SoOS app-manifest proposal.
The implementation follows
[`docs/ecosystem-v2.1/contracts/app_manifest.schema.json`](../../../docs/ecosystem-v2.1/contracts/app_manifest.schema.json).

This package validates directory metadata only. It does not verify a publisher,
grant scopes, connect to another app, authenticate an account, or create wallet
capabilities. Unknown fields are rejected and private-data sharing by default is
always rejected.

Wallet permissions are disabled by default. A caller must deliberately enable
their validation only for a `regulated_sandbox` or `production` manifest; that
does not itself satisfy any legal, security, or operational release gate.

Run from this directory:

```bash
flutter analyze
flutter test
```

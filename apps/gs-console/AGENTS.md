# GS Console agent rules — commercial control plane

This is an **owner-only** application; never disable owner authorization to make activation easier. Follow `docs/GS_UNIVERSAL_OFFLINE_LICENSING_NODE_SPEC.md`.

- Owner registers minimal, consented client facility/organisation metadata, app ID, module catalog, payment status and licence conditions. Never request clinical records or staff rosters to generate a code.
- A manually confirmed offline payment may be recorded in the console; that transaction alone does not enable the app. GS signing backend must issue single-use facility/app/feature-bound codes and signed entitlement envelopes. Redeem server-side with atomic consumption, timestamp and audit.
- No entitlement may be granted solely from a code's formatting, a sample fixture, locally writable flag or an unverified D1/client response. New modules default locked in every app until a valid server-issued, signed grant matches their canonical ID.
- Keep licensing actions simple: Clients → Facility → Modules → Verify payment → Issue code → Copy/share → Signed certificate status. Include expiry, seats, renewal and revocation events.
- Never put a private signing key in Flutter, JavaScript, app assets, D1-readable client metadata, test fixtures used in released builds or distributed files. Release/public key verification can be embedded and pinned.
- Owner console Settings must retain its own primary bottom navigation, provided the account remains authenticated. Cloudflare backup remains optional and separate from the licence control plane.
- Treat any feature labelled “universal licensing” as prototype until cross-app entitlement tests and deployed backend issuance are verified.

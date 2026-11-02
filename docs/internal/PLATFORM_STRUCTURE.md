# SoOS — Internal platform boundaries (phase 1)

## Canonical source locations
- `apps/`: independent Flutter applications, unchanged in phase 1.
- `packages/`: shared Dart packages moved from `apps/packages/`.
- `apps/packages -> ../packages`: compatibility symlink for old relative
  Flutter package and script paths. Rework references and remove only after tests.
- `site/`: existing deployed public website and Flutter web artifacts, unchanged.
- `website/`: future authored public website work; no duplicate deployed site.
- `docs/public/`: reviewed public communications (not auto-published).
- `docs/developers/`: public-facing integration documentation, reviewed before release.
- `docs/internal/`: internal engineering and governance notes.
- `docs/ecosystem-v2.1/`: existing source specifications preserved as-is.
- `services/`: planned backend ownership boundaries; no live implementation yet.
- `consoles/`: planned restricted operations/developer portals.
- `cloudflare/` and `scripts/`: existing deployment configuration/scripts unchanged.
- `build/`, `site/apps/`: existing generated artifacts; not original source.
- `archived/`: preserved historical reference.

## Platform rules
1. SoOSID is identity and consent, not a wallet or cross-app data lake.
2. Arena is optional. Independent apps continue their supported offline work.
3. No private app data moves into Arena merely because users share a SoOSID.
4. Barter, community credits/recognition, game XP, and openCoins remain distinct.
5. No production OC transactions, minting or merchant settlement until gated
   regulatory, security and operational release requirements are met.
6. Internal server-authoritative wallet ledger must have atomic balanced postings,
   idempotency and separate financial authorisation before any later live release.

## Deferred work
Do not rename app directories, alter pubspec paths, replace authentication,
move site/ routes, or change Cloudflare deployments as part of phase 1.
Each of those requires source inspection, explicit tests and a separate gate.

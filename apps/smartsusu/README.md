# SmartSusu — separate savings PWA

SmartSusu lives at `apps/smartsusu`, builds independently, and is expected
under `/smartsusu/` in the consolidated GS app hub. It uses the emerald theme
and the **Susu** mode of the shared `soos_wealth` calculator and screens,
without any mode-switching control. Wealth at `apps/wealth` is the **blue**
pension/tax app. Neither app is a real savings provider or financial custodian.

To preserve already-used local SmartSusu settings on the same browser origin,
SmartSusu keeps the original `gs_wealth` storage namespace. Wealth uses
`gs_wealth_pension`. They have separate PWA identities and PIN/profile
settings; there is no implicit cross-app financial data syncing. Saved
goals remain prototype in-memory records and may disappear on reload.

From this folder run `flutter pub get && flutter test && flutter run -d chrome`.
For the entire portfolio hub, run `bash scripts/build_gs_app_hub.sh` and
`python3 scripts/deploy_gs_app_hub.py verify` from repository root.
Do not deploy to production without testing all 9 hub applications and
confirming the existing Cloudflare preview access policy.

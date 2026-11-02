# openchurch agent addendum

Root `/AGENTS.md` is mandatory and takes precedence over this addendum. App name: **`openchurch`** (location: `apps/1_openchurch/`). Initial setup requires an admin account with a 6-digit PIN (guided by reference in `apps/sample_ui/soos_church.html`). This app is an **interactive in-memory prototype, not a production church EMR or church data management system**.

- Main bottom tabs exactly `Home`, `Attendance`, `People`, `Finance` in this prototype. `Settings` in app header only.
- Visitors AND members inside People, with same large controls and text scaling.
- No real church/member data until authorization, secure storage, audits, backup, and data-handling rules are implemented in a subsequent reviewed iteration.
- Do not persist demo data into local files, preferences, sqlite, logs, analytics, or a remote service.
- Keep finance out of donation payments, wallet, cryptocurrency and SoOS openCoins.
- Add tests for any new behavior, especially duplicate attendance and integer pesewas calculations.

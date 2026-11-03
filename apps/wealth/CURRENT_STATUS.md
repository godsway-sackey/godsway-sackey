# Wealth — current status (2026-11-03)

**App:** Wealth — pension and tax planning (blue)  
**Source:** `apps/wealth`  
**PWA route:** `/wealth/` on the consolidated GS app hub  
**State:** Financial simulation preview, not a financial adviser, pension provider or custody platform

Wealth is now a **separate pension/tax planning app**. Its production
entrypoint uses `WealthStore(fixedMode: WealthMode.pension)`. Users cannot
switch to SmartSusu from Wealth. The same tested calculator service is used
by standalone SmartSusu via a Flutter path dependency; this avoids diverging
pension and savings formulas while giving each application a distinct PWA
identity and storage namespace.

## Design and navigation

- Preserve Wealth's blue `GsColors.blue` primary accent.
- Use the EMR-derived calm grouped overview, four labelled circular actions,
  constrained planning content and rounded mobile navigation. Sections:
  Planner, Growth, Goals, Support, plus top-bar Settings.
- The original pension inputs, contributions, tax computations, growth
  forecast and explanatory content remain available on their existing pages.
- The planner prominently describes figures as **illustrative estimates**.

## Storage and safety

- Wealth uses namespace `gs_wealth_pension` and key prefix `wealth_pension`;
  its PIN/profile and rate assumptions must not reuse SmartSusu's data.
- Goal lists still live in memory and may disappear on reload. Do not imply
  that saved planning goals are held durably or constitute investment assets.
- All calculations and regulatory assumptions require independent financial
  review before use as personalised advice. No guaranteed return claims.
- No live banking, transfers or pension custody features have been added.

## Testing

Run `flutter pub get`, `flutter analyze`, `flutter test` and
`flutter run -d chrome` in `apps/wealth`. Split regression tests also
cover a locked pension mode and app-colour/navigation contract. Do not
confuse passing UI tests with regulatory or financial verification.

For SmartSusu, see `apps/smartsusu/README.md`.

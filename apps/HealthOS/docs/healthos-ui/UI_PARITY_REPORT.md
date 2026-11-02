# Maternal workflow consolidation parity report — 2026-10-26

## Result

The maternal dossier now has one route per clinical service:

- ANC booking or next ANC contact
- Labor and delivery
- Mother PNC
- Newborn PNC

The competing `8-Stage ANC Record Book` and `Open complete MCH record book` actions are absent.

## Field transfer in this slice

The existing delivery form now captures and persists discharge pulse, fundal height, lochia colour and odour, incision/perineum condition, and next-visit date. Newborn PNC now persists cord care and birth-immunisation status.

## Verification

- `flutter analyze`: passed.
- `flutter test`: 218 tests passed.
- Automated coverage includes the consolidated dossier route and maternal domain persistence. Manual phone/tablet visual verification remains required before release.

## Rollback

Revert the maternal-workflow consolidation commit to restore the previous record-book launch routes. No storage migration was performed.

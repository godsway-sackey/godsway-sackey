# Maternal workflow consolidation audit — 2026-10-26

## Evidence

- User-supplied maternal dossier screenshot: the same pregnancy exposed `Offer ANC Contact`, `8-Stage ANC Record Book`, and `Open complete MCH record book` as competing entry routes.
- Source inspection: `maternal_workspace_screen.dart` had two record-book actions on the dossier, a booking-form launcher, a consultation launcher, and an automatic post-booking record-book route.

## Finding

The duplicate record-book routes created uncertainty about which form was authoritative. The operational ANC, delivery, mother PNC, and newborn PNC forms already own the saved `PregnancyRecord`, `AncVisit`, `DeliveryRecord`, and `PncVisit` events that feed registers and reports.

## Clinical invariants retained

- Patient, pregnancy, worker, facility, offline persistence, and report-linked event models remain unchanged.
- No clinical default values or requiredness were added.
- The source record-book assets remain in the repository as a migration/reference source; they are no longer a reachable clinical-entry route.

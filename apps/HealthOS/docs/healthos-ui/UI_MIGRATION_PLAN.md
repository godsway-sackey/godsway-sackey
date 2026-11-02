# Maternal workflow consolidation plan — completed slice

## Implemented

1. Keep only the main ANC booking/contact, delivery, mother PNC, and newborn PNC actions in the maternal dossier.
2. Remove record-book launchers from the dossier, ANC booking, ANC consultation, and the automatic post-booking hand-off.
3. Surface the previously unexposed delivery-discharge fields in the existing delivery form, in the delivery-book discharge section.
4. Persist newborn PNC cord-care and birth-immunisation answers through the existing `PncVisit` event.
5. Give newborn PNC its own required ICD-10 field and validate it separately from mother PNC.

## Deliberately untouched

- Existing ANC, delivery, PNC data contracts and DHIMS/register calculations.
- The record-book source files and mapper, retained for controlled data-reference and existing-record compatibility.

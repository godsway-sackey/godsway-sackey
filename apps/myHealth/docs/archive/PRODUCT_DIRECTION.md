# myHealth — Product Direction

## Status
Active public/native-first Flutter application.

## Purpose
Patient-facing health application for authorized personal health access, exchange, longitudinal personal context and patient-generated data as implemented.

## Technology
Flutter retained because native/mobile capabilities remain important.

## Boundaries
- not the operational source database for ClinicOS/DiagnosticsOS/PharmacyOS;
- preserve provenance for received records;
- patient-entered data remains distinguishable from facility-originated records;
- sharing/consent is separate from identity.

## Integration
Exchange with enterprise products through versioned contracts/APIs, never direct database access.

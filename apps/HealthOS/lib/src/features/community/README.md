# Community & Outreach module

**Status:** Not yet ported from ClinicOS / CHPS. This folder is an isolated feature boundary, not clinical-functionality evidence.

Start with `module.dart`, then add `models/`, `data/` (repository adapters), `logic/` (validated domain rules), `presentation/` (screens/widgets), and `test/` as the module becomes functional.

- Reuse `healthos_core` for identity, encounter, referral and event contracts.
- Source clinical forms from the ClinicOS codebase and GHS source package. Do not recreate code lists from UI labels.
- Facility capability `communityOutreach` is not the same thing as professional permission or NHIA accreditation.
- Do not turn on this feature for patient care until rules, persistence, screen, and tests are verified.

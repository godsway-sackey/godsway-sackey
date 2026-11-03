# EMR development roadmap — platform-neutral

**Updated:** 2026-11-03

## Product direction

Build a simple configurable clinical register app that can support different organisational workflows without claiming affiliation, approval or compliance with any national health authority. Any standards mapping must be separately verified, explicitly optional, and tied to an identified published specification.

## Phase 1 — Separate workspaces and generic reporting

- Keep the existing grouped EMR home and four-destination mobile shell.
- Route **Available Registers**, **Register Studio**, and **Summary Reports** to independent full pages.
- Generate simple period-filtered record counts, program/register aggregates and CSV previews without patient-level identifiers.
- Use neutral demo data and clear prototype warnings; remove country-branded text, old statutory-form labels and unsupported compliance/accuracy claims.
- Protect Studio edits and record entry with the current prototype role checks. Validate with tests and manual visual review.

## Phase 2 — Secure local records and identity (required before clinical release)

- Replace transient clinical arrays with encrypted, versioned transactional local storage.
- Implement hashed/strengthened PIN or stronger sign-in, authenticated role assignment and tenant/facility boundaries; remove unverified role switching.
- Ensure reliable offline drafts, backup/restore, import validation, irreversible-action protection, audit integrity and recovery after browser/cache eviction.
- Prove data preservation across restarts and migrations using synthetic records.

## Phase 3 — Clinical and reporting verification

- Review every starter register and required field with appropriate clinical/domain experts.
- Define transparent analytic measures and appropriate denominators; prevent duplicate counting or false clinical interpretation.
- Support configurable report definitions and optional external specification mappings only after provenance and validation.
- Never claim a jurisdictional certification or official reporting compatibility without independent evidence.

## Phase 4 — Privacy-preserving sync and integrations

- Develop authenticated, encrypted, conflict-aware synchronization with clear logs and user consent.
- Test duplicate resolution, offline recovery and deletion semantics.
- Make optional exports versioned and schema-validated. Limit disclosure of identifying data.

## Phase 5 — Deployment and expansion

- Run complete Flutter CI, responsive/browser checks, privacy/security and clinical reviews.
- Use isolated synthetic-data previews for iterative design; preserve existing Cloudflare rollback.
- Deploy production only after all blockers are explicitly cleared and approved.
- Extend the portfolio UI pattern to remaining apps in separate reviewable slices. HealthOS remains unchanged unless independently requested.

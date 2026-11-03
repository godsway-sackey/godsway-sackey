# EMR — current implementation status

**Date:** 2026-11-03  
**Repository:** `apps/emr`  
**Release:** Prototype / demonstration preview — **not approved for real patient data**

## Overview

EMR is a configurable health-record and register workspace. It is not supplied by Ghana Health Service or any other health authority. No official certification, compliance or interoperability claim is made. Preconfigured templates are examples that require local clinical and data-definition review.

## Workspaces

- **Home:** Compact grouped overview with labelled circular shortcuts.
- **Patients:** Patient registration/dossier workflow; prototype in-memory records.
- **Registers:** Hub with independent **Available Registers**, **Register Studio**, **Summary Reports** pages.
- **Available Registers:** Filter and browse starter register templates; enter and review records via dedicated pages.
- **Register Studio:** Admin-role-gated create and edit workflow for schema definitions.
- **Summary Reports:** Pure time-filtered record counts by program/register and nine optional descriptive template summaries; aggregate CSV preview/copy.
- **Sync:** Prototype JSON bundle exchange, not a production secure synchronization service.

## Critical unresolved production blockers

1. **Persistence:** New patient records, entries and schema changes are primarily in memory, and may disappear on reload.
2. **Authentication:** Administrator PIN is stored in plaintext web local storage; role switching is not backed by a verified identity/authorization service.
3. **Clinical validity:** Preconfigured forms and indicators have not undergone a jurisdiction-independent clinical verification process.
4. **Security/privacy:** No independently verified patient-record encryption, secure tenant isolation, robust sync trust/consent model, backup and recovery contract or audit integrity.
5. **Demonstration data:** Sample patient records are seeded on startup and must never be mistaken for real encounters.
6. **Production QA:** Automated tests are limited; full responsive, accessibility, data persistence and secure deployment review remain to be completed.

These items cannot be cured by visual refactoring or passing a widget test. **Do not use real patient records or deploy as an operational clinical system.**

## Release workflow

Use a separate branch and pull request for each change. Run Flutter analysis, unit/widget tests, release build and manual phone/tablet/desktop review. Preserve the existing Cloudflare deployment and rollback information before any replacement. Preview deployment must be access-controlled and synthetic-data-only.

See `TECHNICAL_SPEC.md` and `AGENTS.md` for implementation and release gates.

## Register Studio field editor refinement (2026-11-03)

- Internal keys are generated automatically and not shown during field creation.
- New choice labels are entered using commas; legacy pipe options remain readable.
- XLSForm question/metadata/group types are enumerated and preserved; only a subset can be entered natively in the current EMR preview.
- Survey and choices CSV previews are separate. This is **not** full XLSForm XLSX generation and does not establish Kobo/ODK interoperability.
- Advanced types may be defined/imported for reference, but the form prevents saving entries containing types without a safe renderer. Production security and data persistence blockers remain unchanged.

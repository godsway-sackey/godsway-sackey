# Clinical safety, privacy and accessibility gates

**This file is a migration guardrail, not a substitute for local clinical/regulatory review.**

## Hard-stop regressions

1. Clinical calculations, code systems, form field semantics, clinical ranges or indications change without separately approved specifications.
2. A DHIMS2 or Ghana Health Service register/report is approximated, reformatted incompatibly for printing, or loses field/indicator metadata.
3. A different patient or facility context is used for saving or submitting the displayed form.
4. Existing roles, consent, authorised facility capabilities or record-access restrictions are weakened.
5. New dependencies, cloud calls or real-time external AI are added to an offline-first clinical screen without approval.
6. Records, drafts or identifiers disappear after restart, app upgrade, migration or sync conflict.
7. UI falsely indicates a laboratory/pharmacy/ClinicOS connection, a completed submission, or a verified QR exchange.
8. New patient data defaults to a normal clinical measurement merely to fill a screenshot.

## Accessibility requirements

- Clear heading structure; labels programmatically tied to controls; requiredness conveyed in text and semantics.
- Keyboard, screen reader and switch navigation; visible focus/error states.
- Contrast checks for accent text, helper text, selected controls and disabled actions; white on orange needs measurement at implemented size/weight.
- 44x44 minimum interactive area with 48 preferred. Avoid reliance on hover.
- Dynamic text size (at least 1.3x; inspect at 2.0x). Content may scroll but must not be clipped.
- Short, clear validation messages with recovery action; no jargon-filled developer placeholders in production UI.

## Research/advanced settings

myHealth screenshot settings mentioning decentralized trials, anonymized data leasing, outbreak heatmaps and AI conflicts are **not** shared design components. Any corresponding functionality in a target app would require independent implementation, governance, privacy, consent and security review. Do not introduce or turn these features on as a side effect of redesign.

## Offline data integrity test

In a test environment with synthetic entries: create record offline → save draft → close app → relaunch → verify contents → edit → queue sync (if supported) → reconnect → verify outcome and audit/provenance. Document differences between saved locally, sync queued, and server confirmed.

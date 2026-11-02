# SoOS openQual — Qualitative Research and Analysis

**Current deliverable:** Flutter foundation build plus implementation specification. This is **not production-ready** and must not be used for real participant or research data.

## What runs now

- First-run administrator setup with a 6-digit PIN validation flow.
- Exactly four accessible, permanently labelled bottom destinations: Projects, Data, Coding, Analysis. Settings is a labelled header action.
- In-memory, non-sensitive project setup for IDI, FGD, mixed sources and methodology selection.
- Explicitly disabled protected-data, recording, transcript, coding, AI, reporting, export, backup and sync controls.

The session is deliberately memory-only. It clears when the app closes or the user ends the session; it is not encrypted storage, durable identity management, or offline persistence.

## Run locally

```sh
cd apps/2_openqual
flutter pub get
flutter run
```

## Deployment gate

Do not deploy this build to researchers or an app store as a data-collection product. Before a production release, complete and independently test the release blockers in `APP_SPEC.md`, `AGENTS.md`, and `ACCEPTANCE_TESTS.md`: authenticated encrypted vault and secure key management, durable account/role enforcement at repository boundaries, recording interruption recovery, consent-gated processing, immutable audit and source provenance, human review gates, secure backup/restore, accessibility checks, and truthful report/AI disclosure.

## Purpose
Build an offline-first, accessible, ethically rigorous qualitative research workspace for IDIs, FGDs, interviews, field notes and document-based analysis. Researchers create projects, capture/import transcripts, verify speakers, code together, propose/refine themes, and prepare evidence-linked reports. AI remains advisory. Final approval is human-only.

## SoOS inheritance
This specification fits `soos/apps/open_qual/` in the established monorepo. Inherit `soos/AGENTS.md` and `packages/soos_brand`, `packages/soos_ui`; NEVER fork the shared branding/navigation package. SoOS Open Canvas background `#F4F7F5`, teal `#14B8A6`, ink `#24332F`, selected bottom nav red `#B42318`. FOUR bottom destinations: **Projects · Data · Coding · Analysis** (reports under Analysis). Settings via header.

## Contents
- `APP_SPEC.md` — full flows, product/technical rules and release scope.
- `AGENTS.md` — strict, app-specific implementation gates.
- `SPEAKER_AND_RECORDING_PROTOCOL.md` — IDI/FGD enrollment, time-aligned segments, pause/resume, diarization, verification.
- `COLLABORATION_AND_DATA.md` — permissions, offline collaboration, audit, exports, data protection.
- `AI_GOVERNANCE.md` — optional AI configuration, consent, constraints, provenance.
- `REPORTING_AND_AI_DISCLOSURE.md` — publication-minded drafts, disclosure policy, citations and report gates.
- `REPORT_TEMPLATE.md` — editable manuscript/report draft with AI declaration and traceable findings.
- `AGENT_HANDOFF.md` — task milestones for coding agents.
- `ACCEPTANCE_TESTS.md` — blocking end-to-end scenarios.
- `schemas/` — project, segment, event, and AI job JSON Schemas; concrete sample transcript.
- `templates/` — CSV import example, sample codebook and project setup.
- `docs/REFERENCES.md` — methodological/publishing source references.

## Scope and compatibility
Import/export `.json`, `.csv`, `.txt`, `.md` with explicit mapping. Audio source can be captured as local files and linked to a transcript. Exports also include codebook, quotation ledger, review decisions, AI-use log, and Markdown report. `.pdf` and `.docx` can be added after working report templating and validation. Do not promise platform-independent automatic offline transcription or reliable AI diarization without verifying the installed model and language.

## Critical product rules
1. **Speaker identity is required for verified IDI/FGD transcripts:** resolve or document unknown turns; automatic speaker labels are only suggestions.
2. **No AI auto-accept:** AI cannot independently approve codes, themes, findings, quotations, or reports.
3. **Every quotation links to immutable source + offsets/time + transcript revision.**
4. **Every AI-assisted report includes a factual disclosure generated from actual AI event metadata, not invented metadata.**
5. **No silent upload of audio/text. Sensitive source content remains encrypted and local by default.**
6. Independent coder workspaces and reviewer adjudication must preserve distinct authorship and never silently overwrite divergent opinions.

## Release status

Foundation implementation only. No production authentication, audio engine, transcription engine, encrypted vault, P2P transport, report renderer, export pipeline, or durable data repository has been implemented.

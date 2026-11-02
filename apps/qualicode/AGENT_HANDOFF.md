# Agent Handoff — Build `apps/open_qual/`

## Mission
Implement SoOS openQual inside the existing monorepo as a real **offline-first** Flutter product, preserving shared SoOS brand/nav and building release-gated secure research workflows. Do not build a fake demonstrator that claims secure storage, transcription, sync or AI work where implementations are placeholders.

## Read first
`soos/AGENTS.md`; `soos/packages/soos_brand`; `soos/packages/soos_ui`; then local `AGENTS.md`, `APP_SPEC.md`, `SPEAKER_AND_RECORDING_PROTOCOL.md`, `COLLABORATION_AND_DATA.md`, `REPORTING_AND_AI_DISCLOSURE.md`, `AI_GOVERNANCE.md`, schemas and acceptance tests. Verify folder location and existing API before editing anything.

## Iterative work units (stop for tests at each checkpoint)
1. **Foundation**: Flutter app shell with four tabs, Settings header, local domain/repository abstractions, project form, study method, stable IDs and secured vault. Add strict RBAC tests. Never store real data without encryption.
2. **Transcript pipeline**: TXT/MD/CSV/JSON import preview and canonical mapping; human editable turn list, speaker roster IDI/FGD, unknown/crosstalk review, per-turn provenance, secure export and auditable revisions. Test all four formats and duplicate imports.
3. **Recording**: real on-device audio capture, IDI/FGD roster before start, Start/Pause/Resume/Finish and persistence checkpoints, crash recovery, timebase across gaps, playback and linked transcript editor. Only activate auto-STT for truly validated model/languages.
4. **Human coding**: codebook, highlights with reliable spans, separate coders, reviewers, conflict handling, memos, accepted themes, contradictory evidence and no AI auto acceptance.
5. **AI optional**: BYO config, secure credentials, per-job consent and scoped input, provider adapters with error handling and schema validation, candidate code/theme suggestions and signed human decisions; immutable processing events.
6. **Publication drafts**: accepted evidence only, Markdown + structured JSON with Methods and Acknowledgment AI declarations from event logs, review flags, true citations/ref metadata, SRQR/COREQ guided completeness, report revision and final human signoff.
7. **P2P and hardening**: ONLY when authenticated/encrypted, collision-safe and independently tested. Explicit role and project scopes; never assume same device = same researcher.

## Output each coding iteration
- Files modified, functionality now real, limitations, schema migrations, privacy/consent impact, unit/integration/a11y test names and their actual run outcome, next blockers. Mark unsupported functionality disabled with explanatory UI.
- Run `dart format .`, `flutter analyze`, `flutter test`, and app-specific integration/instrumented tests where SDK available. Don't invent results.
- Deliver complete code, not just a prompt, when asked to implement a milestone.

## Final quality gates
The release has to pass speaker verification on IDI/FGD, pause/resume interruptions, independent coder disagreement, citation traceability, AI consent failures, automatic **truthful** AI usage declarations, human final approvals, encryption/export checks and 200% font scaling. Consult `ACCEPTANCE_TESTS.md`.

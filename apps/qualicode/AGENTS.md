# AGENTS.md — SoOS openQual (strict local rules)

## Repository & precedence
Read parent `soos/AGENTS.md` FIRST; this file only tightens it. App name: **`openqual`** (location: `apps/2_openqual/`). Every app must start with initial setup: an admin account with a 6-digit PIN (guided by reference in `apps/sample_ui/soos_openqual.html`). Load `APP_SPEC.md`, `SPEAKER_AND_RECORDING_PROTOCOL.md`, `REPORTING_AND_AI_DISCLOSURE.md` before making code or architecture changes. Reuse local `packages/soos_brand` and `packages/soos_ui`. Do not alter other apps or brand tokens without a project-wide reason and approval.

## UI HARD GATES
- Exactly FOUR bottom items `Projects`, `Data`, `Coding`, `Analysis` when relevant; never a fifth. Reports live under Analysis; Settings is clearly labeled in the header.
- 34dp minimum icons, 15sp always-visible semibold nav labels, >=92dp bar plus safe area, red #B42318 active indicator with underline, >=56dp targets, text >=17sp, teal #14B8A6 normal actions, Open Canvas #F4F7F5, accessible to 200% text scale.
- One straightforward task at a time; recording/pause/resume/finish must always be legible. No tiny touch controls for speaker cards and no hidden swipe-only critical action.

## SPEAKER / RECORDING RELEASE BLOCKERS
1. IDI roster: interviewer `INT`, respondent `R01`, optional translator/observer. FGD roster: `MOD`, `P01…Pnn`, optional co-moderator/translator. Stable anonymized IDs mandatory; allow corrections with audit.
2. Distinguish diarization from identity; auto labels are provisional, never inferred real names. Unknown/overlap are valid honest states.
3. Recording is explicit-consent gated, pause/resume persisted with segment and clock mapping, all OS/low-storage interruptions checkpointed and displayed.
4. Verify speaker turns with audio-backed evidence when available; text-only imports have unknown timestamps not invented values. Verify human reviewer or document unknown turn as exception before verified status. No silent acceptance.
5. Raw audio/transcript retained securely, corrections versioned, quote anchors preserved or flagged needing reanchor.

## HUMAN RESEARCH DECISION GATES
- Human can code without AI. AI suggestions must be `pending_human_review`, with verified source spans, accept/edit/reject and signed decision.
- Never let AI approve a transcript, codebook, theme, analytical interpretation or report. No fabricated quotations, data, references, speaker identities, methodological claims or statistics.
- Codebook agreement statistics and forced consensus only for applicable approaches; reflexive thematic analysis must support interpretation differences rather than mandatory inter-rater reliability.
- Independent coders remain individually attributed; secure sync merges cannot overwrite conflicting decisions. Reviewer adjudication logs rationale, source and timestamps.
- Every reported verbatim quotation references source ID, transcript revision, speaker/turn and offset (or explicit not available), and must be approved by a human.

## AI DISCLOSURE IS BLOCKING
- Every generated draft/report contains **Consolidated AI-use declaration** with truthful scoped no-events statement or verified use details. Never leave it out, even when AI disabled.
- Log provider/vendor, actual model ID (if known), task, date, scope, redaction, local/remote, prompt revision, human decisions. Separate transcription/diarization, AI code suggestions, theme assistance, writing editing; research Methods vs writing Acknowledgments as appropriate.
- AI cannot be report author. Citation generator must use actual metadata; missing tool/model/share URL stays empty and triggers review. Journal style selectable. Cover-letter reminder available.
- Report approved/publishable status requires designated human signature, verified quote ledger, research-method information or flagged limitations, and audited AI declaration.

## SECURITY / CONSENT HARD GATES
- Offline-first, local-only default. Encrypt audio, transcripts, projects, memos and identities at rest using audited authenticated encryption; protect keys via platform keystore, lock/backups, no plaintext temp or OS photo gallery leaks.
- Separate recording consent from external AI transfer approval. Cloud transcription/coding is opt-in per source/scope/job and subject to project restrictions. AI config cannot override ethical restrictions.
- No API key compiled into app, code, reports, logs or backup. BYO keys stored securely; production backend broker preferred. No assumption free Gemini/OpenAI API credit exists.
- Role access enforced at repository level; P2P must use authenticated pairing, end-to-end encrypted transfer and conflict review. Disable until tested.
- No 'encrypted', 'fully offline', 'AI-transcribed', 'secure', 'collaborative' or 'publication-ready' claims without validated implementations.

## Deliverable quality
- Use source-control-friendly immutable model objects and versioned migrations; unit tests for model schemas and role actions; instrumented tests for pause/resume and OS interruptions.
- Test import TXT/MD/CSV/JSON, speaker validation, consent, AI provider failures, human approvals, quote anchoring, report disclosures, offline export, parallel coder conflicts and accessibility.
- Only real actions; unfinished features remain visibly unavailable, not fake buttons. Before each milestone inspect existing code/tests, implement minimal vertical slice, run flutter format/analyze/test where available, report actual results and blockers. Do not claim Flutter SDK checks if not run.

## Indigo grouped project workspace — 2026-11-03

QualiCode's first authenticated screen is a quiet grouped project list with a circular New Project action and visibly **disabled** Data, Coding and Analysis actions. Keep the four Projects/Data/Coding/Analysis bottom destinations and the routed session Settings. Never make unimplemented transcript collection, coding, analysis, AI, export or secure vault actions appear enabled. Existing research projects remain in-session only; no durable storage or consent/security claims may be inferred from the new visual style. Use the app's indigo theme for navigation selection. Preserve codebook and research metadata semantics and test keyboard and 2× text scaling.

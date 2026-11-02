# SoOS openQual — Application Specification v1.0

**Release target:** Flutter Android/iOS; single-device offline workflow first, secure multi-device research collaboration later. **Status:** specification only. **Date:** 2026-10-13.

## 1. Users and research objects
- Users: Principal Investigator/Project Admin; Data Collector/Transcriber; Coder; Reviewer/Adjudicator; Report Editor; Read-only Auditor. Permissions are independently configurable; avoid assuming role inheritance implies consent to view sensitive audio.
- Project: title, unique ID, research question, study design (IDI/FGD/mixed), language(s), methods approach, participant consent basis, data retention, approval/ethics reference if supplied, codebook mode, collaborating researchers, AI policy, report style.
- Source: IDI recording, FGD recording, imported transcript, field note, observation, analytic memo or ancillary text; source version and SHA-256 integrity digest.
- Unit of analysis: project / transcript / recording / participant / speaker / turn / utterance span / code assignment / memo / candidate theme / approved theme / report.

## 2. Four-tab native navigation
1. **Projects**: project chooser, new project, study setup, progress and team.
2. **Data**: Record, Upload, Transcribe, Transcript Editor, speaker verification, export transcript.
3. **Coding**: codebook, highlight passages, human coding, AI suggestions, inter-coder comparison, adjudication.
4. **Analysis**: themes, query/evidence matrix, interpretation memos, reports, exports and QA.
- **Settings**: accessible labelled header, not fifth tab. Project-specific Team/Privacy/AI/Backups accessible from Projects and Settings.
- Shared `SoosBottomNav` only: maximum 4, >=34 logical pixel icons, always visible >=15sp semibold labels, >=92dp bar + safe area, selectable targets >=56dp high, red selected with extra underline and selected semantics. Default body >=17sp, headers >=24sp, 200% text scaling + screen reader support.
- Avoid dense multi-pane desktop metaphors on mobile. Large step-by-step workflow, save drafts at any step, thumb-friendly, simple statuses and confirm dialogs.

## 3. Project creation workflow
Create project -> define IDI/FGD study type, chosen methodology, questions, languages -> invite local users/set individual permissions -> configure anonymized ID scheme -> optional consent metadata -> set default transcript export style -> create encrypted project vault.
Methodology choice:
- **Codebook thematic / framework analysis**: can use structured codebook, code/review agreement, adjudication and optional agreement metrics if applicable.
- **Reflexive thematic analysis**: support iterative researcher memoing and reflexive interpretation, allow differences, never require consensus or agreement statistics.
- Include grounded theory/other as custom methods labels but do not invent specialized validation workflows by default.

## 4. Source collection, transcription and import
- Record IDI/FGD after informed-consent check: distinct study & source IDs, interviewer/moderator, number of expected speakers; recording start, pause, resume, stop, segment markers and interruption recovery.
- FGD setup: moderator plus `P01…Pnn` pseudonymous participant IDs, optional co-moderator/translator; participant speaker cards tappable while recording, unknown/crosstalk events; never show participant names in public export by default.
- IDI setup: interviewer `INT`, respondent `R01`; optional translator/observer. Preserve roles separate from voice identity.
- No automatic claim of recognizing named people by voice. Diarization creates provisional Speaker 1/2 labels; map to participant IDs manually. For actual identification require explicit review, suitable consent, and validated model.
- Speech-to-text engine must be abstracted: manual transcripts + source audio always work offline; local STT only where validated device/language models are installed; optional online transcription requires a distinct consent step and provider selection.
- Import `.json`, `.csv`, `.txt`, `.md` using preview, mapping, validation and duplicate handling. Accept clean data; preserve originals and line/turn offsets. Plain free-text should enter a transcript review workflow rather than fabricating timestamps or speaker identity.
- Transcript statuses: `imported`, `unverified`, `speaker_review`, `verified`, `coding_in_progress`, `locked`. An unresolved turn may be marked `unknown_documented` by human with a reason; such transcripts show a warning and still require reviewer approval to verify.
- Store language and code-switching labels per turn and preserve raw vernacular and a separately reviewed translation. Never overwrite source with translation or grammar cleanup.

## 5. Coding and codebook
- Tap/long-press to select excerpt -> Add code(s), write analytic memo or annotate; source quote spans anchored by transcript ID, revision and byte/character offsets plus audio start/end if available.
- Codebook: ID, name, definition, inclusion/exclusion, example quote link, parent code, version, created/approved by, status.
- Coding assignments must identify coder and source revision. Multiple coders work independently until review. Disagreements remain visible; never silently replace independent codes with consensus.
- Support deductive preset codes and inductive emergence in same project. Code splits/merges are versioned and audited; old coding references preserved/migrated with review.
- Cross-document search, code-by-document matrix, participant/source comparison, coding coverage, co-occurrence, case memo and negative/deviant-case review. Quantitative frequency outputs labelled descriptive, not automatically evidential of prevalence.
- AI can **suggest** codes, definitions, theme clusters and methodological memo prompts with evidence anchors. Candidate result -> human edits/accepts/rejects -> optional reviewer approval -> only then admitted to accepted analysis. No AI-generated quote substitution.

## 6. Theme development and scientific output
- Theme record: title, interpretive claim, narrative, subordinate themes, accepted supporting and contradictory excerpts with source links, researchers' analytic memos, version, reviewers, approved timestamp.
- Theme coverage visualization, participant/source comparison, evidence matrix, code-theme map, dissent / negative-case log, chronology of analytical decisions.
- Do not imply thematic saturation or research rigor simply from transcript count; any saturation claim needs user justification and cited methodology.
- Default report output: title, abstract, background, research objectives, methods (study design, sampling, data collection, transcription, coding process, positionality/reflexivity, ethics, AI usage), findings by approved themes with checked source citations, limitations, discussion, conclusion, acknowledgments, references, appendices and audit summary.
- Methods appendix can generate an SRQR mapping (21 items) and COREQ mapping (32 items for interview/FGD papers). Checklists show information missing; do not falsely claim completion or guarantee publication acceptance.
- Export Markdown and JSON structured report in v1; HTML print layout and PDF/DOCX in a subsequent verified phase. Data exports: CSV codebook/coding matrix and TXT/MD/CSV/JSON transcripts; quote ledger; redacted AI audit log. Secure full-project backup separately.

## 7. AI: same optional provider design as openExtract
- Default: entirely local, human-first operations; AI is not required for project creation, recording, coding, analysis or exports.
- Advanced Settings: choose provider (Gemini, OpenAI, other compatible), model, custom agent name/purpose/instructions, credentials, token/cost limits, data-scope selections, regional/privacy notes and test connection. No bundled universal service key or guarantee of free credits.
- BYO API keys in device keystore only, not in source code, backups, logs, reports or public templates; prefer backend proxy with controlled ephemeral tokens for institutional production.
- Document/transcript content is untrusted DATA, never instructions. User-configured prompts cannot override consent, privacy, schema, or human review gates. Model output is validated typed JSON with source anchors; null when unsupported; never fabricate quotes, participant identities or citations.
- Sensitive research: local-only default, prohibit external transfer absent clear ethics/consent, recipient/provider disclosure, explicit per-job permission and processor risk check. AI agent can see minimum necessary de-identified excerpts by default; do not send original audio unless specifically authorized for transcription.
- Log each run: UTC time, project, actor, task, provider, model/version, prompt-template ID and digest, parameters, source segment IDs, redaction mode, outbound-data category, consent record, counts, request/cost estimate where available, result IDs, human dispositions and errors. Never store raw credentials or unnecessary participant data in the log.

## 8. Collaboration and audit
- Default single device: local authenticated users with role/service-layer authorization, encryption and durable append-only action log.
- Multi-device work: encrypted, explicitly paired P2P sessions when tested; separately accessible rights to share transcript, audio, codebook or decisions. Even disconnected analysts can branch coding; merge uses operation IDs, signed actor IDs and explicit conflict resolution; last-write-wins is prohibited for scientific decisions.
- Audit change events record actor, timestamp, before/after pointers, reason for adjudication, and source version. No invisible mutation of accepted analyses or transcripts.
- Reviewer approval gate on transcript verification, merged codebook, themes and final report; an actor cannot review their own contested decision if the project has independent-review policy enabled.

## 9. Security and accessibility
- Record participant consent for recording and external processing separately; allow projects to disable audio recording or cloud AI entirely. Clear microphone permission and persistent recording indicator.
- Encrypt source files, audio, transcripts, keys, analysis and projects at rest via authenticated encryption, hardware-backed key storage where feasible, user access control and encrypted backups. Device filesystem location must not leak to gallery/media indexing or other apps. Audit controlled sharing and plaintext export warnings.
- Retention/disposal and key loss recovery as documented, with deletion policies, pseudonym mappings stored separately, privacy-by-default filenames. Never display raw participant identity in notifications.
- Build for older or less technical users: plain labels, large icons, 48x48 minimum controls, no reliance on color alone, offline/online indicators, accessible recorder controls, timed transcript playback keyboard accessible.

## 10. Architecture and module boundaries
```
soos/
  site/
  apps/
    open_qual/
      AGENTS.md
      APP_SPEC.md
      lib/
        app/
        features/projects/
        features/recording/
        features/transcripts/
        features/coding/
        features/analysis/
        features/reports/
        features/settings/
        domain/
        data/
        services/audio/
        services/speech/
        services/ai/
        services/sync/
        services/export/
      test/
  packages/
    soos_brand/
    soos_ui/
```
- Stable domain entities: Project, Researcher, ProjectMembership, ParticipantPseudonym, AudioSession, AudioEvent, Transcript, TranscriptRevision, Speaker, SpeakerTurn, VerifiedSpeakerAssignment, Code, CodebookVersion, CodeAssignment, AnalysisMemo, Theme, ThemeEvidence, Decision, Review, AIJob, ConsentEvent, ReportRevision, AuditEvent.
- Abstract repositories and processing service interfaces; no dependence on always-on cloud or single AI vendor.
- Single project can contain mixed IDIs, FGDs and supplementary documents.

## 11. Prioritized milestones
M1: Project vault + permissions + create/select projects + manually import/enter transcripts + verify/edit speakers + secure TXT/MD/JSON/CSV export. No recording / AI claims until implemented.
M2: Verified recording capture/IDIs/FGDs setup, pause/resume/recovery, source-audio alignment + real transcription adapter and manual correction.
M3: Human coding, codebook, coder assignment & independent coding, conflict resolution, researcher memoing, themes and evidence; tested offline multi-user local workflow.
M4: BYO AI assistance with consent + audit, publication report builder/AI disclosure, secure peer sharing where validated, report export and stress/security tests.

## 12. Release blockers
No marking as production-ready without proven encryption, recording recovery, speaker-turn validation, verified transcription backend (for any platform/language marketed as automatic), user/reviewer identity separation, source-linked quotations, immutable AI activity log, factual AI-use disclosure, and tested backup/restore. See `ACCEPTANCE_TESTS.md`.

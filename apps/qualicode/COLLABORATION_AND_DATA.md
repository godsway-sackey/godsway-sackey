# Multi-Coder Collaboration, Data Model and Portability

## Actor roles & separate permissions
| Role | Allowed work (subject to consent/data scope) |
|---|---|
| PI / Admin | Configure project; assign users/roles; approve publication; manage disclosure and retention |
| Field collector | Create/record sessions; edit own source drafts; cannot publish final themes |
| Transcriber | Access permitted audio/transcripts, edit and submit speaker verification |
| Coder | Independently annotate approved transcript revisions, propose new codes & memos |
| Reviewer | Compare coders and adjudicate if policy permits, approve transcript/codebook/theme |
| Report editor | Assemble reports from accepted evidence; cannot invent accepted findings |
| Auditor | Read designated redacted audit history, no source participant identifiers by default |
All roles must use actual identity and authorization checks at data repository and export boundaries. The same participant may have multiple roles; explicit project scope prevails over role presets.

## Offline collaboration
- Single device first with per-user logins and distinct attribution; lock on app background, role session timeout.
- Later P2P via authenticated pairing, encrypted handshakes, per-project scoped transfer manifests, preview and explicit approval. No silent local Wi-Fi broadcasting of research data.
- Every edit is an append-only versioned operation with global operation ID, actor, clock, source hash and affected entity. Independent coder assignments from disconnected devices stay separate. Detect concurrent codebook edits and display both; never use last-write-wins for analytic conclusions.
- If a coder's transcript revision differs from reviewed source, flag code assignment as `needs_reanchor` instead of remapping blindly.
- Conflict resolution creates a new decision record (proposal, counterproposal, adjudicator, rationale) while retaining originals.

## Core data invariants
- `source_id` and `transcript_revision_id` immutable. Participant IDs are project-scoped pseudonyms; do not embed names in ID.
- Every quote in a report points to `source_id`,`transcript_revision_id`,`turn_id`,`char_range`,`speaker_id` and, if available, audio segment offsets. Editing quoted text requires new revision and review.
- AI proposals and human codes never share a status without clear provenance (`suggested`, `accepted`, `rejected`, `superseded`).
- Analyst memo linked to project, evidence ranges, author, timestamps and method approach; cannot be retroactively passed off as first-time contemporaneous memo.
- Store consent reference and expiry; user must select project and authorized data scope before import/export/sync.

## Supported source import
- JSON: canonical schema preferred; allow schema mapping but reject invalid speaker IDs and broken references.
- CSV: one-turn-per-row or document-per-row mapping, Unicode/UTF-8, column validation, quoting/newlines, duplicate previews; spreadsheet formula injection prevention on export.
- TXT and Markdown: preserve complete raw content, blank lines and Unicode. Detect possible speaker-tag structure only as unverified suggestion; no invented timing.
- Audio: M4A/MP4, WAV as platform permits, retain original hash and processing metadata; no promise of universal codec support.
- Export canonical `.json`, `.csv`, `.txt`, `.md`, human-reviewed anonymized report, codebook and decision log. Exports are user-triggered and plain files may be sensitive even on an encrypted device; warn before share/Save to Files.
- Encrypted `.soosqual` backup: versioned manifest, authenticated encryption, integrity checks, restore preview, key recovery guidance and transaction rollback tested. Explicitly separate project backup from shareable research export.

## Encryption & risk treatment
Authenticated encryption for source files (audio/transcripts/exports in vault) and protected-at-rest DB, OS secure keys, strong recovery mechanism, distinct data/content keys for participant linking files; server need not be trusted to decrypt when P2P syncing. Never claim generic SQLite is encrypted. Avoid cleartext temp audio, thumbnails or OS media indexing. Redact sensitive details in analytics and notifications.

## Audit events
`project_created`, `source_imported`, `recording_started`, `recording_paused`, `recording_resumed`, `recording_finished`, `turn_speaker_assigned`, `turn_text_corrected`, `transcript_verified`, `code_proposed`, `code_accepted`, `code_rejected`, `codebook_changed`, `review_decision`, `theme_approved`, `ai_call_authorized`, `ai_result_returned`, `ai_result_accepted/rejected`, `report_generated`, `report_approved`, `export_created`, `backup_restored`, `role_changed`. UTC timestamps, user IDs, object IDs, hashes and reasons; no plain transcript in audit log.

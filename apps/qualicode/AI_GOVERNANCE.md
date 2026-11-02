# AI Agents, Processing Consent, and Human Acceptance Policy

## Optional AI, never a prerequisite
- Base app supports offline project creation, audio capture (when implemented), transcript import/review, coding, theme building and reports without any configured model.
- Advanced AI configuration mirrors openExtract: provider, model, credential, agent nickname, purpose, custom prompt/instructions, parameters, approved tasks and expenditure ceiling. Gemini/OpenAI are selectable providers but free API credit is **not guaranteed**. 'Test connection' must never send participant content.
- Never embed a vendor-wide API key in APK/IPA or repository. BYO keys are advanced mode stored using platform keystore; institution production should use user-controlled backend/broker and explicit privacy terms.

## Two AI task channels, distinct permissions
1. **Transcription (optional):** local model where installed/validated, or independently approved remote STT. Original audio may only be uploaded after explicit permission and consent. Diarization suggests `SPEAKER_1`; identity must be human verified.
2. **Analytical assistance (optional):** user-allowlisted de-identified text spans; suggest codes/codebook definitions, comparisons, candidate themes, memo questions, or first-pass report language. Remote AI never approves or silently changes source analysis.

## Request authorization gate
Before each remote AI job: show provider + specific model, purposes, exact segments/documents, content categories to transmit, whether content is de-identified, cost estimate if available, retention/data-use warning and consent basis. User must accept, request gets unique consent ID. When sensitive/restricted: default OFF and block if project policy prohibits external processing, regardless of user preferences.

## Typed result contracts
- Code suggestion: proposed code, definition, evidence `[source_id, turn_id, start/end chars]`, rationale and uncertainty; status `pending_human_review`.
- Theme suggestion: candidate theme, narrative hypothesis, accepted-code IDs, evidence/contradictory evidence pointers, limitations; status `pending_human_review`.
- Transcription result: candidate turns with timestamps/language and probable diarization IDs; `speaker_verified=false`.
- AI report draft: only cite approved themes/quotes; sections tagged `draft_ai` until reviewed. No unsourced literature claims or fabricated citations.
- Reject malformed JSON and model outputs that add new speaker identities, citations or data fields outside schema. Display error rather than assuming compliance.

## Human decision checkpoints
Coders accept, edit or reject AI code proposals; reviewer independently approves contested codes/themes where mandated. Project PI/report editor signs final outputs and verifies quotations. All dispositions logged and undo produces a new version, not deletion of history.

## AI provenance for publication
Each task log includes agent config ID/revision, vendor, exact model identifier if returned, API endpoint class, model/version label as reported, date, task type, prompt template + hash and optional locally protected prompt text, input segment IDs, deidentification, actor, run outcome and human decisions. Record provider privacy setting/tier if known, but never assert unverified data handling. Citation generator reads this log and shows missing details as 'not recorded' rather than inventing them. No nonconsensual cloud inferencing.

## Core privacy principle
Free-tier AI or user-supplied key does not remove research ethics and confidentiality obligations. Separate participant consent for recording, sharing and third-party processing where necessary. Disclose vendor and information sent, not only model brand. Protect credentials and signed request tokens, avoid accidental logs, implement deletion and cancellation semantics.

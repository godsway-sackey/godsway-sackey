# IDI/FGD Speaker Structure & Recording Protocol (MANDATORY)

## Why this is mandatory
Speaker **diarization** means estimating when distinct voices speak; **identification** means assigning a real-world person to a voice. Neither automatic speech recognition nor diarization can reliably prove identity across all devices, accents, group sizes and noisy recordings. Speaker cards are manually mapped to pseudonymous participant IDs; the app must never silently promote unverified diarization to identity.

## Before recording
1. Select project, study event type (`IDI` or `FGD`), source ID, preferred language and consent status. No audio capture before explicit consent confirmation and OS microphone permission.
2. **IDI**: seed speaker roster with interviewer `INT` and respondent `R01` (editable role names), optional `TR01` translator / `OBS01` observer. Confirm which voices will be recorded.
3. **FGD**: seed moderator `MOD`, optional co-moderator `CO-MOD` and translator `TR01`; create one participant card per attendee `P01`, `P02`, ... with optional seat position, pseudonym and optional voice sample only if separately consented. Roster size not arbitrarily capped; prefill number from attendance and allow additions during sessions.
4. Each speaker gets a stable `speaker_id`, `display_label`, `role`, `participant_ref` if applicable and `verified_by`. Do not put legal names in speech-output data.
5. Setup preview shows speaker roster, language, estimated free disk space, recording quality, recording consent check and secure storage status; START is disabled until prerequisites satisfied.

## Recorder UI
- Big clearly labeled buttons: **Start**, **Pause**, **Resume**, **Finish**; elapsed **recorded** time and wall time separately shown.
- Live current speaker selector: tap an `INT` / `R01` or `Pxx` card to mark approximate speaker onset, tap **Unknown** or **Overlap** if not certain. Tap is **not** proof of exclusive voice activity.
- Event markers: interruption, participant joined/left, crosstalk, background noise, interpreter speech, participant refusal, important nonverbal event and private note marker.
- On pause: close current audio segment cleanly, persist pause event and durable checkpoint, do not count paused time as speech. On resume: create a new segment and map new segment position into session audio timeline.
- Separate `wall_time_utc`, `segment_offset_ms`, `recorded_elapsed_ms`, and `session_elapsed_ms`, so timestamps remain meaningful after pauses and device interruptions.
- On OS interruption, low storage, incoming call or permission revocation: flush audio, store recovery state, show partial recording; never claim all speech was captured. Resume as next numbered segment with recorded gap event.
- Lock screen/background recording only if explicitly configured, legal and tested per OS; show platform indicator and data-security warning. Never bypass microphone permission.

## Transcription pipeline
- Preserve immutable encrypted original audio segments and digest; derived waveform and playback snippets reference source ID.
- Optional local STT or approved provider STT can generate candidate word/turn timestamps; diarization is **tentative** and may have `speaker_id: null` with raw label `SPEAKER_02`.
- Correct text and segment boundaries manually. For every turn store: source/audio segment, `start_ms/end_ms` (when known), original text, revised text, verified speaker, provenance (`human`, `local_stt`, `remote_stt`), reviewer, language and confidence/uncertainty marker.
- A human reviewer must resolve `unassigned`/`conflicting` speakers or record an explicit documented unresolved classification and reason. `verified` requires reviewed completeness and any unresolved labels flagged visibly.
- An interrupted session can yield many audio segments. Transcript timebase requires global session offsets; no duplicate timestamps and no false continuity across gaps.
- FGD cross-talk can link multiple candidate speakers; store overlapping turns and notes without forcing a single unique speaker when actual voice separation is uncertain.
- Speaker names/consent mapping is separately encrypted and inaccessible to coders if their permission excludes identity mapping. Exports use stable pseudonyms by default.

## Structured transcript rendering (example ONLY)
```
Source: FGD-2026-001 | Session languages: en, tw | Status: SPEAKER_REVIEW
[00:00:08–00:00:17] MOD: What has your experience been?
[00:00:17–00:00:31] P01: It sometimes takes a long time to get the service.
[00:00:30–00:00:35] UNKNOWN [overlap]: I agree with that. [needs verification]
[00:01:03] [PAUSE]
[00:02:16] [RESUME; recorded gap preserved]
```
**All sample text is fictional.** Confirmed statements should be backed by underlying audio/time offsets; text-only imported transcripts may use `start_ms: null`.

## Verification and export gates
- `source_verified=false` until roster reviewed; all candidate turns reviewed/flagged; timestamps valid or explicitly unavailable; segments backed by original audio where applicable; reviewer signs off.
- Exports: canonical structured JSON; human-readable Markdown/TXT (`[timestamp] ID: text`); CSV one turn per row, with escaped cells and formula sanitization. Transcript text exported with pseudonyms and no identity map by default.
- When reassigning a speaker, record immutable before/after, reviewer and reason. Re-examine evidence/code links for impacted turns.

## Testing
Test 2-speaker IDI, 9-speaker FGD, translator, overlapping voices, accents/code-switch, no speech, unknown speakers, stop/resume, power loss, microphone interrupted, zero space, duplicate participant card, delete roster entry after coding, all transcript export formats and replay-linked correction.

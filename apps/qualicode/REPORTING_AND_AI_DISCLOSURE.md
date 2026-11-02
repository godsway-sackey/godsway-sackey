# Scientific Reports, Automated AI Disclosure & Citations

## Goals
Reports are editable research **drafts** grounded in human-accepted transcripts, coding, themes and analytic decisions. They may support a manuscript workflow, but do not assert academic peer review, COREQ/SRQR compliance or publication readiness automatically.

## Default report structure
1. Study details: project/title, research team roles, study dates, revision, methodological approach.
2. Abstract, introduction/background, aim/research questions.
3. Methods: design, context, recruitment/sampling, data collection (IDI/FGD), recording and transcription, speaker verification, language/translation, data analysis approach, coding team/review/adjudication and reflexivity, ethics/privacy, **AI use in data analysis**.
4. Results/findings: human-approved themes with analytic descriptions, verbatim checked quotations and transcript/speaker reference codes; negative/deviant case notes and relevant comparisons.
5. Discussion, methodological strengths/limitations, implications, conclusions.
6. Acknowledgments including AI writing assistance if used; funding/conflicts of interest as entered by humans.
7. References and appendices: codebook version, anonymized quote ledger, audit summary, methods checkpoints, optional SRQR 21-item / COREQ 32-item checklist mapping, report-specific AI event register.

## Nonnegotiable source integrity
- A findings quote cannot enter an approved report unless mapped to original source and verified transcript revision, with pseudonymous speaker attribution and evidence span. **No generated synthetic quotations** in studies.
- Quotations can be redacted under configured rules, but raw/source and displayed redaction are linked; redactions indicated in output.
- No fabricated references, DOIs, page numbers, participant identities or reported agreement statistics.
- Every conclusion should be traceable to approved theme memo(s) with contradictory evidence review.
- AI may draft sentences from selected accepted findings; AI cannot be named an author or mark its output accepted.

## Mandatory AI-use declaration in every report
Report settings display one of: `no_ai_events_recorded`, `ai_used_verified`, `ai_metadata_incomplete`, `audit_not_available`. Do not equate no logged events with proof that none occurred outside the app; use exact scoped wording.
**Generate these fields from the immutable project job log (filtered to report's cited sources and analysis window):**
- tools/providers/models/model identifiers, vendor and agent labels, dates/time window;
- task types: transcription; tentative diarization; code/theme suggestion; report structuring/drafting; grammar editing;
- source scope: segment IDs/counts and whether local/remote, audio/text vs excerpts, deidentification status;
- human oversight: reviewed/modified/rejected/accepted by and process (totals may be provided, not private names);
- any known limitations or missing events and data handling profile;
- prompt template version hashes + stored project run IDs for reproducibility (exclude sensitive prompt/participant contents from public report).

### Where to disclose
- **Methods**: AI transcription, segmentation, coding, theme suggestions, analysis support or figures/tables.
- **Acknowledgments/Author note**: AI drafting, editing and writing assistance when relevant.
- **Declaration statement**: concise consolidated summary regardless of AI use, generated before report export.
- **Reference entry**: selectable target style, ideally APA, journal-specific or Vancouver-style adapted. Render only actually recorded provider/model/date/URL and any genuinely shareable retrievable chat reference. A vendor/tool is **not an author of the research**. If a target journal prohibits formal AI citations, retain disclosure and follow its instructions.
- **Submission checklist**: includes reminder to disclose in cover letter if required and check publisher policy.

### Suggested auto text when verified AI events exist (all bracketed fields populated from audit)
> During [analysis period], the research team used [provider/tool/model] within SoOS openQual for [exact tasks]. [Source scope] was processed [locally or by stated third-party service], subject to the project's consent and data-handling settings. Outputs were treated as provisional. [Names/roles of researchers or reviewers] reviewed the relevant transcript segments, corrected speaker attributions, and accepted, modified or rejected suggested codes and candidate themes before final interpretation. The resulting quotations, theme descriptions and conclusions were verified and approved by [designated human reviewer]. AI did not serve as a study author. Details of the processing configuration are documented in the study audit record [audit reference].

### Suggested auto text when zero AI events are recorded
> No AI-assisted transcription, coding, theme development or report drafting activity was recorded **within SoOS openQual** for the sources and report period covered by this draft. The research team must confirm whether any AI tools were used outside the application before manuscript submission.

### Handling missing audit data
Do not invent a tool, provider, model, date, human reviewer or citation. Insert **ACTION REQUIRED: AI provenance incomplete** in Methods and at report-export review. Users may add a human-attested off-platform AI activity entry with author/date, clearly labeled `self_reported`, and reviewer sign-off; never silently convert it to system-verified.

## Citations policy / publisher differences
- ICMJE recommendations (updated Jan 2026) request disclosure and description of AI use; analysis in Methods, writing support in Acknowledgments; AI not an author, not a primary evidence source.
- COPE likewise requires transparent disclosure of how AI tools were used in relevant methods and keeps authors accountable.
- APA 2025 guidance advises disclosure in a relevant part of a manuscript and reference entries where appropriate. Specific reference formatting depends on how the tool was used, whether its interaction can be retrieved, and the journal's requirements.
- **Do not fabricate an APA chat-sharing URL or a model version**. If a retrievable chat URL is absent, offer a truthful software/tool reference based on actual vendor metadata; ask user to review.

## Template and export behavior
- Markdown report v1; structured JSON includes section provenance and reviewer decisions. CSV quote and evidence ledger; TXT/MD transcripts. PDF and DOCX exporters are future adapters until implemented/tested.
- Reports can be generated early as `draft_unreviewed`, but **publication-approved export** is blocked until mandatory sections, AI declaration, sources and human report approval are verified. Ordinary draft download can include large DRAFT watermark/header and unresolved metadata flags.
- Generated Reports dashboard: view each section's provenance, AI-assisted indicator, missing methods info, required decisions, SRQR/COREQ item coverage, audit health and approval history.

## References
Read `docs/REFERENCES.md` for linked primary sources; citations in actual manuscripts require reference review by an author and should never use these guidelines as stand-ins for study-specific literature.

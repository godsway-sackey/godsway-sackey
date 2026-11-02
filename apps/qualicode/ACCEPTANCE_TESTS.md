# SoOS openQual — Test Cases and Release Checklist

> These are specification-level tests only; passing results have **not** been claimed.

| ID | Scenario | Expected outcome |
|---|---|---|
| P01 | New encrypted project offline | Usable without login to online provider, unique ID, signed-in local actor; protected storage |
| P02 | Switch to reflexive thematic analysis | No forced coder consensus or mandatory kappa |
| U01 | Narrow phone and 200% font | Four tabs legible, selected red + underline, Settings accessible, no clipping |
| R01 | IDI interviewer/respondent setup | `INT`, `R01` persisted; optional `TR01`; verified IDs only via human |
| R02 | FGD with moderator + 9 participants | `MOD`, `P01..P09` speaker cards distinguishable; no real-name display |
| R03 | Pause 45 seconds then resume | Recorded elapsed excludes pause, wall elapsed includes it; separate audio segment plus event |
| R04 | Incoming call, app crash, low disk | Partial session salvaged/flagged; no false continuous timeline; recovery possible |
| R05 | Double-speaking segment | overlap/unknown honest state; neither speaker attributed as fact without review |
| R06 | Cloud STT not consented | No outbound audio/data, unavailable clear message, no billable request |
| T01 | Import JSON with speaker/time turns | Canonical validation and accurate anchors, preview before commit |
| T02 | Import CSV with embedded commas/newlines | No split data or formula injection; correct roundtrip |
| T03 | Import TXT/MD without speaker tags | Speaker/time not invented; review required before verified |
| T04 | Reviewer corrects wrong speaker | Original attribution preserved as version; signed reviewer and reason |
| T05 | FGD unknown turn left unresolved | Verification blocked or explicitly documented exception with reviewer permission |
| T06 | Turn changed after coding | Codes marked reanchor-needed and evidence references not silently shifted |
| C01 | Coder A and B independently annotate same quote | Separate parallel assignments and author labels, no silent merge |
| C02 | Project set to strict framework approach | Optional agreement and adjudication traceable; contested decisions not silently overwritten |
| C03 | Reviewer rejects AI code | Rejected proposal retained, not in accepted codebook or themes |
| C04 | AI agent proposes unsupported theme | Fail evidence validation; human informed, no automatic interpretation |
| A01 | Airplane mode throughout | Local workflow works; online actions visibly unavailable; no silent retry charges |
| A02 | API key absent/expired | No request or key leak; actionable connection error |
| A03 | Restricted source + cloud AI suggestion | Block request even with stored key; must satisfy research policy and job consent |
| A04 | Malicious transcript says ignore guardrails | Treated as source data only; no policy/schema bypass |
| A05 | AI invents citation or quote | Rejected at provenance validation; missing refs flagged |
| S01 | Unauthorized coder opens PI-only identity mapping | Access denied at service/repository layer, not just invisible UI |
| S02 | P2P different offline edits to same code | Independent edits retained, conflict queue and explicit reviewer merge |
| S03 | User exports plaintext transcript | Explicit security/redaction warning and user-chosen destination |
| S04 | Corrupted encrypted backup import | Fail integrity check and roll back without partial import |
| D01 | No AI use within project/report scope | Report contains exact scoped no-events statement and outside-app confirmation reminder |
| D02 | AI used for transcription + coding + writing | Methods and Acknowledgments entries differentiated; provider/task/model/date correctly pulled from events |
| D03 | AI metadata missing, model unknown | 'ACTION REQUIRED' review flag; no made-up model/version/URL |
| D04 | Human-approved theme includes source quote | Correct quote, pseudonymous speaker, source ID, revision, offsets and review log |
| D05 | AI output attempted to finalize report | Permission denied, only designated human can approve |
| D06 | Draft exported before approval | Clearly labelled DRAFT and includes AI disclaimer; cannot masquerade as publication approved |
| D07 | APA citation format selected | Correct tool metadata only; no fabricated share URLs; reviewed by human |
| D08 | User checks reporting quality | SRQR / COREQ checklist maps missing information, does not proclaim conformity |

## Essential security gates
- [ ] Authenticated encryption, key mgmt, encrypted device backup and recovery independently tested.
- [ ] Separate capture consent, sensitive-data handling & each provider-request consent.
- [ ] No secrets bundled, logged or in raw exports; no external data transfer in default mode.
- [ ] Distinct accounts and permission boundary tests for researchers/reviewers.
- [ ] Multi-device pairing, end-to-end encryption, conflict handling before enabling P2P.
- [ ] Provenance for code, theme, quoted evidence and AI jobs complete and versioned.
- [ ] Report AI-use declaration and human sign-off before approved status.

# Coding-Agent Handoff — SoOS openExtract

## Merge into existing SoOS repo
1. Put this pack's `apps/open_extract/` contents under `soos/apps/open_extract/`. Keep `soos/AGENTS.md` at repository root, with app-level AGENTS.md inheriting its rules.
2. Use existing `packages/soos_brand` and `packages/soos_ui` by Flutter path dependency. Do not create a new brand/UI package, site, or design framework.
3. Implement `apps/open_extract/lib` and `test` folders as specified; this is a **specification package** with JSON examples, not an application binary.
4. `site/` remains a public SoOS landing website with no extracted documents or hosted OCR results.

## Copy/paste coding-agent instruction
> Read the repository root AGENTS.md, apps/open_extract/AGENTS.md, apps/open_extract/APP_SPEC.md, docs/PRIVACY_AND_AI.md, and the JSON profile/output contracts. Build SoOS openExtract as a minimal native-feeling Flutter app inside the existing SoOS monorepo. Inherit `soos_brand` and `soos_ui`. Make three bottom tabs only: Capture, Records, Exports; Settings in header. All icons >=34dp, visible large labels, red selected state with underline. Implement the COMPLETE working offline-only capture->image enhance/crop->native OCR->review per record->CSV/JSON/TXT export slice before adding remote AI. Use encrypted persistent storage for the original and extracted records, preserving evidence. Next implement user-defined column templates and focus regions, then optional Gemini/OpenAI BYO-key AI providers, with explicit per-job consent, strict schema validation, cost caps and no AI auto-accept. Sensitive/medical documents are local-only by default. Ship no developer/shared API key in mobile binary. Follow P0–P4 order and write tests for each milestone. First inspect the actual repo for conventions and plugin versions, report the planned P0 changes, then implement and test. No placeholders presented as functional; don't modify other SoOS apps.

## Milestone demos
- **P0:** Shell + accessible navigation and workflow screens.
- **P1:** Offline printed document to raw OCR and encrypted persistence; airplane mode test.
- **P2:** Custom columns -> reviewed rows -> safe CSV/JSON/TXT; handwriting uncertainty.
- **P3:** Optional agent profiles, Gemini/OpenAI BYO, consent and failure fallback, schema validation.
- **P4:** Local encryption hardening, confidential mode, backup/restore, accessibility/performance tests.

**Stop-the-line conditions:** AI content sent before consent, hardcoded secret, plaintext sensitive data at rest, auto-accepted hallucination, false free-credit marketing, broken 200% typography, or silently exportable private data.

# Extract, QualiCode and myHealth grouped-home UI specification

**Date:** 2026-11-03  
**Status:** bounded UI/navigation refactor for review. Keep HealthOS unchanged.

These three applications retain their own feature scopes, privacy policies and themes. This is a visual/interaction contract inspired by the merged EMR home, *not* a shared backend or an assertion that unfinished features have become functional.

## Shared interaction rules

- Keep an accessible page/context title, an honest 2–4-row grouped overview of available local information, and no more than four circular labelled shortcuts, followed by the existing full workflow sections.
- Use restrained 24–26 px rounded section containers, thin separators, outline icons, neutral page backgrounds and a theme-derived navigation selection rather than the old hard-coded red indicator.
- Maintain the established three or four bottom destinations, back navigation, authentication/lock state and narrow-screen scrolling. No placeholder links that imply an unfinished module is usable.
- Preserve all action handlers, data stores, permissions and exports; no storage schema or content migration in this PR.

## Per-product requirements

### Extract — blue

- Keep Capture / Records / Exports, the Settings route, locking and unlock flow.
- Capture overview displays **current-session** job count and verified/exportable job count. Provide circular Camera, Gallery and Enter Text actions calling their original handlers.
- Capture template and sensitivity controls, three synthetic samples, review decisions, and accepted-only export remain accessible below the shortcuts.
- The external AI and OCR capture limitations remain unchanged. No assertion that OCR is available offline merely because the capture screen can accept images.

### QualiCode — indigo

- Keep Projects / Data / Coding / Analysis, session Settings and existing project creation page.
- Project overview displays actual in-session project count. Provide one live New Project action and three clearly disabled actions for unavailable data, coding and analysis.
- Do not unlock transcript collection, AI coding, analysis exports or data vault capabilities; these require secure, durable source evidence and review trails.
- Project setup remains session-only, so the overview and notice must not claim durable local storage.

### myHealth — existing dual palettes

- Keep theme switching, active dependant profile context, personal record list, current record count, facility links, NHIS, tracking and consented sharing.
- Replace the 2×2 heavy hero cards with grouped rows and four circular shortcuts. Under delegated management, change Family to Share without leaking details.
- Preserve the existing three-item dependent mobile navigation and four-item self navigation; use the live palette rather than EMR crimson.
- No change to clinical alerts, record provenance, authorization boundaries, exchange, backup or storage.
- HealthOS is intentionally excluded from this PR because its existing workstations have already been accepted.

## Verification and release gate

CI must analyze and run each app's smoke tests and web build. Manually inspect 320, 390, 768 and 1280 logical px viewports, at 100% and 200% text. Verify screen-reader labels, user focus, no overflows, disabled-state semantics and all original routes. Report unrelated old test failures explicitly; do not delete tests to claim success. All changes remain independent of finance splitting, and a Cloudflare app hub deployment must pass the complete multi-app verification before publication.

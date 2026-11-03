# Wealth / SmartSusu independent app specification

**Date:** 2026-11-03  
**Status:** review branch; no production deployment implied

| Concern | Wealth | SmartSusu |
|---|---|---|
| Flutter source | `apps/wealth` | `apps/smartsusu` |
| Product | Pension and tax planning | Informal savings, goals and growth |
| Hub path | `/wealth/` | `/smartsusu/` |
| Theme | Blue `#2563EB` | Emerald `#059669` |
| Locked mode | `WealthMode.pension` | `WealthMode.susu` |
| PIN app ID | `gs-wealth` | `gs-smartsusu` |
| Default storage backend | `gs_wealth_pension` | `gs_wealth` (legacy continuity) |
| Key prefix | `wealth_pension` | `wealth` (legacy continuity) |
| Navigation | Planner, Growth, Goals, Support; Settings | Planner, Growth, Goals, Support; Settings |

The original `soos_wealth` Dart package remains the single source of truth
for calculation models, financial formulas and reusable route widgets.
SmartSusu is a real independent Flutter entrypoint built at its own path, not
a second tab on the Wealth website. The two apps must not silently change
modes; production entrypoints fix their mode at creation time. Unit tests
retain a legacy mixed-mode configuration only to regression-test the shared
calculator until migration is verified.

## Backward compatibility

The original mixed Wealth app started in SmartSusu mode and persisted a
hashed PIN plus yield/year assumptions in the `gs_wealth` local namespace,
using `wealth_*` keys. SmartSusu intentionally inherits this namespace,
so it can read prior local settings **on the same browser origin**. Wealth's
new pension entrypoint starts with a separate `gs_wealth_pension` namespace.
Goal arrays were in memory; no historical goal migration can be promised.
Verify exact browser-origin storage behaviour before promotion.

## Shared UI language

Use EMR's interaction pattern: neutral canvas, grouped rounded rows with
real numerical summaries, short headings, four circular labelled shortcuts,
rounded theme-aware mobile navigation. Wealth remains blue and SmartSusu
green. Do not copy EMR's crimson branding. Keep finance formulas, data
requirements, and existing Save Goal, Growth, frequency steppers and
consent-checked Seek Support route. Remove the mode switch from the two
actual apps; don't replace specialised calculator inputs with fake tiles.

## Safety and release

The values are **projections**, not balances or real deposits. Goals remain
session-only until independently verified durable persistence is built.
Support form requires name/contact and affirmative consent; it posts to the
existing backend and has optional WhatsApp sharing. Do not present the
recipient number in visible UI. No old MoMo dial/trustee cards.

The consolidated Cloudflare hub has **nine** apps after the split. Build and
test locally, verify each app's nav and PWA manifest/path/service-worker
scope, inspect desktop/mobile/2× text scaling, then publish only after user
acceptance. A PR merge is source-only; publishing all nine hub routes from
a single Pages deployment can update other apps, so check their integrity.

## Plan-first usability refinement (2026-11-03)

Both independent apps share four bottom destinations: **Home, Planner, Growth, Support**. The default Home shows an explicit start action, not sample balances. Planner owns a distinct input-first screen with stable text controllers; typing is not a completed calculation. On Save, a complete, validated plan updates the in-memory store once and Home shows the saved projection, including clear non-guarantee notices. Growth displays a simple contributions/interest/total summary and expandable yearly detail, with goals shown below if present. Goal creation and removal are under Settings, not a bottom tab; there must be no redundant shortcut icons for bottom tabs. Settings must keep the parent bottom navigation visible so users can return home without losing context. Wealth remains a blue pension/tax planner, SmartSusu a green three-step savings plan designed for users with varying literacy. Save does not mean funds are held or projections persist after closing the app.

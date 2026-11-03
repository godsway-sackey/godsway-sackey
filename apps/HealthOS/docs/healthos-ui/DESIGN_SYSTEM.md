<!-- HEALTHOS-DUAL-THEME-V1.1:START -->
> **MANDATORY v1.1 CORRECTION — dual theme precedence.** Preserve **both** the myHealth Orange theme and the **existing CHPS Teal** theme. The UI/form interaction design is shared but the **selected palette must control every colour-dependent widget**. The CHPS palette switch, its semantics and existing preference/default behaviour are protected. Do **not** remove Teal, hard-code Orange, invent Teal hex values, equate Teal with the legacy Sackey mode or overwrite theme controllers. The full requirements in `docs/healthos-ui/THEME_POLICY.md` **supersede contradictory v1.0 statements** (including “do not invent a second theme”, “sole canonical palette”, and “orange primary action” wording). Audit exact current themes before changing source. All clinical, security, reporting and accessibility invariants remain mandatory.
<!-- HEALTHOS-DUAL-THEME-V1.1:END -->

# HealthOS design system — myHealth appearance v1

## Visual intent

One recognisable, **clean and clinical** family across HealthOS. myHealth supplies the visual form language, but staff-facing apps remain information-dense where needed; visual consistency does not require bloated patient-facing screens in data-heavy workflows.

## Canonical Godsway tokens from supplied source

| Property | Value | Provenance |
|---|---|---|
| App background | `#F9FAFB` | `GSBrandExtension.godsway.background` |
| Surfaces/cards | `#FFFFFF` | `cardSolid` |
| Primary ink | `#111827` | `text`, `primary` |
| International orange | `#F4511E` | `accent` |
| Border | `#D1D5DB` | `border` |
| Muted text | source alpha `0xB3111827` | `muted` |
| Orange selection/focus background | source alpha `0x1FF4511E` | `accentGlow` |
| Utility blue | `#326B8C` | `utility`; not a new brand primary |
| Highlight gold | `#E09F3E` | `highlight`; semantic only |
| Heading/body font | `IBM Plex Sans` declared | Font not bundled in manifest |

Use text black/dark, white/light surfaces, and orange for emphasis. Do **not** indiscriminately colour health statuses orange. A warning, verified success, laboratory critical alert, and disabled state require distinct semantics with labels, icons and accessible contrast.

## Density, spacing and sizing

- Spacing: `4 / 8 / 12 / 16 / 20 / 24 / 32 / 40 / 48` logical px.
- Mobile screen horizontal content padding: 22. Tablet/desktop: maintain comfortable max-content width and structured grids; do not stretch form inputs across an enormous desktop viewport.
- Reference minimum interactive target 44; preferred 48; reference field height 52; primary CTA at least 56.
- Main typography from source: body medium 16, body large 18, label large 18, title medium 18, title large 22, headline medium 26, display 34/40; per-screen captions can be 12–14 when legible. Use fluid/responsive sizing rather than copying screenshot device pixels verbatim.
- **Corner-radius nuance:** global `cardRadius=4` and `buttonRadius=2`; diary intro panel uses 14, its save/cancel actions 12. This is an intentional screen-level pattern in source; standardise by component purpose, do not randomly vary radii.
- Border reference 1.2 for cards, 1.5 enabled input outlines, 2 focused borders. Use visible focus states and error states.

## Reference components

1. **App shell:** modest top bar, title, actions and safe-area-aware scaffold.
2. **Section header:** strong title, optional short subtitle and one clear secondary action.
3. **Card:** white surface, subtle grey border, low elevation, modest radius.
4. **Icon tile:** coloured small square/rounded surface with crisp icon, never a gratuitous hero block.
5. **Intro panel:** subtle light surface, orange icon on left, short helpful instruction text on right.
6. **Form field:** label *outside* input, concise hint, visible unit/requiredness, readable selection, status validation.
7. **Primary CTA:** orange, full-width on narrow mobile, white readable label; a separate less-prominent Cancel/Back where applicable.
8. **Pill/badge:** short truthful statuses (Draft, Saved locally, Submitted, Sync pending, Verified); never falsely show Connected.
9. **Empty state:** status, useful action and plain-language guidance.
10. **Confirmation and feedback:** inline validation, loading state, save/submit confirmation, actionable error/retry.

## Screen templates (not absolute page counts)

- **Entry/registration:** clear identity or encounter context; step headings; a single focused form; saved/pending feedback.
- **Dashboard:** identity and current facility/role; attention items; key task shortcuts; summary indicators; clear period context.
- **Clinical form:** service intro only if helpful; labelled controls; conditional sections; required fields; reusable repeat groups; draft/save/submit flows.
- **Record detail:** patient and encounter context; dated entries; verified history; actions appropriate to permissions.
- **Configuration:** grouped settings with explicit explanation of consequences; do not bury clinically important toggles.
- **Reports/registers:** retain original national/DHIMS2 arrangement, printable format and data semantics; apply branding only to non-form chrome.

## Honest adaptation rule

Do not force myHealth's four-tab bottom bar, simple patient check-in language, data-leasing switches, PIN registration or QR pairing functions onto the workforce apps. Harmonise **UI language and interaction**, not data policy or application purpose.

## Workstation home refinement (2026-11-03; scoped addendum)

The current home/workstation layout follows `../HEALTHOS_WORKSTATION_UI_SPEC.md`. For *dashboard and administration list containers only*, the accepted EMR-derived grouped surface uses a 26 logical px radius, 68 px minimum row height, 25 px outlined row icons, thin inset dividers, and 56 px circular quick-action wells. These are purpose-specific component dimensions, not an unapproved global replacement for form fields, clinical cards or printer templates.

Use `WorkstationGroup`, `WorkstationRow`, `WorkstationSectionTitle`, and `WorkstationQuickActions` rather than bespoke metric-card grids. Shared components must use the active HealthOS brand extension, **never fixed EMR crimson or a forced Orange/Teal accent**. Restrict these patterns to screens with real navigation targets and truthful source-derived values.

# HealthOS — Mandatory two-theme policy v1.1

**Authority and precedence:** This document *supersedes* any earlier v1.0 assertion that myHealth Orange/Godsway is the **only** HealthOS palette, that a second theme is forbidden, or that every primary action must be orange. It does not weaken any clinical safety, accessibility, privacy, permission, offline or reporting requirement.

## Supported themes (both first-class)

| Theme ID | Display name | Authority | Rules |
|---|---|---|---|
| `myhealth_orange` | **myHealth Orange** | Uploaded myHealth Flutter source | Orange accent `#F4511E` and other previously extracted tokens; shared myHealth form/interaction style |
| `chps_teal` | **CHPS Teal** | **Existing live CHPS app theme** | Preserve the *actual* palette, component-specific styling, and existing switching behaviour; exact colours must be read from project code |

**Never equate `chps_teal` with the old `sackey` palette** in the imported myHealth `healthos_ui` package: Sackey uses a different palette and is not evidence for CHPS Teal.

## Non-negotiable design invariants

1. There are **two accepted theme choices**, not competing UI systems. Use the same field sizing, form sections, labels, dropdown/search patterns, action hierarchy, cards, navigation, typography scale, touch targets, safe areas and accessibility rules in both themes. Theme-specific tokens may change colour, contrast and any existing intentional visual differences.
2. **Retain the existing palette/theme switch control** wherever already available, including its icon, placement, tooltip meaning, semantics, tap interaction and current states. Never hide/remove/disable it as part of migration. Avoid creating a second duplicate switch.
3. **Retain the current user-selected theme** during normal navigation, restart, app upgrades and offline use where existing persistence supports it. Preserve the existing default for new installs unless the owner explicitly requests a change. Do not silently reset stored values or storage keys.
4. Build theme-dependent visuals using the **active** `ThemeData`, `ColorScheme`, app brand extension and `ThemeController`. No hard-coded orange, teal, card foreground, highlighted border, button colour or selected-tab background inside common widgets unless strictly semantic (e.g., a medical alert requiring a separate colour).
5. Preserve the **full active theme definition** on switch: buttons, outlined input focus states, icon tiles, banners, chip selection, dialogs, navigation indicators, charts and selected states. Changing only `primary` is incomplete.
6. If the selected theme has no `HealthOSBrandExtension`, shared `healthos_ui` components must not implicitly paint themselves orange. Audit `BuildContext.healthOSBrand` fallback; either supply a matching extension when selecting the theme or adapt common widgets to read the live `ColorScheme`/theme without losing the existing style.
7. Do not transplant myHealth's patient auth, clinical data capture defaults, research-consent settings or sharing features into CHPS/Health Centre. Forms keep validated staff workflows, roles, offline data and GHS reporting.
8. Do not claim theme accessibility/contrast passes without actual checks. Check all normal, focused, hovered, invalid, disabled, pending, loading, selected and destructive states separately for **each** theme.
9. Teal values have **not** been provided to this package. Read `chps_app/lib/src/theme/gs_brand.dart`, `gs_brand_theme.dart`, `theme_controller.dart`, the app root `MaterialApp`, and the corresponding Health Centre files. Record exact tokens and current selection/persistence behaviour in the UI audit, citing file paths and symbols. No guessed hex values.
10. Keep the theme switch distinct from a user-facing **light/dark** appearance preference; do not accidentally conflate these separate concepts.

## Scope of adoption

- Both `chps_app` and `health_centre_app` must preserve the themes **if currently supported**; where one mode is absent, implement only after checking existing controllers and ensuring no regression to defaults or stored user settings.
- `myHealth` remains the visual/interaction reference and is **not required** to introduce the CHPS Teal switch by this policy.
- Future HealthOS apps should use these named tokens or their framework adapters while retaining any existing user preference until migration is approved.
- UI consistency is assessed across **both visual modes**, not by making every screenshot orange.

## Stop conditions

Stop and report before editing if the teal theme's concrete palette/source cannot be found, theme persistence contracts are unclear, both apps use incompatible theme IDs, the shared package forces a single palette, or the actual target theme is controlled by an external parent widget. Do not guess a replacement theme or delete the switch to complete the migration.

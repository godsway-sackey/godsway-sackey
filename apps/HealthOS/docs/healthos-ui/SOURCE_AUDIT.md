# Source audit — what was and was not verified

**Input:** uploaded myHealth `lib.zip`, `pubspec.yaml`, `pubspec.lock`, `docs(3).zip`, `test.zip`, `flutter_assets.zip`, plus 11 screenshots. Reviewed for design extraction; not built or run here.

| Source | Confirmed implementation details | Reuse guidance |
|---|---|---|
| `lib/src/theme/gs_brand.dart` | `GSBrandExtension.godsway` palette; alternative `sackey` palette; IBM Plex Sans names; base corner radii | Godsway only for HealthOS baseline; alternative mode is *not* intended as universal |
| `lib/src/theme/gs_spacing.dart` | Spacing 4,8,12,16,20,24,32,40,48; touch 44/48; field 52; button 56; phone padding 22 | Source-level design tokens |
| `lib/src/theme/gs_typography.dart` | Text styles from 14 to 40; declared IBM Plex Sans; several system fallbacks | Register actual font separately for exact parity |
| `lib/src/theme/gs_brand_theme.dart` | Material 3 `ThemeData`, input decoration, NavigationBar, Filled/Elevated/Outlined buttons, AppBar, Card | Theme baseline; screen-level styles override some defaults |
| `lib/src/presentation/widgets/myhealth_ui.dart` | SectionHeader, Card, IconTile, Pill, StatCard, ListRow, EmptyState, InfoBanner | Reusable primitive architecture, *not* clinical widgets |
| `lib/src/presentation/myhealth_diary_entry_screen.dart` | Conversational intro, full-width stacked labels/inputs, dropdowns, validation, save/cancel, follow-up guidance | Form-entry layout only; discard non-clinical defaults/interpretation |
| `lib/src/presentation/myhealth_auth_screen.dart` | Centred constrained registration card, icon, identity inputs, PIN and CTA | Layout/feedback patterns, not same auth policy |
| `lib/src/presentation/myhealth_home_screen.dart` | Four tabs (Home, Records, Services, More), responsive routing by tab, app header | Derive look, not fixed destinations or roles |
| `lib/src/presentation/myhealth_share_screen.dart` | Multi-section explicit selection/consent form, pairing status and history | Section hierarchy, not consent/exchange implementation |
| `lib/src/presentation/myhealth_home_dashboard.dart` | Summary cards, quick actions, patient ID header, care advisories | Dashboard visual hierarchy, with truthful system states |
| `pubspec.yaml` | Flutter and SDK, no `fonts:` or registered font assets in `flutter:` | IBM Plex Sans not confirmed to be bundled |

## Limits and discrepancies

- The myHealth source is the **design reference**, not authority over clinical field definitions, medical advice or health information exchange contracts.
- The earlier myHealth agent instructions and `agent_request.md` address other tasks and date back to older work. They were read for context but **are not binding on UI migration**.
- Uploaded source contains a `sackey` theme and source-derived blue/gold utility colours. These do not supersede the orange/dark/light baseline shown in screenshots.
- The check-in screen deliberately has prefilled BP values `120`/`80`; **do not copy these defaults into clinical recording**.
- Screenshots include browser/mobile states and potentially identifying data: they are **not bundled** in this package. Use synthetic data for golden screenshots.
- `flutter_assets.zip` holds generated Flutter assets; it is not a reliable source of original design fonts. No bundled IBM Plex Sans was found in supplied `pubspec.yaml`.
- No CHPS or Health Centre application source was provided here; assertions about their current structure, dependencies, bugs or specific module counts would be speculative.
- Flutter tools are not installed in this packaging runtime. Flutter analyze, tests, golden tests and emulator builds have **not** been run for the extracted library.

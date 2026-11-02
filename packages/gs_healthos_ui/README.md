# `healthos_ui` (Flutter)

Dependency-free beyond Flutter. Adapted from the **uploaded** myHealth code, with namespaced HealthOS components. No clinical logic, persistence, identity or networking is included.

Add by local path after placing this package under the **shared** `packages/healthos_ui` directory in your HealthOS repository. The relative path in each Flutter app's `pubspec.yaml` depends on its actual location:

```yaml
dependencies:
  healthos_ui:
    path: ../../packages/healthos_ui # EXAMPLE ONLY: verify relative path
```

Then import:

```dart
import 'package:healthos_ui/healthos_ui.dart';
```

Use `HealthOSTheme.godsway()` as the canonical app theme **only after assessing existing theme compatibility**; alternatively consume tokens/components incrementally and preserve existing app-specific functionality. Typical primitives: `HealthOSCard`, `HealthOSSectionHeader`, `HealthOSInfoBanner`, `HealthOSFormIntro`, `HealthOSFormBody`, `HealthOSFieldLabel`, `HealthOSFormActions`.

**Honesty about testing:** no Flutter SDK is available in the packaging environment; this standalone package has not been compiled here. Test with `flutter pub get`, `flutter analyze`, `flutter test`, and a platform build in your actual repo before adopting.

**Fonts:** the source declares IBM Plex Sans by name, but the uploaded `pubspec.yaml` does **not** register a bundled font. To obtain exact typography on all devices, separately obtain the correctly licensed font and configure it in consuming apps; no font binaries are included here.

**Brand mode:** the adapted source retains a legacy `sackey` theme for reference compatibility. Do **not** activate it in HealthOS apps without a documented design-system exception. The canonical screenshot style is `godsway`.

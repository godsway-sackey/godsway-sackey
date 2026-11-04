# HealthOS Architecture — one shared layer, app-owned clinical features

**Scope:** `apps/HealthOS` is a standalone Flutter application. The separate
`apps/emr` product is not part of this app and must not be changed as a side
effect of HealthOS work.

## Ownership rules

1. **`packages/`** holds functionality *genuinely reused by two or more apps*.
   It is not a dumping ground for HealthOS-only clinical code. Existing
   packages include:
   - `gs_brand`: application-independent palette, tokens, base `GsTheme`
   - `gs_ui`: reusable navigation, components, date utilities
   - `gs_admin`: reusable access/profile/user/settings UI, with app-owned
     persistence and authorization remaining authoritative
   - `gs_storage`: shared offline database/crypto/backup abstractions
   - `gs_mpi`: shared patient identity contract where appropriate
   - `gs_app_contracts`: repository-level app manifest/contracts
2. **`apps/HealthOS/lib/src/core/`** owns HealthOS clinical domain and local
   authoritative persistence, plus RBAC and data-protection enforcement.
   Do not create a second worker store, PIN store, or facility repository.
3. **`apps/HealthOS/lib/src/features/`** owns unique clinical screens and
   workflows, such as OPD, maternity, reports, finance and diagnostics. Add new
   clinical features here. A module is real when it has a functioning screen,
   service, tests and navigation; avoid empty `module.dart` promises.
4. **`apps/HealthOS/lib/src/theme/`** is the active app-specific design
   system (brand extension, theme builder, typography, spacing, persisted
   theme setting). Use the shared `gs_brand` utilities for genuinely shared
   tokens, but preserve HealthOS's existing green/teal `#0D9488` and layout.
5. **`apps/HealthOS/lib/src/shared/`** contains reusable UI/services needed
   only by *multiple HealthOS features*. A web/stub/native implementation trio
   is not duplication. Keep platform-specific print and file helpers when
   required for compilation.
6. **`apps/HealthOS/lib/src/modules/`** temporarily houses older clinical
   domain and UI implementations still depended upon by HealthOS screens or
   tests. Its real features and standard report/source form content remain
   intact. Migrate a module to `features/` only when all callers and tests
   are known.
7. **`apps/HealthOS/lib/gs_*.dart`** are public compatibility imports used by
   the current app and tests. They now export their real module libraries
   directly, with no duplicate inner `gs_*.dart` export layer. Do not delete
   the public entry points until every dependent import is migrated and tested.
8. The historical `src/modules/ui/src/theme/healthos_legacy_theme.dart`
   keeps old `HealthOSBrandExtension`, `HealthOSTheme`, spacing and
   typography APIs for existing FP/clinical widgets. Its former four-file
   theme tree has been consolidated into one file. **New screens must not
   import this legacy theme**; use the active `src/theme/` system. The legacy
   fallback accent is teal, not orange.

## Simple layout for future features

```text
apps/HealthOS/
  lib/
    main.dart
    gs_*.dart                   # existing public compatibility imports
    src/
      app.dart                  # one app shell; permission-aware routing
      core/
        data/                   # canonical clinical store/repositories
        domain/                 # HealthOS-specific patient/facility/worker
        security/               # RBAC and clinical safety
      theme/                    # active HealthOS theme only
      shared/
        services/               # app-wide print, file, etc.
        utils/
        widgets/
      features/
        <feature>/
          domain/
          data/
          presentation/
      modules/                  # existing/legacy module implementations
  test/
  tool/check_structure.py
```

Do not add a feature-specific layer just to fit this diagram; a small module
may need only `presentation/` and tests. The goal is *less code to maintain*,
not more abstraction.

## Security and commercial boundary

Local setup, facility identity and staff roles must be independent of any
online owner console, licence, cloud service or subscription. The choice
to keep current PWA functionality free is a **commercial policy**, not an
authorization to grant clinical roles, fabricate clinical capability, cross
facility data boundaries, or bypass encryption. Optional customisation,
native builds, on-premise/cloud/hybrid deployments and advertisements must
not be required for local use; advertising should never access patient data.

The unrelated `chore/free-pwas-retire-console-20261104` branch contains
separate commercial/console cleanup and must be reviewed independently before
merging. This structure branch does not implement or deploy that cleanup.

## Verification gate before merge

From the repository root:

```bash
python3 apps/HealthOS/tool/check_structure.py
cd apps/HealthOS
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build web --release --base-href /healthos/
```

Then manually exercise setup, PIN login, facility profile editing, staff
accounts, settings, all clinical module entry points, print/export/backup
and statutory registers on desktop/mobile widths.

**No clinical records or schemas were migrated in the structural cleanup.**
The static check is not a substitute for Flutter analysis and tests; no
claim of successful local build is made without those commands running.

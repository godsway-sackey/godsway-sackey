# EMR — register workspaces and summary analytics specification

**Updated:** 2026-11-03  
**Scope:** Generic configurable EMR preview, not an official register system, national platform, or certified clinical product.  
**Branch:** `ui/emr-register-workspaces-summary-reports-20261103`

## Navigation

Keep the four compact bottom destinations **Home, Patients, Registers, Sync**, and Settings in the top bar. The Registers tab opens a neutral three-row hub, not a three-tab mode switcher. Each row opens a separate full-screen route, retaining the EMR grouped-row and circular-shortcut design:

1. **Available Registers** (`available_registers_page.dart`): browse configured registers; filter by program and patient linkage; open a register's entries; enter data in the existing routed entry form. The save path calls `EmrStore.addEntry` and must enforce existing read-only and `allowedRoles` constraints.
2. **Register Studio** (`register_studio_page.dart`): create or edit register metadata and fields through `RegisterBuilderPage`. Restricted to `UserRole.admin` for mutations, including direct `EmrStore.addRegister`/`updateRegister`. Editing a schema is distinct from adding entries to it. This role check is a **prototype safeguard**, not proof of secure authentication.
3. **Summary Reports** (`summary_reports_page.dart`): compute generic counts directly from **currently available** nondeleted local entries. Filters: This month, Previous month, All available data. Show entry count, count of distinct linked patient identifiers, configured registers and program activity; view optional register-specific summary templates and CSV output. Reports are descriptive, **not statutory or clinically validated**.

The home dashboard may navigate directly to Available Registers (with program filter) and Summary Reports. The bottom Registers tab continues to open the three-row hub. Each child screen has its own title and a normal Back navigation affordance. Avoid modal export or data-entry forms.

## Summary computation

`services/summary_analytics.dart` holds pure report calculations: month boundaries `[start, end)`, excluding soft-deleted records; counts by program and register; distinct linked patient identifiers. Periods apply to register entries, not the number of registered patients and not the register definitions themselves. CSV output contains **aggregate counts only**, not raw patient identifiers.

The optional 9 preconfigured summary templates retain previous internal IDs/field keys for compatibility but are presented under neutral descriptive names. Their source is local register entry fields. No completeness, official field mapping, clinical validity or jurisdictional conformance claim may be made. Any future certified export is a **separate verified feature** requiring independent specification and sign-off.

## Country-neutral product policy

- Never describe EMR as operated, endorsed, certified or commissioned by Ghana Health Service, a government agency or another national regulator.
- Do not expose Ghana-only market selectors, Ghana-specific form names, NHIS-branded fields, CHPS facility defaults or GH₵-only currency assumptions in the EMR UI. Preserve old stored field IDs and serializers where migration/backward compatibility requires them.
- A country-specific clinical or interoperability alignment may be documented **only as an optional, independently verified mapping**; no claim of compliance or official status.
- The shared `GsPinAuthScreen` retains its regional mode for unrelated GS apps; EMR opts into neutral onboarding and disables optional telemetry. Do not change other apps' behavior when updating EMR.

## Important known gaps — release blockers

The present `EmrStore` holds patients, register definitions and entries in process memory; browser reloads can lose new data. Demo patients/entries are automatically seeded. Administrator PIN is stored as plaintext in web local storage. Settings allows changing the active role without authenticated role provenance. Remote sync is a prototype JSON exchange, not a secure clinical backend. Current demo reporting templates are not authoritative clinical indicators.

**Therefore do not use real patient data or deploy EMR as a production clinical service.** UI tests and a successful Flutter build do not clear these blockers. Before production: implement encrypted persistent records and migration; durable save/retry and backup/restore tests; credential hashing and authenticated role assignment; facility/tenant authorization; safe sync; privacy and security review; clinical validation of reports.

## Test and deployment gates

- `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build web --release`.
- Widget tests must cover all three separate destinations, Back behavior, Studio disabled for non-admin, the core navigation, text scaling, and period changes. Unit tests must verify month boundaries, soft deletes and no patient IDs in CSV.
- Manually inspect 320, 390, 768 and 1280 logical pixel viewports. Review screen-reader labels and keyboard traversal, and test fresh and returning sessions.
- Do not deploy to Cloudflare production or replace a known-good deployment without preservation/rollback information, verification and explicit release authorization. A synthetic-data **preview** may be built separately if it is conspicuously labelled and appropriately access-restricted. Do not use the public preview project to collect live patient records.
- Cloudflare's **current canonical app deployment** is the consolidated Pages hub `apps-godsway-sackey`, with EMR at the `/emr/` path (`scripts/deploy_gs_app_hub.py`). The older `gs-emr` project and `scripts/deploy_apps.py` are legacy and must not be assumed to be the current release target. Build and verify the hub with `bash scripts/build_gs_app_hub.sh`, then manually review before any `wrangler pages deploy dist-gs-apps --project-name apps-godsway-sackey --branch emr-review` synthetic-data preview. Do not run the canonical production deployment script without verifying security and all eight bundled apps.

## Change boundaries

EMR-only screens, analytics, seed/template strings, tests, EMR documentation and narrowly scoped shared authentication display options. HealthOS, Church, Store and their domain behavior are not to be changed. Keep all Git history, backups and rollback paths.

## 2026-11-03 — Register Studio field authoring and XLSForm type safety

- Field Label is the only user-facing identifier. The underlying field key (XLSForm `name`) is automatically generated from the label via `FieldKeyService` and de-duplicated across the register. Existing/imported keys remain immutable to avoid breaking historical entries and report mapping. Do not show the internal key in routine field authoring or the Studio list.
- Selection fields use **comma-separated option labels** in the editor (for example `Tablet, Phone, Paper`). Legacy serialized pipe-separated options continue to load. Blank options and duplicates are rejected; choices export to a companion `choices` sheet CSV with stable safe option tokens.
- The type picker includes the documented XLSForm survey, metadata, structural, select-from-file, geographic and media types, additional provider variants, plus `Other XLSForm type` for future type preservation. Type strings and external filenames survive JSON and survey CSV round trips. Unknown types must never be quietly interpreted as `text`.
- **Safe local input support** covers text, integer, decimal/legacy number, date, time, dateTime, single/multiple selections, boolean, acknowledgement, notes and integer percentage. Advanced types (for example GPS, media, repeat groups, rank, calculation, range, external dataset lookup and audit) are **schema-only** until proper capture and validation are implemented. The entry screen makes this explicit and disables saving when these types are present. Do not claim these advanced controls work in Flutter.
- XLSForm export is two separate copyable CSV tables: `survey` (includes a convenience inline `choices` column for this app) and `choices`. **This is not a complete XLSX form or a full XLSForm engine**; imports do not yet resolve external choice files, skip logic, appearances, full XPath expressions or group/repeat execution. Never claim that the CSV preview is validated for KoboToolbox, ODK or a specific regulator.
- Run `flutter analyze`, all EMR tests, web build and fresh route/viewport tests. Review existing data serialization before changing any legacy field type, key or options.

Reference documentation: <https://xlsform.org/en/> and <https://docs.getodk.org/form-question-types/>.

## 2026-11-03 — GS register date-only UI migration (Issue #19, first slice)

- Local register fields with `FieldType.date` now use `GsDateField`: a labelled **DD-MM-YYYY** text input plus a calendar picker; required and invalid dates are validated strictly, including leap years and invalid month ends.
- The **stored register value remains the canonical `YYYY-MM-DD` ISO calendar date string**, with no UTC offset or timezone conversion. A strict adapter converts known ISO schema defaults to visible DD-MM-YYYY, and recognized DD-MM-YYYY defaults to the canonical stored value. Unrecognized or malformed defaults are left visible and must be corrected before saving.
- Changes affect new entries in `RegisterEntryFormPage` only; existing register field keys, serialized entries, internal timestamps, report filters, schema/XLSForm field types, permissions and clinical record models are not migrated or rewritten.
- **Not yet migrated:** `FieldType.dateTime` (current free-text date/time must retain exact timestamp and timezone semantics until a dedicated tested adapter), `FieldType.time`, other register/report date displays, and date fields in other applications. Issue #19 stays open; do not claim universal DD-MM-YYYY completion.
- The EMR remains a synthetic-data preview only due to the unchanged storage, authentication, authorisation and safe-sync blockers above. No live data or Cloudflare deployment is permitted without the separate release gates.

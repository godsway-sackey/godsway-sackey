<!-- HEALTHOS-DUAL-THEME-V1.1:START -->
> **MANDATORY v1.1 CORRECTION — dual theme precedence.** Preserve **both** the myHealth Orange theme and the **existing CHPS Teal** theme. The UI/form interaction design is shared but the **selected palette must control every colour-dependent widget**. The CHPS palette switch, its semantics and existing preference/default behaviour are protected. Do **not** remove Teal, hard-code Orange, invent Teal hex values, equate Teal with the legacy Sackey mode or overwrite theme controllers. The full requirements in `docs/healthos-ui/THEME_POLICY.md` **supersede contradictory v1.0 statements** (including “do not invent a second theme”, “sole canonical palette”, and “orange primary action” wording). Audit exact current themes before changing source. All clinical, security, reporting and accessibility invariants remain mandatory.
<!-- HEALTHOS-DUAL-THEME-V1.1:END -->

# Mandatory per-app UI migration acceptance checklist

Keep a filled copy in the target app's PR or `UI_PARITY_REPORT.md`. For each item mark PASS/FAIL/NOT APPLICABLE with file/test/screenshot evidence. Do not change FAIL to PASS on verbal assumption.

## Source and architecture

- [ ] Repo/app branch, `git status`, root instructions and framework inspected.
- [ ] Baseline screenshots (synthetic data), screens and workflows mapped.
- [ ] Existing features, clinical forms/reports, role permissions and data contracts inventoried.
- [ ] Changes isolated to UI/theme and any essential tested adapters; no unrelated rewrites.
- [ ] No unapproved dependencies, platform changes, new backend endpoints or schema migrations.

## Fidelity to myHealth

- [ ] Godsway palette, IBM Plex Sans status/fallback and shared tokens applied consistently.
- [ ] App bar, headings, card borders, section spacing, icon treatment and surface hierarchy match reference patterns.
- [ ] External field labels, required/optional markers, units, hints, focus/validation, dropdown behaviour consistent.
- [ ] Full-width phone CTA and appropriate secondary action with loading/error/success states.
- [ ] Small/standard phone, tablet/wide viewport, 1.3x and 2x text scales checked.
- [ ] Keyboard open and dropdown with long clinical terms do not clip controls or hide CTA.
- [ ] Screen reader/keyboard semantics, focus, sufficient contrast and ≥44px targets checked.

## Functional integrity

- [ ] Existing patient, facility, encounter and role context unchanged and visible.
- [ ] Input type and stored coded values unchanged; no unintended default values.
- [ ] Field validation, conditional visibility, calculations and clinical decision support unchanged or separately authorised.
- [ ] Offline capture/drafts, save/reopen, sync state and conflict/error recovery tested with synthetic data.
- [ ] No duplicate record from double-save or retry; tests cover persistence.
- [ ] Existing referral/dispensing/lab/service/report workflow still operational as applicable.
- [ ] National forms and monthly reports retain field meaning, source linkage, metadata and correct print layout.
- [ ] No sensitive test data in screenshots, logs or repository.

## Verification

- [ ] `flutter analyze` and `flutter test` / JS lint/unit tests executed with documented status (if applicable).
- [ ] A relevant native or web build and device/browser interaction test completed.
- [ ] Before/after screenshots reviewed for representative screens and error/empty states.
- [ ] PR contains files changed, reasons, failing/blocked tests, rollback plan and unresolved items.
- [ ] UI owner and clinical/domain reviewer sign-off recorded for service-critical screens.

**Release gate:** No serious clinical/privacy/offline regression; no critical overflow or unusable forms; no unverified functional claims. If blocked, label the release **Not Ready** and preserve evidence.

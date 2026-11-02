# SoOS openExtract — Mobile Document Data Extraction (v1.0)

`openExtract` is an offline-first, privacy-respecting Flutter mobile application for capturing paper registers, clinical notes, and receipts, extracting structured data, and exporting verified datasets into CSV, JSON, and text formats.

> [!IMPORTANT]
> **Ephemeral Session Data**: In accordance with the repository's security gates, this mobile demo holds documents and extractions in ephemeral in-memory session memory. Sensitive data is never saved to the public photo gallery or unencrypted device storage.

---

## Key Features

1. **Strict 3-Tab Accessible Mobile Navigation**:
   - `Capture` (camera photo, gallery import, manual text entry, quick test samples)
   - `Records` (all extractions, review filters, detailed job inspector)
   - `Exports` (exportable verified datasets, RFC 4180 CSV with formula protection, structured JSON with full provenance, plain text, and disclosure audit logs)
   - `Settings` in the accessible top-right header action (never a bottom tab).

2. **Stage A / Stage B Architecture**:
   - **Stage A (On-Device OCR & Geometric Reconstruction)**:
     - Non-destructive image rotation (preserving raw original image bytes).
     - Row clustering by vertical geometry with column header mapping.
     - Key/value form reconstruction and multiline plain text capture.
     - Unclear markings preserved (`[?]`, `[Illegible]`, `[Missing]`).
   - **Stage B (AI Privacy Gate)**:
     - Fail-closed gate: remote AI is strictly **disabled by default**.
     - No bundled API keys or background network telemetry.
     - Free-tier cloud AI models that retain training data are strictly prohibited for medical and sensitive documents.

3. **Record-by-Record Interactive Verification**:
   - Compares raw Stage A text side-by-side with extracted fields.
   - Field editing bottom sheet with status toggles (`OK`, `Uncertain`, `Unreadable`, `Missing`).
   - Only **Accepted** records are emitted into export files; unreviewed or rejected records are safely excluded.

4. **Access Control & Administration**:
   - Initial 6-digit PIN setup with custom administrator username.
   - App lock and unlock keypad.
   - Shared `soos_admin` user and role management views with granular module permissions.

---

## Verification & Testing

Run all unit and widget tests:
```bash
cd apps/3_openextract
flutter analyze
flutter test
```

- `test/domain_test.dart`: 22 unit tests covering state machine transitions, template parsing, CSV formula defense (`=`, `+`, `-`, `@`, `\t`, `\r`), unreadable cell handling, and AI privacy policy gates.
- `test/app_smoke_test.dart`: End-to-end widget smoke test verifying PIN setup, 3-tab navigation, sample capture, row acceptance/rejection, CSV live preview and copy, settings screens, and lock/unlock cycle.

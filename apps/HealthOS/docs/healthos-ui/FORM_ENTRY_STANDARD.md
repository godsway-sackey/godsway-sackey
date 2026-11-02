# Form-entry contract — CHPS, Health Centre and other HealthOS apps

## Reference interaction from myHealth

1. Contextual app bar with back and short title.
2. Optional concise icon/instruction banner.
3. Left-aligned external label (required/optional visible) → 8px gap → full-width field.
4. Consistent 18px between field groups; context-aware unit/hint and keyboard.
5. Notes only where clinically or operationally relevant, not copied onto every form.
6. A primary **meaningful** action: Save Draft / Save Encounter / Submit Report, and a separate secondary action if cancellation is relevant.
7. Display saving/progress/validation states and confirmation; restore context when returning.

## Clinical implementation rules

- Must preserve type: date/time selector for date/time; codes/search for catalogued diagnosis, occupation, education, medicines, tests; numeric with unit and validation for measurements; enums with stable stored codes and separate display labels.
- No free-text substitute for an existing nationally standard register/code set merely to achieve a clean layout. Where a long list is used, searchable selection plus an optional authenticated free-text exception is preferable.
- Required/optional status comes from actual workflow and national form requirements, **never** from myHealth examples.
- Captures must retain encounter/patient/facility context, observer, event datetime, timezone if relevant, source, and audit provenance; preserve existing database contracts.
- Show measurement units, and support explicit unit conversion if the existing app already implements it; never silently infer units (e.g. glucose mmol/L vs mg/dL).
- First error should be surfaced near the field with accessible semantics; keep user entries and focus first error. Server-side validation remains in force.
- Never seed clinical readings from demonstration constants. Clear/new forms use blank default unless a medically reviewed, explicitly visible default is in scope.
- Support partial saves and restart/resume where required by offline work. Distinguish Saved locally, Queued for sync and Accepted by server.
- For lengthy forms use grouped sections/step progress, not one endless scroll; preserve source register headings and dependencies. Repeatable items must have clear Add/Remove and confirmation for destructive edits.
- Error states should offer recovery; network disruptions must not erase entered values. Every button should do something real.
- Keep at least 44x44 target size, all fields reachable by keyboard and screen reader; handle input keyboard occlusion and long translated labels.

## Pattern examples (not copy/paste medical advice)

- **BP:** explicit systolic and diastolic labels, mmHg, timestamp and recorder; do not prefill 120/80 on fresh patient intake.
- **Symptoms:** patient-reported note versus clinician assessment clearly separated; do not treat a self-report severity dropdown as a diagnosis.
- **ANC / CWC / TB / FP:** source encounter capture should derive registers and monthly reports without repeated re-entry; preserve metadata and official reporting arrangements.
- **Structured catalogue selectors:** display human-friendly search results with native codes retained; no massive unsearchable dropdown lists.

## Patient safety examples to verify on migrated screens

- No accidental patient switch; the active patient's identity is persistent and visible while editing.
- Save does not cause duplicate records on double-tap or retry.
- Required clinical data cannot be bypassed via UI; optional is not automatically filled with fabricated normal values.
- Dangerous destructive actions are confirmed and audit logged where required.
- Status messages make pending/offline/failed submissions unmistakable.

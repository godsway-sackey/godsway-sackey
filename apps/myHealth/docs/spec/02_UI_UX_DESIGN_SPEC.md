# 02. UI/UX and companion interaction parity specification

## 2.1 Visual contract
Use the previously supplied mobile companion prototype as a **behavioral/layout parity reference** except theme and product name. Preserve: high-contrast accessible sections, compact top header, readable labels, large tap cards, one question at a time, visible step count, contextual tips, explicit Previous/Next controls, pause/resume drafts, final confirmation, simple outcome trends, trial period diagram, optional expenses and read-aloud. Do **not** reproduce five global tabs, prototype demo participants/winners, low-security PIN or examples comparing unsupervised medicines/herbs. Existing myHealth palette/themes govern colors and icons; do not force the prototype's green palette.

## 2.2 Global frame
- Header: Home or back; title; active subject pill; header Icons for Ideas and appearance on **every primary screen**; preserve existing share/refresh where contextually valid (an always-visible share must still open a review, never transmit directly). Home additionally contains a visible Ideas launch tile.
- Global bottom: Home, Check-in, Discover, Records; max four; labels always visible; large icons, ≥48 dp interactive bounds; use platform safe areas. Do not place Theme/Ideas again in settings.
- Profile hub: seven numbered cards with icon, short title and single-line value/status; Security needs no extra long explanation. One screen per major card, with compact nested content.
- Header subject chooser: current person's name/role, switch confirmation, clear visual separation when proxying someone else.
- No page should depend on hard-coded demonstration metrics or labels from prototype.

## 2.3 Survey-style universal single-item form engine
Every monitoring/check-in and trial setup should run through a consistent **one logical item per screen** workflow, including cost/resource questions and consents when applicable:

1. Show **one question** in plain language, short subheading, example or help, expected unit, big input/select/choice control, optional note or info helper. A tightly related BP systolic/diastolic pair may be one logical measurement card only if user tests confirm accessibility; otherwise separate screens with one underlying pair context.
2. Top progress `Step 3 of 8`; Previous is always available except first step; Next enabled only if current required answer valid, otherwise inline message. "Skip" only for optional items. Display estimated remaining effort cautiously.
3. Draft autosave after each answer to profile-scoped encrypted local storage, with explicit Save for final aggregate. Back/forward never loses earlier answers. Changes to preceding choices deterministically recompute conditional steps without erasing previously entered values silently.
4. Each answer stores date/time, source/device and relevant context; outcome and intervention adherence are distinct events. No zeros/default clinical measurements, prechecked share permission or prefilled outcome "winners".
5. **Resource/cost step** appears when an activity may involve direct or indirect resource use; user can choose None, Enter expenses, Estimate, Not sure, Prefer not to say. Capturing zero is an explicit assertion. Screen may be skipped for non-applicable tasks, but not silently marked zero.
6. For actual safety concerns, show urgent advice immediately in the relevant step; a critical message is not deferred until submission.
7. Final **Review & Confirm** screen displays every answer including units, effective time, person, source, notes, expense/quantity and sharing state; **Edit** link per entry returns to corresponding question and back to review. Two-stage save: confirm primary data, then show verified local save ID/time/status. No transmission unless user separately authorises that transmission.
8. After save: summary card, graph entry, next task, Edit (creates versioned correction), Share (review grant), Done.

## 2.4 Question types and accessibility
Numeric measurements (big numeric pad, sign and decimal validation, unit selector); single and multiple choice; rating scales with labelled anchors; yes/no/unknown; date/time; free-text; symptoms body site; conditional questions; cost/quantity; consent comprehension and checkbox; caregiver authority; device import confirmation; camera/photo with intentional permission. Screen reader semantic names, dynamic type, high contrast, keyboard focus/error summary, undo and 44 pt iOS /48 dp Android practical targets. Make every control accessible to a person with limited digital literacy and on a narrow-screen handset. Provide localized Ghana cedi GHS and optional multilingual content later.

## 2.5 Survey flow examples
**Glucose example:** subject → measured glucose number → mg/dL or mmol/L → fasting/pre-meal/post-meal/random → measurement time → optional symptoms → notes → consumed strip/other costs (amount/quantity) → review/edit → confirm save → only if independently authorised, queue a facility summary.
**BP example:** subject → positioning/help → systolic → diastolic → pulse (optional) → arm/position/time → repeat set if chosen → symptoms → cost resources → review → save; safety overlays are immediate.
**Trial outcome example:** subject/plan → "Did you do today's routine?" (done/partially/missed) → actual time and location-context → measured outcome → notes/concurrent events → use of products/time/transport and costs → adverse events → final review → confirm.

## 2.6 Acceptance requirements for parity
Take before/after screenshots for exact reference-matched routes at 390x844, a small Android viewport and a tablet. Deliver reference-to-Flutter screenshot grid with numbered decisions for unavoidable differences; owner approval required. Screen parity includes reading order, spacing hierarchy, large buttons, minimal text, step transitions and visible outcomes, not just similar colors. Theme switching must not alter data or route. Working persistence must be demonstrated by fully exiting/restarting application and finding saved draft/final record.

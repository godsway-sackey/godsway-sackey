# 10. Design artefacts, screen map and acceptance contract

## 10.1 Wireframe artefacts
The `/design` directory contains editable vector **SVG wireframes** specifying layout and copy hierarchy, not screenshots of completed Flutter functionality: `WF01_HOME_PROFILE.svg`, `WF02_PROFILE_SETTINGS.svg`, `WF03_CHECKIN_SINGLE_STEP.svg`, `WF04_CHECKIN_COST_STEP.svg`, `WF05_REVIEW_EDIT_CONFIRM.svg`, `WF06_TRIAL_WIZARD.svg`, `WF07_TRIAL_RESULTS.svg`, `WF08_CONSENT_SHARE.svg`. Each intentionally uses neutral styling; apply the **existing myHealth themes** when implementing, not these wireframe colors.

## 10.2 Screen inventories and ownership
| Route target | Owner | Required visual acceptance |
|---|---|---|
| Existing Home | Product shell | Unchanged essential layout, Today widget, Ideas tile, active subject |
| Profile hub | Profile | Exactly seven numbered blocks, no Theme or Ideas entries |
| Data Management | Profile/data | Facility Linkage, Import, Export, Share, Backup, Restore, Sync, Access History |
| Daily Check-in setup | Monitoring | one-item-per-step selection, baselines, schedule, money, consent, preview/review |
| Today | Monitoring | displays only activated due items, none automatically measured |
| Observation capture | Universal survey engine | one value/context/notes/cost question per screen, Previous/Next |
| Check-in review | Universal survey engine | all answers, Edit any, Confirm & Save, honest local/sync status |
| Family setup | Family/identity | caregiver authorization, subject switching, verified facility matching only |
| Discovery intro/trial builder | Discover | education, goal, A/B, outcomes, washout/baseline, period lengths, activity costs, consent |
| Trial daily activity | Discover | did activity happen? actual time/location; separate outcome capture |
| Trial results | Statistics | observation count/uncertainty, costs, adverse events, phase diagram, method limitations |
| Share and consent | Data Management | purpose/recipient/subject/scope, deID preview, final confirmation, audit |
| Security | Vault | minimal controls, biometrics, passkeys/PIN, recovery; secure step-up on sensitive actions |
| Notification controls | Profile | reminders for monitor, intervention and outcome independently |

## 10.3 Copy rules
Friendly present tense, one active verb per control; action labels "Previous", "Next", "Review answers", "Edit", "Confirm & save", "Skip for now", "Save draft". Do not label an unsynced reading "sent". Present units next to input not only in help. Avoid phrases "normal blood sugar" when a value is not clinically reviewed; "Your reading was saved" is acceptable. Trial charts say "patterns observed during this plan" not "proven winner". The title on all screens is **myHealth**, never the retired companion name. Avoid research jargon on first-use screens; a tap reveals More about methods.

## 10.4 Layout and accessibility metrics
390x844 reference phone, 320x640 narrow, 768x1024 tablet; support 200% text scaling, VoiceOver/TalkBack focus, high contrast, ≥44pt/48dp tap targets, safe area and keyboard repositioning. No critical Save control hidden below the keyboard. Progress must be perceivable without color. Inline help and read-aloud optional. Avoid placing more than one cognitive task per screen, except genuinely indivisible metric pairs when justified in test. All intermediate answers retained after app force-close.

## 10.5 Visual parity test and owner sign-off
Coding agent must load provided prototype and record reference screenshots for: introduction, body baseline, guided tracking, journaling note, activity comparison plan, daily activity logging, trial result and simple chart. For each match, deliver side-by-side reference and Flutter output with exact viewport width; annotate accepted differences (theme and product name, security improvements, medically unsafe demo content removal). Owner approves visible UX, not just source commit. Real Flutter data flow and screen persistence demonstrated.

## 10.6 Interaction acceptance
- Only selected monitoring areas appear in Today; activated module never injects a fabricated measurement.
- All submissions proceed one logical question per screen; a user can Previous/Next, abandon/resume, skip optional, review every answer and Edit any value before a single final Confirm.
- An expense record is optional and separate but linkable; zero must be explicitly chosen; totals are consistent after revision.
- Personal versus dependent subject context and proxy permissions never leak.
- Consent capture occurs before activation of data processing; optional external sharing unchecked by default; share via final review only.
- Trial phase and observed outcomes share IDs with core monitoring and cost ledger; missing entries remain missing and adaptive analytics gated.
- At every key page screenshot, active person, privacy status and intended next action are understandable without reading architecture documents.

# SoOS Church — minimal application and UX specification

## Navigation: four destinations

| Bottom tab | Content |
|---|---|
| Home | Useful counts and quick actions |
| Attendance | Meeting selection, name checklist, history |
| People | Two internally selected subviews: Members and Visitors; visitor registration and follow-up permission |
| Finance | Basic income / expense cashbook and monthly net movement |

Settings is an always-visible, accessible **top-right action** from the app shell. Settings provides Church Profile, User Management, Data Portability, Appearance, and About. No fifth bottom item, even on tablet.

## SoOS accessibility baseline

- Bottom icon >=34dp, bottom label >=15sp, semi-bold, always shown.
- Minimum navbar height 92dp plus safe area, 56dp action rows, 48x48 minimum targets.
- Active nav `#B42318` red **plus** distinct underline and selected semantics. Background `#F4F7F5`; white important cards, teal primary actions. Contrast and interaction not conveyed only by color.
- Default body 17sp, form labels 17sp, screen titles 24sp, scalable layouts, large tick/radio controls.
- At narrow phone widths / 200% user font scaling, use multiline labels or alternate accessible 2x2 primary navigation layout, preserving four destinations and touch targets; never clip text.

## Operational MVP

- Members: required name; optional phone; stable synthetic ID. Allow edit later after authorization/persistence.
- Visitors: required name; follow-up permission can be Yes / No / Not asked and is not assumed; link visit to meeting where relevant; conversion to member later retains visitor source.
- Attendance: meeting required, deduplicated present marks keyed by `(meetingId, memberId)`; test multiple-tap behavior.
- Finance: basic positive income/expense entries with date/category/method; GHS integer pesewas; net movement is not bank balance; reversal-only corrections once persistent ledger exists.
- Settings: profile; real user management and encrypted backup/restore are mandatory for release, but explicitly unavailable in starter prototype.

## Branding tokens

Canonical source: `packages/soos_brand/tokens/soos.tokens.json`; generated targets: Flutter `SoosColors` and `site/tokens.css`. The official SoOS logo is **not** included; text SoOS is a stand-in until official artwork is supplied.

## Prototype vs production

This pack is a **developer starter**, not a launched app. The demo can add and count records **in one running session only**. Do not use actual church member or finance data in the demo. See `SECURITY_AND_RELEASE_GATES.md` before adding a persistent repository.

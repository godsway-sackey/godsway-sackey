# HealthOS dual-theme QA matrix — mandatory

Capture **before and after** screenshots using synthetic data at the same device sizes in **both** themes. These are required verification steps, not currently executed tests.

| Test | myHealth Orange | CHPS Teal |
|---|---|---|
| Initial appearance matches the user's existing selected theme | ☐ | ☐ |
| Theme switch control present, labelled and accessible | ☐ | ☐ |
| Switching changes the *entire* interface (not just the toolbar) | ☐ | ☐ |
| Switch Orange → Teal → Orange without stale-colour widgets | ☐ | ☐ |
| Navigate between dashboard, patient registration, records and Settings | ☐ | ☐ |
| Background, cards, chips, icons, borders, focus rings and input hints | ☐ | ☐ |
| Form validation/error state, dropdown overflow and keyboard open | ☐ | ☐ |
| Buttons, progress indicators, dialogs, disabled/loading states | ☐ | ☐ |
| Status indicators retain distinct warning/error/success semantics | ☐ | ☐ |
| Existing theme selection survives restart and offline operation if supported | ☐ | ☐ |
| New installation retains the prior default | ☐ | ☐ |
| 1.3x+ text scaling, contrast, screen reader, phone/tablet | ☐ | ☐ |
| Save/reopen actual clinical data and unchanged GHS reporting | ☐ | ☐ |

### Audit evidence

- Exact source colour tokens for Teal (with file and symbol): ______________________________
- Theme enum/IDs and switch callback location: ______________________________
- Preference storage key, load/save method and current default: ______________________________
- Shared UI package active palette resolution: ______________________________
- Before/after screenshot paths and test run output: ______________________________
- Failing checks and rollback decision: ______________________________

**Acceptance rule:** a screen cannot be marked migrated if it passes only in Orange. No agent may claim tests were run unless it executed them and recorded outcomes.

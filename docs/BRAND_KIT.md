# Society of Open Systems — SoOS brand implementation

The goal is recognizable SoOS visual continuity across website, Church and future apps using **Open Canvas**.

| Token | Value | Function |
|---|---|---|
| Canvas | `#F4F7F5` | Airy page background |
| Surface | `#FFFFFF` | Forms, critical information |
| Teal | `#14B8A6` | Primary brand/actions |
| Emerald | `#10B981` | Success and earning-positive states |
| Blue | `#2563EB` | Secondary informational actions |
| Navigation active RED | `#B42318` | Large accessible selected tab **only** (user navigation requirement) |
| Ink | `#24332F` | Dark text and inactive tabs |
| Muted | `#51625E` | Supporting text |

Roboto is the installed-system-friendly default for Flutter. Inter is an optional website fallback when available; never bundle unlicensed or unprovided font files. The starter uses plain **SoOS text** as a wordmark placeholder, not an asserted official brand logo. Each church can eventually provide its own official logo.

**Use design tokens** instead of hardcoding values on screens. Edit the canonical JSON and run `scripts/generate_tokens.py`; both Flutter and website use generated values. The red tab state has an additional underline and selected semantics; colored state alone is not sufficient.

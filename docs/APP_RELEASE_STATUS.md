# Application Release Status (2026-11-01)

This repository tracks the independent software portfolio published by **Godsway Sackey**:

| App | Target Domain | Location | Status | Current Milestone | Next Acceptance Gate | Status & Roadmap |
|---|---|---|---|---|---|---|
| **Church** | `church.godsway-sackey.org` | `apps/church` | Working prototype | Operational foundation | Persistent encrypted SQLite/IndexedDB & audit hash-chain | [Status](file:///Users/gee/Projects/godsway-sackey/apps/church/CURRENT_STATUS.md) • [Roadmap](file:///Users/gee/Projects/godsway-sackey/apps/church/ROADMAP.md) |
| **Store** | `store.godsway-sackey.org` | `apps/store` | Working prototype | Operational foundation | Persistent database, ESC/POS thermal printing & camera barcode scanner | [Status](file:///Users/gee/Projects/godsway-sackey/apps/store/CURRENT_STATUS.md) • [Roadmap](file:///Users/gee/Projects/godsway-sackey/apps/store/ROADMAP.md) |
| **QualiCode** | `qualicode.godsway-sackey.org` | `apps/qualicode` | Prototype shell | Architectural foundation | Encrypted transcript storage, interactive text coding & codebook tree | [Status](file:///Users/gee/Projects/godsway-sackey/apps/qualicode/CURRENT_STATUS.md) • [Roadmap](file:///Users/gee/Projects/godsway-sackey/apps/qualicode/ROADMAP.md) |
| **Extract** | `extract.godsway-sackey.org` | `apps/extract` | Working prototype | Operational foundation | On-device embedded OCR engine & visual bounding-box overlay | [Status](file:///Users/gee/Projects/godsway-sackey/apps/extract/CURRENT_STATUS.md) • [Roadmap](file:///Users/gee/Projects/godsway-sackey/apps/extract/ROADMAP.md) |
| **EMR** | `emr.godsway-sackey.org` | `apps/emr` | Working prototype | Operational foundation | Persistent encrypted clinical database & dispensary stock linking | [Status](file:///Users/gee/Projects/godsway-sackey/apps/emr/CURRENT_STATUS.md) • [Roadmap](file:///Users/gee/Projects/godsway-sackey/apps/emr/ROADMAP.md) |
| **Wealth** | `wealth.godsway-sackey.org` | `apps/wealth` | Working prototype | Operational foundation | Persistent goals vault, direct USSD dial intent & MoMo deposit log | [Status](file:///Users/gee/Projects/godsway-sackey/apps/wealth/CURRENT_STATUS.md) • [Roadmap](file:///Users/gee/Projects/godsway-sackey/apps/wealth/ROADMAP.md) |

---

## Testing Current Application Source

```bash
cd /Users/gee/Projects/godsway-sackey
git pull --ff-only origin feat/portfolio-rebrand

# Test preview any individual application:
bash scripts/preview_app.sh church
# bash scripts/preview_app.sh store
# bash scripts/preview_app.sh emr
# bash scripts/preview_app.sh wealth
```

The script executes `flutter analyze`, `flutter test`, and a release web build, then serves locally at `http://127.0.0.1:8080`.

---

## Architectural Principles

1. **Independent Applications**: Each application functions autonomously without a mandatory central ecosystem login portal, wallet, or speculative tokens.
2. **Local Privacy & Sovereignty**: All application records (congregations, sales, transcripts, extracted paper records, medical encounters, and savings goals) remain local to the user's hardware.
3. **Integer Currency Discipline**: All financial computations are conducted in integer minor units (pesewas) to guarantee zero floating-point accumulation errors.
4. **Accessible Design Rules (`AGENTS.md`)**:
   - Strictly 2–4 bottom navigation destinations per phone app (`SoosBottomNav`).
   - Settings is an accessible top-bar header action, never a fifth bottom tab.
   - 34sp icons, >=15sp permanently visible labels, >=92sp bar height, >=56sp touch targets.
   - Active high-contrast `#B42318` red indicator with separate shape/underline semantics.
   - Responsive at 200% text scale on narrow mobile devices without layout overflow.
   - Screen 2 PIN setup with mandatory Ghana pilot terms agreement checkbox (`Key('terms_agreement_checkbox')`).

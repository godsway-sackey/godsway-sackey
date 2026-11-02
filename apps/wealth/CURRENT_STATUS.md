# Wealth App — Current Status

**Application:** Wealth (Informal Susu Wealth Builder & Pension Tax Planner)  
**Target Domain:** `wealth.godsway-sackey.org`  
**Location:** `apps/wealth`  
**Current Milestone:** Working Prototype / Operational Foundation  
**Last Updated:** November 2026  

---

## 1. Executive Summary

Wealth is a dual-mode financial resilience and retirement planning engine tailored specifically to the Ghanaian economic context. It unites informal micro-savings (daily market susu, artisan savings, disciplined capital accumulation) with formal tax-incentivized retirement planning (National Pensions Regulatory Authority [NPRA] 3-Tier framework, GRA progressive PAYE income tax brackets, Tier 3 voluntary tax shields).

The application operates in memory via `WealthStore`, pre-seeded with sample wealth goals, responsive financial calculators, trustee integration logic, and privacy-respecting lead generation workflows.

---

## 2. Feature Completeness Audit

| Feature Area | Implementation Status | Completeness | Details |
|---|---|---|---|
| **Authentication & Gate** | Complete | 100% | Screen 2 6-digit PIN keypad layout, Ghana terms agreement checkbox (`terms_agreement_checkbox`), local lead & usage telemetry consent. |
| **Navigation & Layout** | Complete | 100% | Exactly 4 bottom tabs (`Growth`, `Goals`, `Planner`, `Advisors`) via `SoosBottomNav` (>=92sp height, >=34sp icons, >=15sp text, active high-contrast `#B42318` marker). Settings accessible as top-bar header action. Fully responsive at 200% text scaling. |
| **Dual Mode Switcher** | Complete | 100% | Smooth top-bar mode selector switching seamlessly between **Susu Wealth Builder** and **Pension Tax Planner** with dedicated color accents and UI themes. |
| **Susu Wealth Builder** | Complete / Operational | 95% | Faithfully renders the informal sector design from `informal_sector_wealth_builder.html`; goals selection (Business Expansion, Children's Education, Land/Building, Emergency Fund); daily/weekly/monthly frequency; deposit calculation in integer pesewas; compound interest forecasting; capital vs interest visual breakdown. |
| **Pension Tax Planner** | Complete / Operational | 95% | Faithfully renders the pension engine from `personal_pension_tax_planner.html`; 3-step structured wizard; 2026 GRA progressive PAYE tax brackets; Tier 3 voluntary contribution tax shield calculation (up to 16.5% tax-free cap); immediate monthly tax cut computation; retirement nest egg forecast at age 60. |
| **Enrolled Trustee Card** | Complete / Operational | 95% | Dynamic MoMo Quick Dial card (`*714*333#`) appears only when a user selects an enrolled trustee company in Settings; company contacts hidden from public view to protect direct advisor commission pipelines. |
| **Lead Generation & Consent** | Complete / Operational | 90% | In-app confidential advisor connection request; records lead inquiries locally and emits non-blocking backend telemetry to `identity-api` migration table for follow-up. |
| **Saved Goals Workspace** | Operational Foundation | 85% | Create, view, and manage custom wealth goals with progress tracking and timeline indicators. |
| **MoMo USSD & Payment Execution** | Mocked / Display | 40% | Displays USSD dial code and copy button, but lacks automated platform `tel:*714*333%23` intent launch or direct Mobile Money gateway checkout. |
| **Offline Persistence** | Prototype Limitation | 30% | Operates in-memory via `WealthStore`. Saved goals and selected trustee company reset on page reload unless exported. |

---

## 3. Known Limitations & Technical Debt

1. **In-Memory Store (`WealthStore`)**: Custom goals and trustee enrollment state are not yet saved to local IndexedDB/SQLite storage.
2. **Payment Execution**: The MoMo Quick Dial card shows `*714*333#` with a copy button, but does not yet trigger direct mobile phone dialer intents or process in-app GhQR payment confirmations.
3. **Inflation Adjustment**: Projections show nominal cedi growth; users cannot currently toggle an inflation-adjusted purchasing power view based on Bank of Ghana CPI data.
4. **Trustee Statements**: Does not yet connect to live trustee APIs (Axis, Enterprise, Petra, Databank) to fetch verified account balances.

---

## 4. Verification & Testing

- Automated tests in `test/calculator_test.dart`, `test/wealth_store_test.dart`, and `test/app_smoke_test.dart` pass 13/13 test cases.
- Validates GRA progressive tax calculations, Tier 3 tax deductions, compound interest math, dynamic MoMo dial card visibility, and 200% text scale navigation.
- Repository structure conforms to `scripts/verify_structure.py`.


# Wealth App — Roadmap to Full Completion

**Application:** Wealth (Informal Susu Wealth Builder & Pension Tax Planner)  
**Target Domain:** `wealth.godsway-sackey.org`  
**Location:** `apps/wealth`  
**Target Maturity:** Production-Grade Ghanaian Wealth & Pension Planning Engine  

---

## 1. Vision & Strategic Direction

Establish Wealth as Ghana's definitive financial empowerment app across both the informal and formal economies. For market traders, artisans, and transport operators, it will provide disciplined daily micro-savings tracking with direct Mobile Money execution. For salaried professionals, civil servants, and self-employed consultants, it will optimize legal tax reduction under the GRA tax code and build multi-generational retirement wealth through certified NPRA trustees.

---

## 2. Phased Development Plan

```mermaid
flowchart LR
    P1["Phase 1: Persistent Offline Vault & Intent Dialing"] --> P2["Phase 2: GhQR & Direct MoMo Deposit Flow"]
    P2 --> P3["Phase 3: Inflation & Real Purchasing Power Modeling"]
    P3 --> P4["Phase 4: Verified Trustee API Connectors & Statements"]
```

### Phase 1: Persistent Offline Vault & Intent Dialing (High Priority)
- **Persistent Local Database**:
  - Replace in-memory `WealthStore` with SQLite/IndexedDB encrypted with the user's PIN.
  - Automatically persist customized goals, contribution schedules, and selected trustee schemes.
- **Native Phone Intent Dialing**:
  - Tapping the MoMo Quick Dial card directly triggers the device phone dialer with `tel:*714*333%23` on Android and iOS, removing the friction of manual dialing or pasting.
- **Daily / Weekly Susu Drop Reminder**:
  - Local device notifications prompting the user to complete their daily susu drop at their chosen market hour (e.g. 5:00 PM close of trade).

### Phase 2: Direct GhQR & Mobile Money Deposit Logging
- **Integrated Deposit Logbook**:
  - Manual entry and SMS receipt parser for completed Mobile Money transfers to log confirmed deposits.
  - Interactive calendar showing completed deposit streaks ("30-Day Susu Streak").
- **Ghana Interbank Payment (GhQR) Generation**:
  - Generate standard GhQR merchant barcodes for participating trustees, allowing instant scanning and payment from any Ghanaian banking or MoMo app.

### Phase 3: Inflation Adjustment & Multi-Goal Scenarios
- **Real Purchasing Power Calculator**:
  - Toggle between "Nominal Value" (future cedis) and "Purchasing Power in Today's Money" using historical 5-year Bank of Ghana inflation averages (e.g. 15–20%).
  - Illustrates the tangible purchasing power of the retirement fund (e.g. "Equivalent to buying 2 three-bedroom houses in today's prices").
- **Scenario Comparison Tool**:
  - Side-by-side comparison: "What if I increase my daily drop by GH₵ 5.00?" or "What if I retire at age 55 vs 60?".

### Phase 4: Verified Trustee API Connectors & Client Portfolios
- **Secure Trustee API Integration**:
  - Partner with certified corporate trustees (Axis Pension Trust, Enterprise Trustees, Petra Trust, Databank) to support read-only statement balance retrieval via OAuth2/REST APIs.
- **Advisor Referral Management Portal**:
  - Backend console integration (`gs-console`) to view qualified client advisory inquiries, manage consultant follow-ups, and track commission disbursements lawfully under NPRA regulations.


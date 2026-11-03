# SmartSusu agent instructions

- SmartSusu is **not** a Wealth mode toggle; its own Flutter entrypoint and PWA
  path must remain `apps/smartsusu` and `/smartsusu/`.
- It uses the existing Susu calculators and UI from `soos_wealth` via a
  path dependency, with `WealthMode.susu` locked. Wealth separately locks
  `WealthMode.pension`. Do not duplicate or diverge financial formula logic.
- Keep SmartSusu's emerald visual theme; use neutral grouped cards, circular
  shortcuts, understated headings and compact labelled mobile navigation.
- Preserve daily/weekly/monthly contributions, direct numeric editing and
  steppers, illustrative return disclosures, consent-gated Seek Support and
  WhatsApp action. No MoMo quick-dial/trustee enrolment cards.
- User information and settings must be isolated from Wealth. Preserve
  SmartSusu's original local namespace for backwards compatibility; never
  silently migrate or overwrite records.
- Do not claim actual investment, guaranteed interest or stored funds.
  The local goals implementation remains prototype-only. Follow root
  `AGENTS.md` and `docs/GS_PORTFOLIO_WORKSTATION_UI_STANDARD.md`.

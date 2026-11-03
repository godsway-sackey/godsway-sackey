# Wealth — pension planner roadmap

**Updated:** 2026-11-03

Wealth is separate from SmartSusu. Keep its blue theme, distinct PIN and
local storage, and no mode switch. The Wealth app is a pension/tax *calculator
and planning preview*, not a savings account or an investment provider.

1. **Independent PWA and UX:** Deploy Wealth at `/wealth/` with grouped
   planner, growth, goals and support pages. Validate 320/390/768/1280 px,
   keyboard navigation, text scaling and a safe sign-in/reset flow.
2. **Financial review:** Verify current income-tax and pension assumptions
   against dated authoritative sources; disclose that forecast returns are
   illustrative and may change. Do not advertise tax relief as guaranteed.
3. **Goal durability:** Add encrypted local persistence and tested recovery
   for planning scenarios; keep pensions and SmartSusu in separate namespaces
   and avoid migration that silently loses old assumptions.
4. **Responsible services:** Provide explicit consent and clear fulfilment
   status for support requests. No actual pension account custody or transfer
   implied. Financial product integrations require separate verification.
5. **Release:** Test the nine-app hub without altering HealthOS or client
   sites; deploy only after local review and successful relevant CI.

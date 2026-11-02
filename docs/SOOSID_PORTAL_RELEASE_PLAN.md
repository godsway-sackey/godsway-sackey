# SoOSID portal-first release and independent OPC model

## Decision (29 October 2026)
OPC is one independent SoOS unit. **1 OPC = 1 OPC**, regardless of user country or device location. There is **no peg, exchange-rate mapping, nominal equality, automatic currency conversion, fiat redemption promise or country-specific denomination**. Remove the former GHS/USD/EUR parity proposal from implementation plans, contracts and product copy. The label OPC must not be used as a disguised local-currency amount.

## Delivery order
1. Complete verified SoOSID sign-in and self-service onboarding with a chosen standards-based OIDC provider: registered redirect URIs, PKCE, nonce, issuer/audience/signature validation, secure device token storage, protected account linkage, logout and recovery. No local PIN as identity proof; fail closed when unconfigured.
2. Connect the existing SoOSID Flutter idea-request and publisher forms to authenticated, user-scoped, audited backend endpoints. Show pending/received/review status and receipts; never label clipboard drafts as submissions. Keep the public landing-page idea entry as an alternate route to the same moderated intake.
3. Implement publisher registration/verification and operator-controlled draft -> review -> approve/reject -> publish/revoke lifecycle, verified artifacts, signed manifests, versioned metadata, supported-platform links, permissions, audit history and abuse controls.
4. Wire Arena Explore to published-app API; retain offline catalogue snapshots and independently operational, offline-first domain applications. Validate native installs and upgrade/rollback per app. Preserve the 4-tab Arena rule with Settings in the header.
5. Implement an **OPC-only** server-authoritative double-entry ledger and disabled-by-default wallet integration for sandbox testing. Balances are derived from reconciled entries; use bounded integer precision, idempotency, immutable posting, compensating reversals, strict authorisation, rate limiting, audit trails and transaction tests. Never accept client-provided balances or show simulated funds as genuine holdings.
6. Gate real issuance, financial transfers, purchase settlement, conversion or redemption until a separate legal/regulatory, security and operational release decision. Direct barter remains available without an OPC wallet.

## OPC design invariants
- Code and storage use `OPC` as a single unit identifier, never a country-specific currency code or FX rate.
- Unit precision must be defined once in the ledger contract; integer subunits are only internal OPC precision, not fiat cents or pesewas.
- Country/locale may change language, formatting and applicable eligibility checks, **never** the number or value of OPC units in an account.
- A country change must not generate a balance adjustment, repricing or ledger event.
- Impact Points, session/game XP and OPC are distinct, never implicitly convertible.
- Balance transfers and monetary uses remain off until approved; local/sandbox test numbers must be clearly marked and cannot reach production accounts.
- Every wallet operation is tied to a verified SoOSID principal and a server-authorised account; domain-app permissions remain separated.

## Release gates
- Verified sign-up -> login -> SoOSID user -> submit idea -> owner review -> status visible to original user, with proper denied/replayed/expired session tests.
- Publisher onboarding -> reviewed signed release -> published Explore entry -> verified downloadable package -> revoke/update and catalogue refresh.
- No application displayed as usable until a working build and offline core workflow are validated on its target platform.
- OPC tests prove balanced postings, concurrency/idempotency, no overdraft as policy requires, reversal audit, access isolation and invariance under locale/country changes.
- Explicitly document unconfigured services, failed checks and deployment status. No production release is implied by passing local tests.

## Legal review
An independent unit is not automatically exempt from financial regulation. Before live monetary functions, review the intended token/wallet and customer-funds model against applicable law and regulator guidance, including the Bank of Ghana where applicable:
https://www.bog.gov.gh/virtual-assets/
https://www.bog.gov.gh/fintech-innovation/licence-categories/

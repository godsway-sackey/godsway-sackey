# SoOS backend service boundaries (design only)

Proposed modules: identity, organisations/authorisation, community,
exchange/barter, contributions, app registry, and openCoins wallet.
Start with clearly separated modules rather than deploying unnecessary
microservices. Current source/deployment arrangements must be audited before
any implementation or endpoint is created.

The wallet is a separate financial authority and is NOT live. Synthetic testing
only, until the required approvals, controls, security review and operations
readiness are in place. Do not treat local balances as settled value.

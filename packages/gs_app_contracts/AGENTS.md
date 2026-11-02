# SoOS app-contracts addendum

The root `AGENTS.md` and `docs/ecosystem-v2.1/AGENTS.md` are mandatory.

- This package defines versioned, public metadata contracts; it does not
  authenticate users, authorize data access, verify publishers, or process
  payments.
- Keep private data out of all manifest types. Unknown fields must be rejected
  unless a documented schema-version migration explicitly permits them.
- Wallet permissions are deny-by-default. A schema vocabulary is not release
  authorization for OC, settlement, or payments.
- Preserve backward compatibility through an explicit schema version and tests.

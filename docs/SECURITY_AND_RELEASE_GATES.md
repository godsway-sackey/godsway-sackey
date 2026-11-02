# Production readiness gates — SoOS Church

This source starter intentionally has **no persistent storage, authentication, backups, imports, or sync**. Data entered disappears on restart. These controls must be built before use with actual church information.

1. **Data model + migrations:** versioned relational schema, unique `(meeting_id, person_id)` attendance, explicit visiting history, immutable ledger reversal links; no mutable member IDs; unit/integration tests.
2. **Device storage:** encrypted at rest, vetted maintained library, platform keystore/keychain-backed keys, backups handling, device loss and account recovery design. Verify it rather than describing standard SQLite as encrypted.
3. **User management:** initial administrator enrollment, per-user verified login, password KDF, retry limits and secure reset, role management, tested service-level authorization and audit records.
4. **Finance:** authorized posting, category/method validation, integer pesewas, append-only ledger or reconciled corrections, role-safe summaries/exports.
5. **Privacy:** documented data controller responsibilities, follow-up consent, retention and minimization, on-screen privacy notices, access and deletion processes.
6. **Portability:** encrypted signed/versioned full backup, schema validation, preflight/rollback restore, authorized scoped CSV exports, preview/field mapping/duplicate detection on imports, user confirmation and audit.
7. **Device sync (future only):** only after backend, tenant isolation, identity, conflict resolution, encrypted transport and correct authorization tests exist.
8. **Quality:** screen-reader + 200% scale tests, release build on low-memory Android devices, threat model, permission tests, migration/backup round trips, manual acceptance.

Do not label the app production ready until every applicable gate has verified test evidence.

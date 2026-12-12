# Recovery Protocol

1. Stop and preserve interrupted run artifacts.
2. Hash database, WAL, SHM, intent, receipt, and projections.
3. Do not run production apply or restore as a diagnostic.
4. Create a disposable database clone.
5. Verify SQLite integrity on the clone.
6. Reconcile intent with ledger state and event history.
7. Validate projection manifests and every file hash.
8. Reconstruct a missing receipt only when evidence supports it.
9. Verify idempotence on the disposable clone.
10. Preserve the original crash artifacts.
11. Obtain explicit authorization before production recovery.

A `PREPARED_NOT_COMMITTED` intent is not proof that a transaction did or
did not commit.

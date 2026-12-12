# Validation Matrix

| Area | Required evidence |
|---|---|
| Indexer | Source hash, run inventory, JSONL parse |
| Provenance | Ledger/source reconciliation |
| Projection | Active/all/none manifests and file hashes |
| Rollback | Original record multiset equals full projection |
| Duplicates | Multiplicity preserved |
| Sampling | Random original records match projection |
| Apply/restore | Disposable database clone only |
| Crash handling | Injected failure on disposable clone |
| Recovery | Receipt/report reconciliation and idempotence |
| Read-only status | No DB or sidecar changes on disposable clone |
| Atomic write | File and directory fsync tests |
| Production safety | Before/after source and DB hashes unchanged |

Never accept counts or manifest hashes as a substitute for record-level
rollback equivalence.

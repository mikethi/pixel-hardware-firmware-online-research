# Provenance and Retraction

Production manager: `$HOME/pixel-tensor-retraction-v2.py`

Candidate:
`$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py`

Database:
`$HOME/pixel-tensor-online-index/retraction-v2.sqlite3`

Workspace:
`$HOME/pixel-tensor-online-index/retraction-v2`

The v2 manager supports `plan`, `status`, `apply`, and `restore`.

The historical `$HOME/pixel-tensor-record-delta.py` is unsafe for production
retraction and must remain historical evidence only.

Original JSONL is immutable evidence. Retraction and restoration operate on
ledger state and derived projections.

Production mutations require exact-run-path confirmation and a separate
authorization. Validation must use disposable copies.

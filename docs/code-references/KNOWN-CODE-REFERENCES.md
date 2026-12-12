# Known Code References

## Indexer
Path: `$HOME/pixel-tensor-full-index.sh`
Known function: `scan_local_file`
Known behavior to inspect: `tarfile.is_tarfile(path)` during local-file scan.

## Retraction v2 production manager
Path: `$HOME/pixel-tensor-retraction-v2.py`
Known functions:
- `connect`
- `atomic_write`
- `write_projection`
- `command_status`
- `command_apply`
- `command_restore`
- `write_report`

## Hardened candidate
Path:
`$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py`

Candidate functions changed:
- `connect(db_path, read_only=False)`
- `command_status`
- `atomic_write`

Candidate SHA256:
`16229e605e616bd43343cb7d114eba4e66f30eb9b93563946b4ca5d7edd595df`

## Historical manager
Path: `$HOME/pixel-tensor-record-delta.py`
Historical evidence only. Do not use for production retraction.

Exact line numbers must be regenerated from the actual installed source.
Do not invent line numbers or assume functions have remained unchanged.

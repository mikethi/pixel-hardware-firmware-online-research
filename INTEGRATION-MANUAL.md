# Pixel / Tensor Engineering Platform
## Comprehensive Operations and Future-Project Integration Manual

## Purpose

This platform brings together the evidence indexer, provenance ledger,
retraction manager, validation tools, recovery workflows, firmware research,
and repository operations developed during the Pixel/Tensor workstream.

It is designed to be reusable in future projects without forcing those
projects to adopt this exact directory structure or database.

## Platform entry point

`bin/pixel-tensor`

The entry point is an interactive Bash menu. Each menu operation is a
separate action and should be independently auditable.

## Registered external tools and data

| Component | Registered location |
|---|---|
| Full indexer | `$HOME/pixel-tensor-full-index.sh` |
| Evidence root | `$HOME/pixel-tensor-online-index` |
| Retraction manager | `$HOME/pixel-tensor-retraction-v2.py` |
| Hardened candidate | `$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py` |
| Retraction database | `$HOME/pixel-tensor-online-index/retraction-v2.sqlite3` |
| Projection workspace | `$HOME/pixel-tensor-online-index/retraction-v2` |
| Historical manager | `$HOME/pixel-tensor-record-delta.py` |
| Historical manager backup | `$HOME/pixel-tensor-indexer-backups/record-delta-manager-20261212T021357Z.py` |

The historical record-delta manager is retained as evidence. It must not
be used for production apply operations.

## Indexing workflow

1. Inspect the existing evidence root.
2. Record the indexer source hash.
3. Identify completed and interrupted runs.
4. Inventory source files and JSONL outputs.
5. Verify manifests and hashes.
6. Preserve all original source records.
7. Reconcile provenance without inventing missing dependency edges.
8. Record interrupted-run status explicitly.

The full indexer is invoked from its registered path. Its internal behavior
is not reimplemented by this menu wrapper.

## Provenance workflow

The v2 manager exposes:

- `plan`
- `status`
- `apply`
- `restore`

The `plan` operation is for planning and reconciliation. `status` reports
ledger state. `apply` and `restore` change production state and must always
require explicit confirmation of the exact run path.

The v2 manager must not be confused with the older unsafe delta manager.

## Retraction semantics

Retraction deactivates records in the ledger and creates projection and
receipt artifacts. It must not rewrite the original JSONL source files.

Restoration reactivates records and recreates the full projection.

The rollback test must compare original record contents with the full
projection. Counts and hashes of manifests alone are insufficient.

## Recovery semantics

An intent without a receipt is a possible interrupted transaction.
Recovery must be performed on a disposable clone first.

A recovery report must identify:
- Intent identity.
- Expected operation.
- Expected record count.
- Actual ledger state.
- Existing projection state.
- Receipt presence and hash.
- Report presence and hash.
- Whether reconciliation is idempotent.

## Atomic-write behavior

The hardened candidate:
- Flushes and fsyncs the file.
- Replaces the destination atomically.
- Opens and fsyncs the parent directory.
- Cleans temporary files on errors.

A file-fsync failure before replacement preserves the old destination.
A directory-fsync failure after replacement can raise after the new
destination is already visible. This is an important recovery condition.

## SQLite read-only behavior

The hardened candidate's status connection uses SQLite URI mode `ro`
and `PRAGMA query_only=ON`.

The disposable tests verified:
- A missing database is not created.
- SELECT succeeds.
- INSERT is blocked.
- DDL is blocked.
- Tested database files and WAL sidecars remain unchanged.

This does not guarantee identical sidecar behavior on every SQLite build
or filesystem.

## Firmware research

The research subsystem is organized around the Husky / Tensor G3 target.

Topics include:
- LDFW and FBPK extraction evidence.
- TZSW embedded ELF analysis.
- AoC firmware and service research.
- GSA and Trusty interfaces.
- Secure camera and mailbox evidence.
- U-Boot and bare-metal DRAM/UFS integration.
- Seedvault and backup/recovery behavior.

Do not treat architecture analogies as proof of hardware equivalence.
Preserve evidence hashes and classify conclusions.

## Git and GitHub integration

The menu supports local repository initialization, branch inspection,
branch creation, commits, diffs, merges, fetch, pull, push, tags, GitHub
repository creation, PR creation, PR listing, and PR merging.

Remote operations are not automatic. Always verify:
- GitHub account.
- Repository owner and name.
- Fetch and push URLs.
- Current branch.
- Destination branch.
- Working tree state.
- Whether the remote is an authorized destination.

The platform forbids pushes to `derekross`.

The previously authorized investigation-log destination is:
`mikethi/zuma-ldfw-investigation-logs-20261204`
Use only when the user specifically requests and confirms that purpose.

## Dependencies

Core requirements:
- Bash
- Python 3
- Git
- SHA256 utility

Optional:
- GitHub CLI (`gh`)
- SQLite CLI
- jq
- tar and gzip

Dependency installation is user-approved and package-manager-specific.
Do not silently install packages.

## Logging

Every menu session receives a UTC timestamped log under `logs/`.
Generated reports are stored under `reports/`.
Backups are stored under `backups/`.

Do not log credentials, tokens, private keys, or authentication headers.

## Future-project integration

To reuse the platform:
1. Create a new project configuration.
2. Register the new evidence root and indexer.
3. Register the database and manager paths.
4. Define source identity and provenance rules.
5. Define projection and restore semantics.
6. Define disposable validation fixtures.
7. Define recovery behavior.
8. Define Git remotes and allowed destinations.
9. Add project-specific documentation and code references.
10. Run the full read-only audit before enabling mutation actions.

Do not reuse another project's database schema blindly. Adapt and version
the schema, source identity rules, provenance model, and recovery contract.

## Extension contract

Each future subsystem should document:
- Purpose.
- Entry-point path.
- Version and source hash.
- Required dependencies.
- Input and output formats.
- Database or file mutations.
- Read-only mode.
- Validation procedure.
- Recovery procedure.
- Security assumptions.
- Known limitations.

## Operational rule

No destructive action should be reachable merely by entering the menu.
It must require a separate confirmation naming the exact target.

# Platform Architecture

## 1. Core

The core provides the terminal menu, path configuration, logging, safety
checks, dependency inspection, and subsystem orchestration.

## 2. Evidence indexing

The existing indexer is registered at:

`$HOME/pixel-tensor-full-index.sh`

Its evidence root is:

`$HOME/pixel-tensor-online-index`

Known runs:

- Completed: `full-index/20261212T014557Z`
- Interrupted: `full-index/20261212T015340Z`

Recorded source inventory:

- Completed run: 121,472 JSONL records across 7 files.
- Interrupted run: 43,423 JSONL records across 6 files.
- Combined: 164,895 records.

The indexer implementation remains external to this umbrella repository.
Its original SHA256 was recorded as:
`b28801a47a42d7ef09db6196606384f38eca62ccc0c1add4385ef0fd9a9c05e0`

The historical `scan_local_file` implementation calls
`tarfile.is_tarfile(path)` while scanning. Do not replace or patch it
without a separate reviewed change.

## 3. Provenance and retraction

Production manager:

`$HOME/pixel-tensor-retraction-v2.py`

Production database:

`$HOME/pixel-tensor-online-index/retraction-v2.sqlite3`

Projection workspace:

`$HOME/pixel-tensor-online-index/retraction-v2`

Hardened candidate:

`$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py`

Candidate SHA256:
`16229e605e616bd43343cb7d114eba4e66f30eb9b93563946b4ca5d7edd595df`

Production manager SHA256 at acceptance:
`26ab77278dd5878bd3e1d560a6b58e50cca64ec9dd87a948185b0c6de3ef8f4a`

The candidate adds read-only SQLite access for status and parent-directory
fsync after atomic replacement. It is not automatically installed.

### Database schema

- `runs`: run identity, path, provenance status, inventory, state, timestamps.
- `records`: record identity, run, source file, line, payload, fingerprint,
  active flag.
- `events`: append-oriented action history and event details.
- `records_run_active`: index for run and active-state lookup.

### Known imported runs

Completed:
- Key: `12a946057b60062d5ef137c54d1f3e5a49f2506a648313cdcf9a185fa86fcbac`
- 121,472 records.
- 7 JSONL files.
- `legacy_unverified`.
- Dependencies: `not_established`.

Interrupted:
- Key: `11c5ab29b7f5b67380e8963b49c03b5403c13294e859f7888b777fafc7f3074c`
- 43,423 records.
- 6 JSONL files.
- `legacy_unverified`.
- Dependencies: `not_established`.

These are historical observations, not a guarantee that the files still
have the same contents. Run the platform audit to check current state.

### Projection behavior

The manager supports `active`, `all`, and `none` projections.

The `all` projection is important for rollback-equivalence validation.
Original JSONL evidence must remain untouched.

The full record multiset equivalence validation previously passed:
164,895 original records matched the full projections, preserving duplicate
multiplicities. This was parsed-record equivalence, not byte-identical
JSONL serialization.

## 4. Validation

Historical validation included:

- Projection tests for active/all/none.
- Independent manifest and file hash verification.
- Random samples of original records.
- Full record multiset equivalence.
- Disposable SQLite apply/restore tests.
- Apply crash injection.
- Disposable recovery reconciliation.
- Restored projection verification.

These historical results must not be confused with a fresh validation
of future code changes.

## 5. Recovery

A crash can occur after the SQLite transaction commits but before a receipt
or report is written. An intent may therefore exist without a receipt.
Recovery must reconcile the intent, database state, events, and projection
artifacts. Do not assume automatic recovery occurred.

## 6. Research subsystems

Registered research areas:

- Pixel 8 Pro Husky / Tensor G3 / zuma.
- LDFW and firmware containers.
- TZSW, Trusty, GSA and mailbox research.
- AoC firmware and services.
- Seedvault and backup/recovery.
- U-Boot and bare-metal integration.

Research notes must distinguish confirmed facts, supported interpretations,
hypotheses, and not-established claims.

## 7. Git policy

The umbrella repository is local-first. The platform does not configure
a remote during installation.

- Dedicated contribution branches are preferred.
- Main branches are not directly modified.
- Verify remotes before push.
- Never push to `derekross`.
- Do not publish private evidence or credentials.
- PR merges require explicit confirmation.
- GitHub is the source of truth for repository comparisons when requested.

## 8. Limitations

This platform is an orchestration and documentation layer. It does not
automatically prove provenance, infer dependency edges, validate hardware,
or establish that research hypotheses are true.

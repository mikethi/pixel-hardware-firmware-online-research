# Pixel / Tensor Engineering Platform

A local-first umbrella repository for evidence indexing, provenance management,
validation, recovery, firmware research, bare-metal bring-up, and future-project
integration.

This repository is an orchestration and documentation layer. It does not own,
copy, relocate, or silently rewrite the external evidence roots, source JSONL,
SQLite databases, firmware images, or project repositories.

## Start

```bash
"$HOME/pixel-tensor-engineering/bin/pixel-tensor"
```

## Validation criteria

- Full record-multiset equivalence.
- Duplicate multiplicity preservation.
- Disposable apply and restore.
- Crash injection and intent reconciliation.
- Recovery idempotence.
- Production source and database hash comparisons.
6. Duplicate multiplicity preservation.
7. Disposable apply and restore.
8. Crash injection and intent reconciliation.
9. Recovery idempotence.
10. Production source and database hash comparisons.

Known validation results include:
- 164,895 original records compared against full projections.
- 13 JSONL files compared.
- 42 source inventory files hashed.
- Random samples of original JSONL records matched the full projections.
- Disposable apply and restore passed for both known runs.
- A synthetic interrupted-commit recovery test passed on a disposable clone.

These results describe the tested artifacts at the time of testing. Re-run
the checks after any source, schema, or manager change.

## G. Recovery semantics

An intent without a receipt indicates a possible interrupted transaction.

Recovery must first be tested against a disposable database clone.

A recovery report must identify:
- Intent identity.
- Expected operation.
- Expected record count.
- Actual ledger state.
- Existing projection state.
- Receipt presence and hash.
- Report presence and hash.
- Whether reconciliation is idempotent.

A `PREPARED_NOT_COMMITTED` intent does not, by itself, prove whether a
database transaction committed.

Preserve the original crash artifacts. Never use production apply or restore
as a diagnostic procedure.

## H. Firmware research

The research subsystem covers the Husky / Tensor G3 target:

- LDFW and FBPK extraction evidence.
- TZSW embedded ELF analysis.
- AoC firmware and service research.
- GSA and Trusty interfaces.
- Secure camera and mailbox evidence.
- U-Boot and bare-metal DRAM/UFS integration.
- Seedvault and backup/recovery behavior.

Keep raw evidence, derived analysis, and hypotheses distinct.
Preserve hashes. Do not treat architecture analogies as proof of hardware
equivalence.

## I. Git and GitHub operations

The platform menu provides workflows for:
- Local repository initialization and inspection.
- Branch listing and creation.
- Staged and unstaged diffs.
- Commits and annotated tags.
- Local merges.
- GitHub authentication inspection.
- GitHub repository creation.
- Remote inspection and fetch.
- Fast-forward-only pull.
- Branch push.
- Pull request creation and listing.
- Pull request merge.

Remote operations are never automatic. Before any network write, verify:
- Authenticated GitHub account.
- Exact owner and repository.
- Fetch and push URLs.
- Current branch and working tree.
- Destination branch.
- Exact authorized destination.
- Whether the destination is appropriate for this project's purpose.

Never push to `derekross`.

The previously authorized investigation-log destination,
`mikethi/zuma-ldfw-investigation-logs-20261204`, is not a general-purpose
remote. Use it only when that specific investigation-log purpose is requested
and confirmed.

Keep `main` protected. Use dedicated contribution branches.

## J. Dependencies

Required:
- Bash.
- Python 3.
- Git.
- SHA256 utility.

Optional:
- GitHub CLI (`gh`).
- SQLite CLI.
- `jq`.
- `tar` and `gzip`.
- `diff`.

The dependency menu may inspect installed tools and offer package installation.
It must not install anything without explicit confirmation of the exact
package operation.

## K. Logging and reports

Menu logs:
`$HOME/pixel-tensor-engineering/logs/`

Reports:
`$HOME/pixel-tensor-engineering/reports/`

Backups:
`$HOME/pixel-tensor-engineering/backups/`

Use UTC timestamps. Do not log credentials, tokens, private keys, or
authentication headers.

## L. Future-project integration

For each new project:
1. Create a project configuration.
2. Register the evidence root and indexer.
3. Register database and manager paths.
4. Define source identity and provenance rules.
5. Define projection and restore semantics.
6. Define disposable validation fixtures.
7. Define recovery behavior.
8. Define Git remotes and allowed destinations.
9. Add project-specific documentation and code references.
10. Run a full read-only audit before enabling mutation actions.

Do not reuse another project's database schema blindly. Adapt and version
the schema, source identity rules, provenance model, and recovery contract.

## M. Extension contract

Every registered subsystem must document:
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

#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

SCRIPT_NAME="${0##*/}"
PS4='+ ${SCRIPT_NAME}:${LINENO}: '
set -x

ROOT="$HOME/pixel-tensor-engineering"
INDEX_ROOT="$HOME/pixel-tensor-online-index"
INDEXER="$HOME/pixel-tensor-full-index.sh"
PRODUCTION="$HOME/pixel-tensor-retraction-v2.py"
CANDIDATE="$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py"
DATABASE="$INDEX_ROOT/retraction-v2.sqlite3"
WORKSPACE="$INDEX_ROOT/retraction-v2"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$ROOT"
chmod 700 "$ROOT"

mkdir -p \
  "$ROOT/bin" \
  "$ROOT/config" \
  "$ROOT/core" \
  "$ROOT/indexer" \
  "$ROOT/provenance" \
  "$ROOT/validation" \
  "$ROOT/recovery" \
  "$ROOT/research/husky" \
  "$ROOT/research/firmware" \
  "$ROOT/research/ldfw" \
  "$ROOT/research/trusty" \
  "$ROOT/research/aoc" \
  "$ROOT/research/seedvault" \
  "$ROOT/research/uboot" \
  "$ROOT/git/local" \
  "$ROOT/git/github" \
  "$ROOT/dependencies" \
  "$ROOT/docs/architecture" \
  "$ROOT/docs/code-references" \
  "$ROOT/docs/schemas" \
  "$ROOT/docs/operations" \
  "$ROOT/docs/recovery" \
  "$ROOT/docs/future-project-integration" \
  "$ROOT/reports" \
  "$ROOT/backups" \
  "$ROOT/logs" \
  "$ROOT/tests"

chmod -R u+rwX,go-rwx "$ROOT"

cat > "$ROOT/config/paths.conf" <<EOF
PLATFORM_ROOT="$ROOT"
INDEX_ROOT="$INDEX_ROOT"
INDEXER="$INDEXER"
PRODUCTION_MANAGER="$PRODUCTION"
CANDIDATE_MANAGER="$CANDIDATE"
PRODUCTION_DATABASE="$DATABASE"
PROJECTION_WORKSPACE="$WORKSPACE"
EOF

cat > "$ROOT/config/safety-policy.conf" <<'EOF'
DEFAULT_MODE=LOCAL_ONLY
PRODUCTION_APPLY=EXPLICIT_CONFIRMATION
PRODUCTION_RESTORE=EXPLICIT_CONFIRMATION
CANDIDATE_PROMOTION=EXPLICIT_CONFIRMATION
GITHUB_CREATE=EXPLICIT_CONFIRMATION
GITHUB_PUSH=EXPLICIT_CONFIRMATION
GITHUB_PULL=EXPLICIT_CONFIRMATION
GITHUB_PR_MERGE=EXPLICIT_CONFIRMATION
LOCAL_MERGE=EXPLICIT_CONFIRMATION
PROTECT_MAIN=YES
FORBID_DEREKROSS_PUSH=YES
PUBLISH_EVIDENCE=EXPLICIT_AUTHORIZATION
PUBLISH_SECRETS=NEVER
DELETE_EVIDENCE=NEVER_BY_DEFAULT
MODIFY_ORIGINAL_JSONL=FORBIDDEN
EOF

cat > "$ROOT/config/repositories.conf" <<'EOF'
# Add repository paths and URLs here.
# No remote is assumed or configured automatically.
# The historical upstream derekross is not an authorized push destination.
# Authorized investigation-log destination, only when specifically requested:
# mikethi/zuma-ldfw-investigation-logs-20261204
EOF

cat > "$ROOT/config/dependencies.conf" <<'EOF'
REQUIRED= bash python git sha256sum diff
OPTIONAL= gh sqlite3 jq tar gzip find
PYTHON= sqlite3 json hashlib pathlib argparse tarfile
EOF

cat > "$ROOT/.gitignore" <<'EOF'
logs/*
reports/*
backups/*
*.sqlite3
*.sqlite3-wal
*.sqlite3-shm
.env
*.token
*.pem
*.key
__pycache__/
*.pyc
EOF

cat > "$ROOT/README.md" <<'EOF'
# Pixel / Tensor Engineering Platform

A local-first umbrella project integrating evidence indexing, provenance,
retraction, validation, recovery, firmware research, and repository operations.

## Start

```bash
"$HOME/pixel-tensor-engineering/bin/pixel-tensor"
```

## Principles

- Local-only by default.
- Original evidence is preserved.
- No implicit production retraction or restoration.
- No implicit GitHub publication.
- No push to the restricted `derekross` upstream.
- Main branches are protected by platform policy.
- All operational actions are logged.
- Existing subsystem files remain at their original paths.
- The umbrella project registers and orchestrates existing tools; it does
  not silently rewrite or relocate them.

Read `INTEGRATION-MANUAL.md` before enabling additional automation.
EOF

cat > "$ROOT/ARCHITECTURE.md" <<'EOF'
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
EOF

cat > "$ROOT/INTEGRATION-MANUAL.md" <<'EOF'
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
EOF

cat > "$ROOT/docs/code-references/KNOWN-CODE-REFERENCES.md" <<'EOF'
# Known Code References

## Retraction v2 manager

Source:
`$HOME/pixel-tensor-retraction-v2.py`

Candidate:
`$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py`

Known functions and responsibilities:

| Function | Responsibility |
|---|---|
| `connect` | SQLite connection, schema setup, candidate read-only mode |
| `atomic_write` | Temporary-file write, fsync, replacement |
| `write_projection` | active/all/none JSONL projections |
| `command_status` | Ledger status |
| `command_apply` | Retraction operation |
| `command_restore` | Restoration operation |
| `write_report` | JSON and text reporting |

Candidate changes:
- `connect(db_path, read_only=False)`
- `command_status` passes `read_only=True`
- `atomic_write` fsyncs the parent directory after replacement.

## Indexer

Source:
`$HOME/pixel-tensor-full-index.sh`

Known scan function:
`scan_local_file`

Known behavior to investigate:
`tarfile.is_tarfile(path)` is called during local-file scanning.

Do not infer unobserved function names or line numbers. Generate exact
line-number references from the installed source when conducting a code
review.

## Historical manager

`$HOME/pixel-tensor-record-delta.py`

This is historical evidence only. It must not be used for production
retraction.
EOF

cat > "$ROOT/docs/schemas/RETRACTION-V2-SCHEMA.md" <<'EOF'
# Retraction v2 Database Schema

## runs

- `run_key TEXT PRIMARY KEY`
- `run_path TEXT UNIQUE`
- `provenance_status`
- `source_inventory_json`
- `state`
- `imported_at`
- `changed_at`

## records

- `record_id TEXT PRIMARY KEY`
- `run_key`
- `source_file`
- `line_number`
- `payload_json`
- `fingerprint`
- `active INTEGER CHECK(active IN (0,1))`
- `UNIQUE(run_key, source_file, line_number)`

## events

- `event_id INTEGER PRIMARY KEY AUTOINCREMENT`
- `run_key`
- `event_time`
- `action`
- `detail_json`

Index:
`records_run_active` on `(run_key, active)`.

This is a documented representation of the known v2 schema. Verify the
actual production schema independently before migrations or integration.
EOF

cat > "$ROOT/docs/recovery/RECOVERY-PROTOCOL.md" <<'EOF'
# Recovery Protocol

1. Stop and preserve the interrupted run artifacts.
2. Hash the database, WAL, SHM, intent, receipt and projections.
3. Do not run production apply or restore as a diagnostic.
4. Create a disposable database clone.
5. Verify SQLite integrity on the clone.
6. Reconcile intent with ledger state and event history.
7. Validate projection manifests and every file hash.
8. Reconstruct a missing receipt only when the evidence supports it.
9. Verify idempotence on the disposable clone.
10. Preserve the original crash artifacts.
11. Obtain explicit authorization before production recovery.

A PREPARED_NOT_COMMITTED intent is not by itself proof that a transaction
did or did not commit.
EOF

cat > "$ROOT/docs/future-project-integration/PROJECT-ADOPTION.md" <<'EOF'
# Future Project Adoption Template

For each new project record:

- Project name and purpose.
- Target hardware/software.
- Evidence root.
- Indexer entry point and hash.
- Record format and identity rules.
- Source inventory format.
- Provenance model.
- Database path and schema version.
- Projection format.
- Restore semantics.
- Dependency model.
- Disposable validation fixtures.
- Crash/recovery protocol.
- Repository owner and allowed remotes.
- Branch and merge policies.
- Documentation owner.
- Known limitations.

A new project must not inherit production paths or database files from
another project unless explicitly configured.
EOF

cat > "$ROOT/docs/operations/OPERATIONAL-POLICY.md" <<'EOF'
# Operational Policy

- Local-only by default.
- No implicit network writes.
- No implicit GitHub publication.
- No push to `derekross`.
- Protect main branches.
- No credential logging.
- Preserve original evidence.
- Use disposable fixtures for destructive tests.
- Back up before production promotion.
- Require exact target confirmation for apply, restore, promotion, push,
  pull, merge, PR merge, and dependency installation.
EOF

cat > "$ROOT/bin/pixel-tensor" <<'PLATFORM'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/paths.conf"
source "$ROOT/config/safety-policy.conf"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
LOG="$ROOT/logs/session-$STAMP.txt"
mkdir -p "$ROOT/logs" "$ROOT/reports" "$ROOT/backups"
exec > >(tee -a "$LOG") 2>&1

PS4='+ pixel-tensor:${LINENO}: '
set -x

pause() {
    printf '\nPress Enter to continue...'
    read -r _
}

confirm() {
    local expected="$1" answer
    printf '\nType exactly: %s\n> ' "$expected"
    read -r answer
    [[ "$answer" == "$expected" ]]
}

need_file() {
    [[ -f "$1" ]] || {
        echo "Required file not found: $1"
        return 1
    }
}

show_hash() {
    if [[ -f "$1" ]]; then sha256sum "$1"; else echo "MISSING: $1"; fi
}

safe_remote_check() {
    local remote="$1" urls
    urls="$(git -C "$ROOT" remote get-url "$remote" 2>/dev/null || true)"
    [[ -n "$urls" ]] || { echo "Remote URL unavailable."; return 1; }
    echo "Remote URL: $urls"
    if [[ "$urls" == *derekross* ]]; then
        echo "BLOCKED: derekross is not an authorized push destination."
        return 1
    fi
}

status_manager() {
    need_file "$PRODUCTION_MANAGER" || return
    python3 "$PRODUCTION_MANAGER" status \
      --db "$PRODUCTION_DATABASE" \
      --workspace "$PROJECTION_WORKSPACE"
}

plan_manager() {
    need_file "$PRODUCTION_MANAGER" || return
    local run
    read -r -p "Exact source run directory: " run
    [[ -d "$run" ]] || { echo "Run directory not found."; return 1; }
    python3 "$PRODUCTION_MANAGER" plan --run "$run" \
      --db "$PRODUCTION_DATABASE" --workspace "$PROJECTION_WORKSPACE"
}

mutate_manager() {
    need_file "$PRODUCTION_MANAGER" || return
    local action="$1" run
    read -r -p "Exact source run directory: " run
    [[ -d "$run" ]] || { echo "Run directory not found."; return 1; }

    echo "Target run: $run"
    echo "Database: $PRODUCTION_DATABASE"
    echo "Action: $action"
    echo "This changes production ledger state."
    confirm "CONFIRM $action $run" || return 1

    python3 "$PRODUCTION_MANAGER" "$action" \
      --run "$run" --confirm-run "$run" \
      --db "$PRODUCTION_DATABASE" --workspace "$PROJECTION_WORKSPACE"
}

candidate_promotion() {
    need_file "$PRODUCTION_MANAGER" || return
    need_file "$CANDIDATE_MANAGER" || return

    local expected="16229e605e616bd43343cb7d114eba4e66f30eb9b93563946b4ca5d7edd595df"
    local actual backup temp

    actual="$(sha256sum "$CANDIDATE_MANAGER" | awk '{print $1}')"
    [[ "$actual" == "$expected" ]] || {
        echo "Candidate hash mismatch. Promotion blocked."
        return 1
    }

    echo "Candidate hash verified: $actual"
    echo "Production manager: $PRODUCTION_MANAGER"
    echo "Database will not be opened or modified."

    confirm "PROMOTE VERIFIED CANDIDATE" || return 1

    backup="$ROOT/backups/retraction-v2-production-$STAMP.py"
    temp="$HOME/.retraction-v2-promotion-$STAMP.py"

    cp -p "$PRODUCTION_MANAGER" "$backup"
    cmp -s "$PRODUCTION_MANAGER" "$backup" || {
        echo "Backup verification failed."
        return 1
    }

    local backup_sha
    backup_sha="$(sha256sum "$backup" | awk '{print $1}')"
    echo "Verified backup: $backup"
    echo "Backup SHA256: $backup_sha"

    install -m 700 "$CANDIDATE_MANAGER" "$temp"
    [[ "$(sha256sum "$temp" | awk '{print $1}')" == "$expected" ]] || {
        rm -f "$temp"
        echo "Staged candidate verification failed."
        return 1
    }

    mv -f "$temp" "$PRODUCTION_MANAGER"
    [[ "$(sha256sum "$PRODUCTION_MANAGER" | awk '{print $1}')" == "$expected" ]] || {
        echo "Installed hash mismatch. Restore backup manually from: $backup"
        return 1
    }

    echo "CANDIDATE_PROMOTION=PASS"
    echo "Production database was not opened."
    echo "No apply or restore was run."
    echo "Backup: $backup"
}

restore_manager_backup() {
    local backup
    read -r -p "Exact verified manager backup path: " backup
    [[ -f "$backup" ]] || { echo "Backup missing."; return 1; }
    echo "Backup hash:"
    sha256sum "$backup"
    confirm "RESTORE MANAGER BACKUP" || return 1

    local temp="$HOME/.retraction-v2-rollback-$STAMP.py"
    install -m 700 "$backup" "$temp"
    python3 - "$temp" <<'PY'
import pathlib, sys
compile(pathlib.Path(sys.argv[1]).read_bytes(), sys.argv[1], "exec")
print("BACKUP_COMPILE=PASS")
PY
    mv -f "$temp" "$PRODUCTION_MANAGER"
    echo "Manager file restored. Database was not touched."
    sha256sum "$PRODUCTION_MANAGER"
}

index_menu() {
    while true; do
        echo
        echo "EVIDENCE INDEXING"
        echo "1. Inspect indexer and evidence paths"
        echo "2. Hash indexer"
        echo "3. Run full indexer"
        echo "4. List known run directories"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1) ls -ld "$INDEXER" "$INDEX_ROOT" 2>&1 || true ;;
          2) show_hash "$INDEXER" ;;
          3)
            need_file "$INDEXER" || continue
            confirm "RUN FULL INDEXER" || continue
            bash "$INDEXER"
            ;;
          4) find "$INDEX_ROOT/full-index" -mindepth 1 -maxdepth 1 -type d -print 2>/dev/null || true ;;
          0) return ;;
        esac
        pause
    done
}

retraction_menu() {
    while true; do
        echo
        echo "PROVENANCE / RETRACTION"
        echo "1. Production status"
        echo "2. Plan exact run"
        echo "3. Apply retraction"
        echo "4. Restore retracted run"
        echo "5. Hash production manager and database file"
        echo "6. Inspect candidate hash"
        echo "7. Promote verified candidate (backup first)"
        echo "8. Restore manager from backup"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1) status_manager ;;
          2) plan_manager ;;
          3) mutate_manager apply ;;
          4) mutate_manager restore ;;
          5) show_hash "$PRODUCTION_MANAGER"; show_hash "$PRODUCTION_DATABASE" ;;
          6) show_hash "$CANDIDATE_MANAGER" ;;
          7) candidate_promotion ;;
          8) restore_manager_backup ;;
          0) return ;;
        esac
        pause
    done
}

validation_menu() {
    while true; do
        echo
        echo "VALIDATION AND INTEGRITY"
        echo "1. Inventory known validation reports"
        echo "2. Hash indexer, manager, candidate and database"
        echo "3. Compile production manager"
        echo "4. Compile candidate manager"
        echo "5. Run production CLI help"
        echo "6. Run candidate CLI help"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1)
            find "$HOME" -maxdepth 1 -type f \
              \( -iname '*retraction*test*.txt' -o -iname '*rollback*txt' -o -iname '*candidate*v2*.txt' \) \
              -print 2>/dev/null
            ;;
          2)
            show_hash "$INDEXER"
            show_hash "$PRODUCTION_MANAGER"
            show_hash "$CANDIDATE_MANAGER"
            show_hash "$PRODUCTION_DATABASE"
            ;;
          3) python3 - "$PRODUCTION_MANAGER" <<'PY'
import pathlib, sys
compile(pathlib.Path(sys.argv[1]).read_bytes(), sys.argv[1], "exec")
print("PRODUCTION_COMPILE=PASS")
PY
            ;;
          4) python3 - "$CANDIDATE_MANAGER" <<'PY'
import pathlib, sys
compile(pathlib.Path(sys.argv[1]).read_bytes(), sys.argv[1], "exec")
print("CANDIDATE_COMPILE=PASS")
PY
            ;;
          5) python3 "$PRODUCTION_MANAGER" --help ;;
          6) python3 "$CANDIDATE_MANAGER" --help ;;
          0) return ;;
        esac
        pause
    done
}

local_git_menu() {
    while true; do
        echo
        echo "LOCAL GIT"
        echo "1. Status"
        echo "2. Branch list"
        echo "3. Create branch"
        echo "4. Commit staged changes"
        echo "5. Diff"
        echo "6. Merge local branch into current branch"
        echo "7. Create tag"
        echo "8. Initialize repository if missing"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1) git -C "$ROOT" status --short --branch ;;
          2) git -C "$ROOT" branch -avv ;;
          3)
            read -r -p "New branch name: " branch
            [[ "$branch" != "main" ]] || { echo "Protected branch name."; continue; }
            git -C "$ROOT" switch -c "$branch"
            ;;
          4)
            git -C "$ROOT" status --short
            confirm "COMMIT STAGED CHANGES" || continue
            read -r -p "Commit message: " message
            git -C "$ROOT" commit -m "$message"
            ;;
          5) git -C "$ROOT" diff; git -C "$ROOT" diff --cached ;;
          6)
            local current target
            current="$(git -C "$ROOT" branch --show-current)"
            [[ "$current" != "main" ]] || { echo "Merge into main blocked."; continue; }
            read -r -p "Source branch to merge: " target
            git -C "$ROOT" show-ref --verify --quiet "refs/heads/$target" || {
              echo "Source branch not found."; continue;
            }
            confirm "MERGE $target INTO $current" || continue
            git -C "$ROOT" merge --no-ff "$target"
            ;;
          7)
            read -r -p "Tag name: " tag
            read -r -p "Tag message: " message
            confirm "CREATE TAG $tag" || continue
            git -C "$ROOT" tag -a "$tag" -m "$message"
            ;;
          8)
            if [[ ! -d "$ROOT/.git" ]]; then
              git -C "$ROOT" init -b platform/bootstrap
            else
              echo "Repository already initialized."
            fi
            ;;
          0) return ;;
        esac
        pause
    done
}

github_menu() {
    command -v gh >/dev/null 2>&1 || {
        echo "GitHub CLI not installed. Use dependency menu."
        return
    }

    while true; do
        echo
        echo "GITHUB"
        echo "1. Authentication status"
        echo "2. Create private GitHub repository"
        echo "3. List remotes"
        echo "4. Fetch origin"
        echo "5. Pull origin (fast-forward only)"
        echo "6. Push current branch"
        echo "7. Create pull request"
        echo "8. List pull requests"
        echo "9. Merge pull request"
        echo "10. View repository"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1) gh auth status ;;
          2)
            read -r -p "GitHub owner/repository: " slug
            [[ "$slug" == */* ]] || { echo "Use owner/repository."; continue; }
            confirm "CREATE PRIVATE REPOSITORY $slug" || continue
            gh repo create "$slug" --private --source "$ROOT" --remote origin
            echo "Repository created/configured. No push was requested."
            ;;
          3) git -C "$ROOT" remote -v ;;
          4)
            safe_remote_check origin || continue
            confirm "FETCH ORIGIN" || continue
            gh auth status
            git -C "$ROOT" fetch origin --prune
            ;;
          5)
            safe_remote_check origin || continue
            confirm "PULL ORIGIN FAST FORWARD ONLY" || continue
            git -C "$ROOT" pull --ff-only origin
            ;;
          6)
            safe_remote_check origin || continue
            local branch
            branch="$(git -C "$ROOT" branch --show-current)"
            [[ -n "$branch" ]] || { echo "Detached HEAD."; continue; }
            [[ "$branch" != "main" ]] || { echo "Direct main push blocked."; continue; }
            confirm "PUSH $branch TO ORIGIN" || continue
            git -C "$ROOT" push -u origin "$branch"
            ;;
          7)
            local branch base
            branch="$(git -C "$ROOT" branch --show-current)"
            [[ -n "$branch" && "$branch" != "main" ]] || {
              echo "Use a dedicated contribution branch."; continue;
            }
            read -r -p "PR base branch: " base
            confirm "CREATE PR FROM $branch TO $base" || continue
            gh pr create --base "$base"
            ;;
          8) gh pr list ;;
          9)
            read -r -p "PR number: " number
            confirm "MERGE PR $number" || continue
            gh pr merge "$number"
            ;;
          10) gh repo view ;;
          0) return ;;
        esac
        pause
    done
}

dependency_menu() {
    while true; do
        echo
        echo "DEPENDENCIES"
        echo "1. Inspect tools"
        echo "2. Install Termux packages"
        echo "3. Install Python standard-library check"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1)
            for tool in bash python3 git gh sqlite3 jq tar sha256sum diff; do
              command -v "$tool" || true
            done
            ;;
          2)
            command -v pkg >/dev/null 2>&1 || {
              echo "Termux pkg not available."; continue;
            }
            echo "Packages: git python gh sqlite jq tar"
            confirm "INSTALL TERMUX DEPENDENCIES" || continue
            pkg install git python gh sqlite jq tar
            ;;
          3)
            python3 - <<'PY'
import argparse, hashlib, json, pathlib, sqlite3, tarfile
print("PYTHON_STDLIB=PASS")
PY
            ;;
          0) return ;;
        esac
        pause
    done
}

research_menu() {
    while true; do
        echo
        echo "RESEARCH"
        echo "1. Husky / Tensor"
        echo "2. Firmware / LDFW"
        echo "3. Trusty / TZSW"
        echo "4. AoC"
        echo "5. Seedvault"
        echo "6. U-Boot / bare metal"
        echo "7. Show research directories"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1) "${EDITOR:-vi}" "$ROOT/research/husky/NOTES.md" ;;
          2) "${EDITOR:-vi}" "$ROOT/research/ldfw/NOTES.md" ;;
          3) "${EDITOR:-vi}" "$ROOT/research/trusty/NOTES.md" ;;
          4) "${EDITOR:-vi}" "$ROOT/research/aoc/NOTES.md" ;;
          5) "${EDITOR:-vi}" "$ROOT/research/seedvault/NOTES.md" ;;
          6) "${EDITOR:-vi}" "$ROOT/research/uboot/NOTES.md" ;;
          7) find "$ROOT/research" -maxdepth 2 -type d -print ;;
          0) return ;;
        esac
        pause
    done
}

documentation_menu() {
    while true; do
        echo
        echo "DOCUMENTATION"
        echo "1. Open integration manual"
        echo "2. Open architecture"
        echo "3. Open code references"
        echo "4. Open recovery protocol"
        echo "5. Refresh live path inventory"
        echo "0. Back"
        read -r -p "> " choice
        case "$choice" in
          1) "${PAGER:-less}" "$ROOT/INTEGRATION-MANUAL.md" ;;
          2) "${PAGER:-less}" "$ROOT/ARCHITECTURE.md" ;;
          3) "${PAGER:-less}" "$ROOT/docs/code-references/KNOWN-CODE-REFERENCES.md" ;;
          4) "${PAGER:-less}" "$ROOT/docs/recovery/RECOVERY-PROTOCOL.md" ;;
          5)
            {
              echo "# Live Path Inventory"
              echo "Generated UTC: $(date -u +%FT%TZ)"
              for p in "$INDEXER" "$INDEX_ROOT" "$PRODUCTION_MANAGER" \
                       "$CANDIDATE_MANAGER" "$PRODUCTION_DATABASE" "$PROJECTION_WORKSPACE"; do
                if [[ -e "$p" ]]; then
                  echo "PRESENT: $p"
                  [[ -f "$p" ]] && sha256sum "$p" || ls -ld "$p"
                else
                  echo "MISSING: $p"
                fi
              done
            } > "$ROOT/reports/live-path-inventory-$STAMP.md"
            cat "$ROOT/reports/live-path-inventory-$STAMP.md"
            ;;
          0) return ;;
        esac
        pause
    done
}

audit() {
    local report="$ROOT/reports/platform-audit-$STAMP.txt"
    {
      echo "PIXEL/TENSOR PLATFORM AUDIT"
      date -u
      echo "ROOT=$ROOT"
      echo
      for p in "$INDEXER" "$INDEX_ROOT" "$PRODUCTION_MANAGER" \
               "$CANDIDATE_MANAGER" "$PRODUCTION_DATABASE" "$WORKSPACE"; do
        if [[ -e "$p" ]]; then
          echo "PRESENT $p"
          [[ -f "$p" ]] && sha256sum "$p" || ls -ld "$p"
        else
          echo "MISSING $p"
        fi
      done
      echo
      for tool in bash python3 git gh sqlite3 jq tar sha256sum diff; do
        printf '%-12s' "$tool"
        command -v "$tool" || true
      done
      echo
      if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git -C "$ROOT" status --short --branch
        git -C "$ROOT" remote -v
      else
        echo "GIT_REPOSITORY=NOT_INITIALIZED"
      fi
    } | tee "$report"
    echo "AUDIT_REPORT=$report"
}

main() {
    while true; do
        echo
        echo "=================================================="
        echo " PIXEL / TENSOR ENGINEERING PLATFORM"
        echo "=================================================="
        echo " 1. Evidence indexing"
        echo " 2. Provenance and retraction"
        echo " 3. Validation and integrity"
        echo " 4. Recovery documentation"
        echo " 5. Husky / firmware research"
        echo " 6. Local Git management"
        echo " 7. GitHub management"
        echo " 8. Dependency management"
        echo " 9. Documentation and integration manual"
        echo "10. Full platform audit"
        echo " 0. Exit"
        read -r -p "> " choice
        case "$choice" in
          1) index_menu ;;
          2) retraction_menu ;;
          3) validation_menu ;;
          4) "${PAGER:-less}" "$ROOT/docs/recovery/RECOVERY-PROTOCOL.md" ;;
          5) research_menu ;;
          6) local_git_menu ;;
          7) github_menu ;;
          8) dependency_menu ;;
          9) documentation_menu ;;
          10) audit; pause ;;
          0) echo "Session log: $LOG"; exit 0 ;;
          *) echo "Invalid selection." ;;
        esac
    done
}

main
PLATFORM

chmod 700 "$ROOT/bin/pixel-tensor"

cat > "$ROOT/PLATFORM-STATUS.md" <<EOF
# Bootstrap Status

Created UTC: $STAMP

This bootstrap created the local umbrella repository structure and menu.
It did not execute indexing, production retraction, restoration, database
migration, candidate promotion, dependency installation, or GitHub writes.

Existing subsystem files remain at their original locations.
EOF

# Record live inventory without opening SQLite.
{
  echo "# Bootstrap Source Inventory"
  echo "Generated UTC: $STAMP"
  for p in "$INDEXER" "$INDEX_ROOT" "$PRODUCTION" "$CANDIDATE" "$DATABASE" "$WORKSPACE"; do
    if [[ -e "$p" ]]; then
      echo "PRESENT: $p"
      [[ -f "$p" ]] && sha256sum "$p" || ls -ld "$p"
    else
      echo "MISSING: $p"
    fi
  done
} > "$ROOT/reports/bootstrap-inventory-$STAMP.txt"

# Initialize a dedicated bootstrap branch, never main.
if [[ ! -d "$ROOT/.git" ]]; then
  git -C "$ROOT" init -b platform/bootstrap
fi

# Only generated platform files are staged. External evidence is not staged.
git -C "$ROOT" add \
  README.md ARCHITECTURE.md INTEGRATION-MANUAL.md \
  .gitignore PLATFORM-STATUS.md \
  config bin core indexer provenance validation recovery research \
  git dependencies docs reports tests backups

echo
echo "=================================================="
echo " PLATFORM BOOTSTRAP COMPLETE"
echo "=================================================="
echo "ROOT=$ROOT"
echo "MENU=$ROOT/bin/pixel-tensor"
echo "MANUAL=$ROOT/INTEGRATION-MANUAL.md"
echo "ARCHITECTURE=$ROOT/ARCHITECTURE.md"
echo "INVENTORY=$ROOT/reports/bootstrap-inventory-$STAMP.txt"
echo
echo "The local repository is initialized on platform/bootstrap."
echo "Generated files are staged but not committed."
echo "No GitHub repository was created."
echo "No remote was configured."
echo "No push or PR was performed."
echo "No production manager or database was modified."
echo
echo "Review staged files:"
echo "  git -C '$ROOT' status"
echo
echo "Start menu:"
echo "  '$ROOT/bin/pixel-tensor'"
echo
echo "Commit only after reviewing the staged changes."

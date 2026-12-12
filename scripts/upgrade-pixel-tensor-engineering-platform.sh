#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP="$ROOT/backups/upgrade-$STAMP"
LOG="$ROOT/logs/upgrade-$STAMP.txt"

mkdir -p "$ROOT"/{bin,config,docs,docs/evidence,docs/indexer,docs/provenance,docs/validation,docs/recovery,docs/firmware,docs/seedvault,docs/uboot,docs/git,docs/future-project-integration,research/{husky,firmware,ldfw,trusty,aoc,seedvault,uboot},reports,backups,logs,tests}
chmod 700 "$ROOT" "$ROOT/bin" "$ROOT/config" "$ROOT/backups" "$ROOT/logs"

exec > >(tee -a "$LOG") 2>&1
PS4='+ platform-upgrade:${LINENO}: '
set -x

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[[ -d "$ROOT/.git" ]] || die "Umbrella Git repository not found: $ROOT"
[[ "$(git -C "$ROOT" branch --show-current)" == "platform/bootstrap" ]] ||
  die "Expected branch platform/bootstrap. No files changed."

# Preserve the existing staged and working versions before replacing documents.
mkdir -p "$BACKUP"
for f in \
  README.md ARCHITECTURE.md INTEGRATION-MANUAL.md PLATFORM-STATUS.md \
  bin/pixel-tensor config/paths.conf config/repositories.conf \
  config/safety-policy.conf config/dependencies.conf \
  docs/code-references/KNOWN-CODE-REFERENCES.md
do
  if [[ -f "$ROOT/$f" ]]; then
    mkdir -p "$BACKUP/$(dirname "$f")"
    cp -p "$ROOT/$f" "$BACKUP/$f"
    cmp -s "$ROOT/$f" "$BACKUP/$f" || die "Backup verification failed: $f"
  fi
done

cat > "$ROOT/config/paths.conf" <<'EOF'
# Canonical external subsystem paths. These remain outside the umbrella repo.
INDEXER="$HOME/pixel-tensor-full-index.sh"
INDEX_ROOT="$HOME/pixel-tensor-online-index"
FULL_INDEX_ROOT="$INDEX_ROOT/full-index"
PRODUCTION_MANAGER="$HOME/pixel-tensor-retraction-v2.py"
CANDIDATE_MANAGER="$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py"
PRODUCTION_DATABASE="$INDEX_ROOT/retraction-v2.sqlite3"
PROJECTION_WORKSPACE="$INDEX_ROOT/retraction-v2"
HISTORICAL_MANAGER="$HOME/pixel-tensor-record-delta.py"
HISTORICAL_MANAGER_BACKUP="$HOME/pixel-tensor-indexer-backups/record-delta-manager-20261212T021357Z.py"
EOF

cat > "$ROOT/config/repositories.conf" <<'EOF'
# Umbrella repository is local-only until the user explicitly configures a remote.
PLATFORM_REPOSITORY="$HOME/pixel-tensor-engineering"

# Never authorize a push to derekross.
# Pushes are denied unless the exact owner/repository slug is listed here.
# The historical investigation destination is NOT generally authorized:
# mikethi/zuma-ldfw-investigation-logs-20261204
# It may only be used when that specific investigation-log purpose is requested
# and separately confirmed by the user.
AUTHORIZED_PUSH_SLUGS_FILE="$HOME/pixel-tensor-engineering/config/authorized-push-slugs.txt"
EOF

cat > "$ROOT/config/authorized-push-slugs.txt" <<'EOF'
# Empty by default: no push destination is currently authorized.
# Add an exact owner/repository slug only after explicitly deciding to authorize it.
EOF

cat > "$ROOT/config/safety-policy.conf" <<'EOF'
# Default-deny operational policy.
BLOCKED_OWNER="derekross"
PROTECTED_BRANCHES="main master"
DEFAULT_BRANCH="platform/bootstrap"
ALLOW_AUTOMATIC_PUSH="false"
ALLOW_AUTOMATIC_PULL="false"
ALLOW_AUTOMATIC_MERGE="false"
ALLOW_AUTOMATIC_PR_MERGE="false"
ALLOW_CANDIDATE_PROMOTION="false"
ALLOW_PRODUCTION_APPLY="false"
ALLOW_PRODUCTION_RESTORE="false"
ALLOW_AUTOMATIC_DEPENDENCY_INSTALL="false"
PRESERVE_ORIGINAL_EVIDENCE="true"
REQUIRE_EXACT_TARGET_CONFIRMATION="true"
REQUIRE_DISPOSABLE_MUTATION_TESTS="true"
EOF

cat > "$ROOT/config/dependencies.conf" <<'EOF'
# Required runtime tools
REQUIRED_TOOLS="bash python3 git sha256sum"
# Optional integrations
OPTIONAL_TOOLS="gh sqlite3 jq tar gzip diff"
# Termux packages are only installed after explicit user confirmation.
TERMUX_PACKAGES="bash git python gh sqlite jq tar gzip diffutils"
EOF

cat > "$ROOT/README.md" <<'EOF'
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
5. Full record-multiset equivalence.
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
EOF

cat > "$ROOT/docs/indexer/INDEXER.md" <<'EOF'
# Evidence Indexer

Entry point: `$HOME/pixel-tensor-full-index.sh`

Evidence root: `$HOME/pixel-tensor-online-index`

Run root: `$HOME/pixel-tensor-online-index/full-index`

Known source hash:
`b28801a47a42d7ef09db6196606384f38eca62ccc0c1add4385ef0fd9a9c05e0`

Known runs:
- `20261212T014557Z`: 121,472 records, 7 JSONL files.
- `20261212T015340Z`: 43,423 records, 6 JSONL files.

Known scan function: `scan_local_file`.

Known performance concern: `tarfile.is_tarfile(path)` is called during local
file scanning. Review the exact current source and line numbers before
modifying it.

Do not assume an index run is missing until the run directory and its
artifacts have been inspected.
EOF

cat > "$ROOT/docs/provenance/PROVENANCE.md" <<'EOF'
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
EOF

cat > "$ROOT/docs/validation/VALIDATION.md" <<'EOF'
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
EOF

cat > "$ROOT/docs/recovery/RECOVERY-PROTOCOL.md" <<'EOF'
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
EOF

cat > "$ROOT/docs/firmware/FIRMWARE-RESEARCH.md" <<'EOF'
# Firmware Research Index

Target: Pixel 8 Pro Husky / Tensor G3 / zuma / GS301.

Research topics:
- FBPK container structure and LDFW extraction.
- LDFW header and payload classification.
- TZSW embedded AArch64 ELF inventory.
- AoC firmware and service architecture.
- GSA and Trusty interfaces.
- Secure camera and mailbox evidence.
- UFS, DRAM, and bare-metal U-Boot integration.

Keep outer FBPK offsets distinct from inner LDFW offsets.
Preserve source hashes and extraction metadata.
Do not infer hardware equivalence from architectural analogy.
Classify findings as confirmed, supported, hypothesis, or not established.
EOF

cat > "$ROOT/docs/seedvault/SEEDVAULT.md" <<'EOF'
# Seedvault and Backup/Recovery Research

This subsystem records Seedvault-related investigation, backup behavior,
restore semantics, and evidence-indexing/retraction interactions.

Preserve original JSONL evidence. Validate any index projection against the
full original record multiset before considering retraction.

Record:
- Source path and hash.
- Android build and relevant software versions.
- Backup and restore operation context.
- Data and metadata formats.
- Provenance and dependency limitations.
- Reproducible validation steps.
- Recovery and rollback evidence.

Do not infer successful recovery solely from a backup manifest or record
count.
EOF

cat > "$ROOT/docs/uboot/UBOOT-BAREMETAL.md" <<'EOF'
# Husky U-Boot / Bare-Metal Integration

Target work includes Husky board initialization, DRAM layout, UFS integration,
device tree, APKBUILD, DTB, board configuration, and runtime API compatibility.

Implementation should remain bare-metal. Linux userspace observations may
support research or validation but are not a substitute for U-Boot runtime
implementation.

For each change record:
- Repository and branch.
- Exact source commit.
- APKBUILD and patch references.
- Kconfig and Makefile integration.
- Board source and header references.
- DTS/DTB and defconfig references.
- Build dependencies and toolchain.
- Static checks and build results.
- Hardware validation status.
- Rollback procedure.

Do not claim hardware validation when only a build or static check passed.
EOF

cat > "$ROOT/docs/git/GIT-GITHUB.md" <<'EOF'
# Git and GitHub Operational Contract

The menu supports local Git and GitHub workflows. It does not grant blanket
authorization to publish.

Before a remote write, inspect account, repository, URLs, branch, destination,
working tree, and allowlist.

Protected:
- `main`
- `master`
- owner `derekross`

Push destinations are default-deny. Exact authorization must be recorded in
`config/authorized-push-slugs.txt` after the user explicitly approves it.

The historical investigation-log destination is purpose-limited:
`mikethi/zuma-ldfw-investigation-logs-20261204`

Do not configure it as a default remote for unrelated work.
EOF

cat > "$ROOT/docs/code-references/KNOWN-CODE-REFERENCES.md" <<'EOF'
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
EOF

cat > "$ROOT/docs/schemas/RETRACTION-V2-SCHEMA.md" <<'EOF'
# Retraction v2 Database Schema

Documented known schema. Verify the actual production schema before migration.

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

Index: `records_run_active` on `(run_key, active)`.
EOF

cat > "$ROOT/docs/future-project-integration/PROJECT-ADOPTION.md" <<'EOF'
# Future Project Adoption Template

Record:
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
- Require exact-target confirmation for mutation operations.
- Dependency installation requires explicit approval.
EOF

cat > "$ROOT/docs/evidence/EVIDENCE-REGISTER.md" <<'EOF'
# Evidence Register

This register records known work artifacts. It is not a substitute for
rechecking their presence, contents, hashes, or provenance.

| Artifact | Known path |
|---|---|
| Full indexer | `$HOME/pixel-tensor-full-index.sh` |
| Index root | `$HOME/pixel-tensor-online-index` |
| Completed run | `full-index/20261212T014557Z` |
| Interrupted run | `full-index/20261212T015340Z` |
| Production manager | `$HOME/pixel-tensor-retraction-v2.py` |
| Candidate manager | `$HOME/pixel-tensor-retraction-v2-candidate-v2-20261212T044924Z.py` |
| Production database | `$HOME/pixel-tensor-online-index/retraction-v2.sqlite3` |
| Projection workspace | `$HOME/pixel-tensor-online-index/retraction-v2` |
| Historical manager | `$HOME/pixel-tensor-record-delta.py` |

Record exact hashes and current state in generated inventory reports.
Do not copy original evidence into this umbrella repository by default.
EOF

cat > "$ROOT/bin/pixel-tensor" <<'PLATFORM'
#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/config/paths.conf"
source "$ROOT/config/safety-policy.conf"
source "$ROOT/config/repositories.conf"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$ROOT/logs" "$ROOT/reports" "$ROOT/backups"
LOG="$ROOT/logs/session-$STAMP.txt"
exec > >(tee -a "$LOG") 2>&1
PS4='+ pixel-tensor:${LINENO}: '
set -x

pause() { read -r -p "Press Enter to continue..." _; }
confirm() {
    local expected="$1" answer
    printf '\nType exactly: %s\n> ' "$expected"
    read -r answer
    [[ "$answer" == "$expected" ]]
}
need_file() {
    [[ -f "$1" ]] || { echo "Required file missing: $1"; return 1; }
}
hash_path() {
    if [[ -f "$1" ]]; then sha256sum "$1"
    elif [[ -d "$1" ]]; then find "$1" -type f -print0 | sort -z | xargs -0 -r sha256sum
    else echo "MISSING: $1"; fi
}
blocked_remote() {
    local url="$1"
    [[ "$url" == *derekross* ]] && {
        echo "BLOCKED: remote owner derekross."
        return 1
    }
}
remote_preflight() {
    local remote="$1" fetch push
    fetch="$(git -C "$ROOT" remote get-url "$remote")"
    push="$(git -C "$ROOT" remote get-url --push "$remote")"
    echo "Account:"
    gh auth status
    echo "Fetch URL: $fetch"
    echo "Push URL:  $push"
    blocked_remote "$fetch" || return 1
    blocked_remote "$push" || return 1
    echo "Branch: $(git -C "$ROOT" branch --show-current)"
    echo "Working tree:"
    git -C "$ROOT" status --short --branch
    echo "Destination: $push"
}
push_allowed() {
    local slug="$1"
    [[ "$slug" != *derekross* ]] || return 1
    [[ -f "$AUTHORIZED_PUSH_SLUGS_FILE" ]] || return 1
    grep -Fxq "$slug" "$AUTHORIZED_PUSH_SLUGS_FILE"
}
status_manager() {
    need_file "$PRODUCTION_MANAGER" || return
    python3 "$PRODUCTION_MANAGER" status --db "$PRODUCTION_DATABASE" \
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
    local action="$1" run
    need_file "$PRODUCTION_MANAGER" || return
    read -r -p "Exact source run directory: " run
    [[ -d "$run" ]] || { echo "Run directory not found."; return 1; }
    echo "ACTION=$action"
    echo "RUN=$run"
    echo "DATABASE=$PRODUCTION_DATABASE"
    confirm "CONFIRM $action $run" || return 1
    echo "Production mutation is intentionally disabled in this menu."
    echo "Use a separately reviewed and authorized procedure."
    return 2
}
index_menu() {
    while true; do
        echo
        echo "EVIDENCE INDEXING"
        echo "1. Inspect indexer and evidence paths"
        echo "2. Hash indexer"
        echo "3. Inspect existing run directories"
        echo "4. Run indexer (disabled pending separate review)"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) ls -ld "$INDEXER" "$INDEX_ROOT" "$FULL_INDEX_ROOT" 2>&1 || true ;;
            2) hash_path "$INDEXER" ;;
            3) find "$FULL_INDEX_ROOT" -mindepth 1 -maxdepth 1 -type d -print 2>/dev/null || true ;;
            4) echo "Indexer execution is disabled in this umbrella menu." ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
provenance_menu() {
    while true; do
        echo
        echo "PROVENANCE / RETRACTION"
        echo "1. Production status"
        echo "2. Plan exact run"
        echo "3. Apply (disabled)"
        echo "4. Restore (disabled)"
        echo "5. Hash manager and database"
        echo "6. Inspect candidate hash"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) status_manager ;;
            2) plan_manager ;;
            3) mutate_manager apply || true ;;
            4) mutate_manager restore || true ;;
            5) hash_path "$PRODUCTION_MANAGER"; hash_path "$PRODUCTION_DATABASE" ;;
            6) hash_path "$CANDIDATE_MANAGER" ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
validation_menu() {
    while true; do
        echo
        echo "VALIDATION / INTEGRITY"
        echo "1. List known validation reports"
        echo "2. Hash all registered subsystem paths"
        echo "3. Compile production manager"
        echo "4. Compile candidate manager"
        echo "5. Production CLI help"
        echo "6. Candidate CLI help"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) find "$HOME" -maxdepth 2 -type f \( -iname '*retraction*test*.txt' -o -iname '*rollback*.txt' -o -iname '*candidate*v2*.txt' \) -print 2>/dev/null || true ;;
            2)
                hash_path "$INDEXER"
                hash_path "$PRODUCTION_MANAGER"
                hash_path "$CANDIDATE_MANAGER"
                hash_path "$PRODUCTION_DATABASE"
                hash_path "$INDEX_ROOT/full-index"
                ;;
            3) python3 -c 'import pathlib,sys; compile(pathlib.Path(sys.argv[1]).read_bytes(),sys.argv[1],"exec"); print("COMPILE=PASS")' "$PRODUCTION_MANAGER" ;;
            4) python3 -c 'import pathlib,sys; compile(pathlib.Path(sys.argv[1]).read_bytes(),sys.argv[1],"exec"); print("COMPILE=PASS")' "$CANDIDATE_MANAGER" ;;
            5) python3 "$PRODUCTION_MANAGER" --help ;;
            6) python3 "$CANDIDATE_MANAGER" --help ;;
            0) return ;;
            *) echo "Invalid selection." ;;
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
        echo "7. Create annotated tag"
        echo "8. Initialize repository if missing"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) git -C "$ROOT" status --short --branch ;;
            2) git -C "$ROOT" branch -avv ;;
            3)
                read -r -p "New branch name: " branch
                [[ "$branch" != main && "$branch" != master ]] || { echo "Protected branch."; continue; }
                git -C "$ROOT" switch -c "$branch"
                ;;
            4)
                git -C "$ROOT" status --short
                confirm "COMMIT STAGED CHANGES" || continue
                read -r -p "Commit message: " msg
                git -C "$ROOT" commit -m "$msg"
                ;;
            5) git -C "$ROOT" diff; git -C "$ROOT" diff --cached ;;
            6)
                current="$(git -C "$ROOT" branch --show-current)"
                [[ "$current" != main && "$current" != master ]] || { echo "Protected current branch."; continue; }
                read -r -p "Source branch: " source
                git -C "$ROOT" show-ref --verify --quiet "refs/heads/$source" || { echo "Branch not found."; continue; }
                confirm "MERGE $source INTO $current" || continue
                git -C "$ROOT" merge --no-ff "$source"
                ;;
            7)
                read -r -p "Tag name: " tag
                read -r -p "Tag message: " msg
                confirm "CREATE TAG $tag" || continue
                git -C "$ROOT" tag -a "$tag" -m "$msg"
                ;;
            8)
                if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
                    echo "Already initialized."
                else
                    git -C "$ROOT" init -b platform/bootstrap
                fi
                ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
github_menu() {
    command -v gh >/dev/null 2>&1 || { echo "Install GitHub CLI through dependency menu."; return; }
    while true; do
        echo
        echo "GITHUB"
        echo "1. Authentication status"
        echo "2. Create private GitHub repository"
        echo "3. List remotes"
        echo "4. Fetch after preflight"
        echo "5. Fast-forward-only pull after preflight"
        echo "6. Push branch (exact allowlist required)"
        echo "7. Create pull request"
        echo "8. List pull requests"
        echo "9. Merge pull request"
        echo "10. View repository"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) gh auth status ;;
            2)
                read -r -p "Owner/repository: " slug
                [[ "$slug" == */* ]] || { echo "Expected owner/repository."; continue; }
                owner="${slug%%/*}"
                [[ "$owner" != derekross ]] || { echo "Blocked owner."; continue; }
                confirm "CREATE PRIVATE REPOSITORY $slug" || continue
                gh repo create "$slug" --private
                ;;
            3) git -C "$ROOT" remote -v ;;
            4)
                remote_preflight origin || continue
                confirm "FETCH ORIGIN" || continue
                git -C "$ROOT" fetch origin --prune
                ;;
            5)
                remote_preflight origin || continue
                confirm "PULL ORIGIN FAST FORWARD ONLY" || continue
                git -C "$ROOT" pull --ff-only origin
                ;;
            6)
                remote_preflight origin || continue
                branch="$(git -C "$ROOT" branch --show-current)"
                [[ -n "$branch" && "$branch" != main && "$branch" != master ]] || { echo "Protected or detached branch."; continue; }
                push_url="$(git -C "$ROOT" remote get-url --push origin)"
                slug="${push_url##*:}"
                slug="${slug%.git}"
                slug="${slug#https://github.com/}"
                push_allowed "$slug" || { echo "Exact destination not allowlisted: $slug"; continue; }
                confirm "PUSH $branch TO $slug" || continue
                git -C "$ROOT" push -u origin "$branch"
                ;;
            7)
                branch="$(git -C "$ROOT" branch --show-current)"
                [[ -n "$branch" && "$branch" != main && "$branch" != master ]] || { echo "Use contribution branch."; continue; }
                read -r -p "PR base branch: " base
                confirm "CREATE PR FROM $branch TO $base" || continue
                gh pr create --base "$base"
                ;;
            8) gh pr list ;;
            9)
                read -r -p "PR number: " number
                gh pr view "$number"
                confirm "MERGE PR $number" || continue
                gh pr merge "$number"
                ;;
            10) gh repo view ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
dependency_menu() {
    while true; do
        echo
        echo "DEPENDENCIES"
        echo "1. Inspect installed tools"
        echo "2. Install Termux packages (explicit confirmation)"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1)
                for t in bash python3 git gh sqlite3 jq tar gzip sha256sum diff; do
                    printf '%-12s' "$t"
                    command -v "$t" || true
                done
                ;;
            2)
                command -v pkg >/dev/null 2>&1 || { echo "Termux pkg unavailable."; continue; }
                echo "Requested packages: bash git python gh sqlite jq tar gzip diffutils"
                confirm "INSTALL TERMUX PACKAGES" || continue
                pkg install bash git python gh sqlite jq tar gzip diffutils
                ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
research_menu() {
    while true; do
        echo
        echo "RESEARCH DOCUMENTATION"
        echo "1. Husky / Tensor"
        echo "2. Firmware / LDFW"
        echo "3. Trusty / TZSW"
        echo "4. AoC"
        echo "5. Seedvault"
        echo "6. U-Boot / bare metal"
        echo "7. Show research paths"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) "${EDITOR:-vi}" "$ROOT/research/husky/NOTES.md" ;;
            2) "${EDITOR:-vi}" "$ROOT/research/ldfw/NOTES.md" ;;
            3) "${EDITOR:-vi}" "$ROOT/research/trusty/NOTES.md" ;;
            4) "${EDITOR:-vi}" "$ROOT/research/aoc/NOTES.md" ;;
            5) "${EDITOR:-vi}" "$ROOT/research/seedvault/NOTES.md" ;;
            6) "${EDITOR:-vi}" "$ROOT/research/uboot/NOTES.md" ;;
            7) find "$ROOT/research" -maxdepth 2 -type d -print ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
documentation_menu() {
    while true; do
        echo
        echo "DOCUMENTATION"
        echo "1. Integration manual"
        echo "2. Architecture"
        echo "3. Code references"
        echo "4. Recovery protocol"
        echo "5. Evidence register"
        echo "6. Generate live path inventory"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1) "${PAGER:-less}" "$ROOT/INTEGRATION-MANUAL.md" ;;
            2) "${PAGER:-less}" "$ROOT/ARCHITECTURE.md" ;;
            3) "${PAGER:-less}" "$ROOT/docs/code-references/KNOWN-CODE-REFERENCES.md" ;;
            4) "${PAGER:-less}" "$ROOT/docs/recovery/RECOVERY-PROTOCOL.md" ;;
            5) "${PAGER:-less}" "$ROOT/docs/evidence/EVIDENCE-REGISTER.md" ;;
            6)
                report="$ROOT/reports/live-path-inventory-$STAMP.md"
                {
                    echo "# Live Path Inventory"
                    date -u
                    for p in "$INDEXER" "$INDEX_ROOT" "$PRODUCTION_MANAGER" "$CANDIDATE_MANAGER" "$PRODUCTION_DATABASE" "$PROJECTION_WORKSPACE"; do
                        echo
                        echo "## $p"
                        if [[ -e "$p" ]]; then
                            ls -ld "$p"
                            [[ -f "$p" ]] && sha256sum "$p" || true
                        else
                            echo "MISSING"
                        fi
                    done
                } > "$report"
                cat "$report"
                ;;
            0) return ;;
            *) echo "Invalid selection." ;;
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
        for p in "$INDEXER" "$INDEX_ROOT" "$PRODUCTION_MANAGER" "$CANDIDATE_MANAGER" "$PRODUCTION_DATABASE" "$PROJECTION_WORKSPACE"; do
            echo
            echo "PATH=$p"
            if [[ -e "$p" ]]; then ls -ld "$p"; [[ -f "$p" ]] && sha256sum "$p" || true
            else echo "MISSING"; fi
        done
        echo
        for t in bash python3 git gh sqlite3 jq tar gzip sha256sum diff; do
            printf '%-12s' "$t"
            command -v "$t" || true
        done
        echo
        git -C "$ROOT" status --short --branch
        git -C "$ROOT" remote -v
    } | tee "$report"
    echo "AUDIT_REPORT=$report"
}
main() {
    while true; do
        echo
        echo "=================================================="
        echo " PIXEL / TENSOR ENGINEERING PLATFORM"
        echo "=================================================="
        echo "1. Evidence indexing"
        echo "2. Provenance / retraction"
        echo "3. Validation / integrity"
        echo "4. Recovery documentation"
        echo "5. Husky / firmware / Seedvault / U-Boot research"
        echo "6. Local Git management"
        echo "7. GitHub management"
        echo "8. Dependency management"
        echo "9. Documentation / integration"
        echo "10. Full platform audit"
        echo "0. Exit"
        read -r -p "> " c
        case "$c" in
            1) index_menu ;;
            2) provenance_menu ;;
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

for subsystem in husky firmware ldfw trusty aoc seedvault uboot; do
    [[ -f "$ROOT/research/$subsystem/NOTES.md" ]] ||
        printf '# %s Research Notes\n\nAdd sourced findings, hashes, confidence labels, and code references here.\n' "$subsystem" \
        > "$ROOT/research/$subsystem/NOTES.md"
done

cat > "$ROOT/PLATFORM-STATUS.md" <<EOF
# Platform Bootstrap / Upgrade Status

Generated UTC: $STAMP

Umbrella repository: $ROOT
Branch: $(git -C "$ROOT" branch --show-current)

The umbrella repository documents and orchestrates existing external systems.
It does not copy or relocate original evidence.

No production apply or restore was run.
No production database was modified by this documentation upgrade.
No candidate promotion was performed.
No dependency installation was performed.
No GitHub repository was created.
No remote was configured.
No push, pull, merge, or PR operation was performed.
EOF

source "$ROOT/config/paths.conf"

{
    echo "# Upgrade Inventory"
    echo "Generated UTC: $STAMP"
    for p in "$INDEXER" "$INDEX_ROOT" "$PRODUCTION_MANAGER" "$CANDIDATE_MANAGER" "$PRODUCTION_DATABASE" "$PROJECTION_WORKSPACE"; do
        echo
        echo "## $p"
        if [[ -e "$p" ]]; then
            ls -ld "$p"
            [[ -f "$p" ]] && sha256sum "$p" || true
        else
            echo "MISSING"
        fi
    done
} > "$ROOT/reports/upgrade-inventory-$STAMP.md"

echo
echo "DOCUMENTATION UPGRADE COMPLETE"
echo "Backup of replaced umbrella files: $BACKUP"
echo "Log: $LOG"
echo "Inventory: $ROOT/reports/upgrade-inventory-$STAMP.md"
echo "Next: inspect git diff and run menu syntax checks."
echo "No external subsystem or production data was changed."

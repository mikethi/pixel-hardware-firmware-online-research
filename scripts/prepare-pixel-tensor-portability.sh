#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
REPO_URL="https://github.com/mikethi/pixel-tensor-engineering.git"
BASE_BRANCH="platform/bootstrap"
FEATURE_BRANCH="feature/termux-wsl-portability"

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[[ -d "$ROOT/.git" ]] || die "Repository not found: $ROOT"
command -v git >/dev/null || die "git missing"
command -v python3 >/dev/null || die "python3 missing"

detect_platform() {
    if [[ -n "${TERMUX_VERSION:-}" ||
          "${PREFIX:-}" == *com.termux* ]]; then
        printf termux
    elif [[ -n "${WSL_INTEROP:-}" ||
            -n "${WSL_DISTRO_NAME:-}" ]] ||
         grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
        printf wsl
    else
        printf unknown
    fi
}

PLATFORM="$(detect_platform)"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP="$HOME/pixel-tensor-engineering-portability-backups/$STAMP"

mkdir -p "$BACKUP"
chmod 700 "$BACKUP"

echo "PLATFORM=$PLATFORM"
echo "ROOT=$ROOT"
echo "BACKUP=$BACKUP"

cd "$ROOT"

[[ "$(git branch --show-current)" == "$BASE_BRANCH" ]] ||
    die "Start on $BASE_BRANCH."

[[ -z "$(git status --porcelain)" ]] ||
    die "Working tree is not clean. Preserve and inspect existing changes first."

FETCH="$(git remote get-url origin)"
PUSH="$(git remote get-url --push origin)"

[[ "$FETCH" == "$REPO_URL" ]] ||
    die "Unexpected origin fetch URL: $FETCH"
[[ "$PUSH" == "$REPO_URL" ]] ||
    die "Unexpected origin push URL: $PUSH"

LOCAL_HEAD="$(git rev-parse HEAD)"
REMOTE_HEAD="$(git ls-remote origin "refs/heads/$BASE_BRANCH" | awk '{print $1}')"

[[ -n "$REMOTE_HEAD" && "$LOCAL_HEAD" == "$REMOTE_HEAD" ]] ||
    die "Local baseline does not match remote bootstrap HEAD."

if git show-ref --verify --quiet "refs/heads/$FEATURE_BRANCH"; then
    git switch "$FEATURE_BRANCH"
else
    git switch -c "$FEATURE_BRANCH"
fi

[[ -z "$(git status --porcelain)" ]] ||
    die "Feature branch is not clean."

cp -p bin/pixel-tensor "$BACKUP/"
cp -p docs/PORTABILITY.md "$BACKUP/"
cp -p docs/INTEGRATION-MANUAL.md "$BACKUP/"

python3 - "$ROOT" <<'PY'
from pathlib import Path
import sys

root = Path(sys.argv[1])
menu = root / "bin/pixel-tensor"
manual = root / "docs/INTEGRATION-MANUAL.md"

s = menu.read_text()

old_shebang = "#!/data/data/com.termux/files/usr/bin/bash"
if s.startswith(old_shebang):
    s = "#!/usr/bin/env bash" + s[len(old_shebang):]
elif not s.startswith("#!/usr/bin/env bash"):
    raise SystemExit("Unexpected menu shebang; no menu changes made.")

platform_block = '''umask 077

detect_platform() {
    if [[ -n "${TERMUX_VERSION:-}" ||
          "${PREFIX:-}" == *com.termux* ]]; then
        printf termux
    elif [[ -n "${WSL_INTEROP:-}" ||
            -n "${WSL_DISTRO_NAME:-}" ]] ||
         grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
        printf wsl
    else
        printf unknown
    fi
}

PLATFORM="$(detect_platform)"
echo "RUNTIME_PLATFORM=$PLATFORM"

'''

if "RUNTIME_PLATFORM=" not in s:
    old = "set -Eeuo pipefail\numask 077\n\n"
    if s.count(old) != 1:
        raise SystemExit("Could not identify menu initialization block.")
    s = s.replace(old, "set -Eeuo pipefail\n" + platform_block, 1)

start = s.index("dependency_menu() {")
end = s.index("research_menu() {", start)

dependency_function = r'''dependency_menu() {
    while true; do
        echo
        echo "DEPENDENCIES ($PLATFORM)"
        echo "1. Inspect installed tools"
        echo "2. Show platform package plan"
        echo "3. Install packages (explicit confirmation)"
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
                case "$PLATFORM" in
                    termux)
                        echo "pkg install bash git python gh sqlite jq tar gzip diffutils coreutils"
                        ;;
                    wsl)
                        echo "sudo apt-get install --no-install-recommends bash git python3 sqlite3 jq tar gzip diffutils coreutils"
                        echo "GitHub CLI (gh) is optional and is not installed by this plan."
                        ;;
                    *)
                        echo "Unsupported runtime: $PLATFORM"
                        ;;
                esac
                ;;
            3)
                case "$PLATFORM" in
                    termux)
                        command -v pkg >/dev/null ||
                            { echo "Termux pkg unavailable."; continue; }
                        packages=(bash git python gh sqlite jq tar gzip diffutils coreutils)
                        printf 'Packages: %s\n' "${packages[*]}"
                        confirm "INSTALL TERMUX PACKAGES ${packages[*]}" || continue
                        pkg install "${packages[@]}"
                        ;;
                    wsl)
                        command -v apt-get >/dev/null ||
                            { echo "apt-get unavailable."; continue; }
                        command -v sudo >/dev/null ||
                            { echo "sudo unavailable."; continue; }
                        packages=(bash git python3 sqlite3 jq tar gzip diffutils coreutils)
                        printf 'Packages: %s\n' "${packages[*]}"
                        confirm "INSTALL WSL APT PACKAGES ${packages[*]}" || continue
                        sudo apt-get install --no-install-recommends "${packages[@]}"
                        ;;
                    *)
                        echo "Unsupported runtime; installation blocked."
                        ;;
                esac
                ;;
            0) return ;;
            *) echo "Invalid selection." ;;
        esac
        pause
    done
}
'''

s = s[:start] + dependency_function + s[end:]

# Add remote identity parsing and use it for PR operations.
if "remote_slug()" not in s:
    marker = "push_allowed() {"
    helper = r'''remote_slug() {
    local url slug
    url="$(git -C "$ROOT" remote get-url --push origin)" || return 1
    case "$url" in
        https://github.com/*) slug="${url#https://github.com/}" ;;
        git@github.com:*) slug="${url#git@github.com:}" ;;
        *) echo "Unsupported GitHub remote URL: $url"; return 1 ;;
    esac
    slug="${slug%.git}"
    [[ "$slug" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || return 1
    [[ "${slug%%/*}" != "derekross" ]] || return 1
    printf '%s\n' "$slug"
}
'''
    if s.count(marker) != 1:
        raise SystemExit("Could not locate GitHub helper insertion point.")
    s = s.replace(marker, helper + marker, 1)

old_pr_create = '''            7)
                branch="$(git -C "$ROOT" branch --show-current)"
                [[ -n "$branch" && "$branch" != main && "$branch" != master ]] || { echo "Use contribution branch."; continue; }
                read -r -p "PR base branch: " base
                confirm "CREATE PR FROM $branch TO $base" || continue
                gh pr create --base "$base"
                ;;
'''
new_pr_create = '''            7)
                remote_preflight origin || continue
                slug="$(remote_slug)" || { echo "Remote identity check failed."; continue; }
                branch="$(git -C "$ROOT" branch --show-current)"
                [[ -n "$branch" && "$branch" != main && "$branch" != master ]] || { echo "Use contribution branch."; continue; }
                git -C "$ROOT" ls-remote --exit-code --heads origin "$branch" >/dev/null || {
                    echo "Source branch is not published to origin."; continue;
                }
                read -r -p "PR base branch: " base
                [[ -n "$base" && "$base" != "$branch" ]] || continue
                git -C "$ROOT" ls-remote --exit-code --heads origin "$base" >/dev/null || {
                    echo "Base branch does not exist on origin."; continue;
                }
                confirm "CREATE PR $slug $branch TO $base" || continue
                gh pr create --repo "$slug" --head "$branch" --base "$base"
                ;;
'''
if old_pr_create not in s:
    raise SystemExit("PR creation block differs from expected source; no PR changes made.")
s = s.replace(old_pr_create, new_pr_create, 1)

old_pr_merge = '''            9)
                read -r -p "PR number: " number
                gh pr view "$number"
                confirm "MERGE PR $number" || continue
                gh pr merge "$number"
                ;;
'''
new_pr_merge = '''            9)
                remote_preflight origin || continue
                slug="$(remote_slug)" || { echo "Remote identity check failed."; continue; }
                read -r -p "PR number: " number
                [[ "$number" =~ ^[0-9]+$ ]] || continue
                pr_json="$(gh pr view "$number" --repo "$slug" --json url,state,baseRefName,headRefName)" || continue
                pr_url="$(printf '%s' "$pr_json" | jq -r '.url')"
                pr_state="$(printf '%s' "$pr_json" | jq -r '.state')"
                pr_base="$(printf '%s' "$pr_json" | jq -r '.baseRefName')"
                pr_head="$(printf '%s' "$pr_json" | jq -r '.headRefName')"
                [[ "$pr_url" == "https://github.com/$slug/pull/$number" ]] || {
                    echo "PR URL does not match configured origin."; continue;
                }
                [[ "$pr_state" == OPEN ]] || { echo "PR is not open."; continue; }
                echo "PR=$pr_url"
                echo "HEAD=$pr_head"
                echo "BASE=$pr_base"
                confirm "MERGE PR $slug#$number ($pr_head TO $pr_base)" || continue
                gh pr merge "$number" --repo "$slug"
                ;;
'''
if old_pr_merge not in s:
    raise SystemExit("PR merge block differs from expected source; no PR changes made.")
s = s.replace(old_pr_merge, new_pr_merge, 1)

menu.write_text(s)
PY

chmod 700 "$ROOT/bin/pixel-tensor"
bash -n "$ROOT/bin/pixel-tensor"

git diff --check
git status --short --branch
git diff --stat
git diff -- bin/pixel-tensor

echo
echo "PATCH COMPLETE"
echo "Branch: $(git branch --show-current)"
echo "Backup: $BACKUP"
echo "No commit, push, package install, database operation, or device operation."

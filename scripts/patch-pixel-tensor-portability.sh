#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
MENU="$ROOT/bin/pixel-tensor"
EXPECTED_HEAD="b23d094664f6dd6e4e1e74a61b16c8bdbdeb82dd"
BRANCH="feature/termux-wsl-portability"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
BACKUP="$HOME/pixel-tensor-menu.before-portability-$STAMP"

[[ -f "$MENU" && -d "$ROOT/.git" ]] || {
    echo "Platform repository or menu missing." >&2
    exit 1
}

cd "$ROOT"

[[ "$(git branch --show-current)" == "$BRANCH" ]] || {
    echo "Refusing: not on $BRANCH." >&2
    exit 1
}

[[ "$(git rev-parse HEAD)" == "$EXPECTED_HEAD" ]] || {
    echo "Refusing: branch HEAD differs from inspected baseline." >&2
    exit 1
}

[[ -z "$(git status --porcelain)" ]] || {
    echo "Refusing: worktree is not clean. Preserve and inspect existing changes first." >&2
    git status --short --branch
    exit 1
}

cp -p "$MENU" "$BACKUP"
echo "BACKUP=$BACKUP"

python3 - "$MENU" <<'PY'
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
s = path.read_text()

def replace_once(old, new, label):
    global s
    count = s.count(old)
    if count != 1:
        raise SystemExit(f"ABORT: expected exactly one {label}; found {count}")
    s = s.replace(old, new, 1)

# Portable Bash entry point.
replace_once(
    "#!/data/data/com.termux/files/usr/bin/bash",
    "#!/usr/bin/env bash",
    "Termux-specific shebang",
)

# Runtime detection and GitHub origin identity helpers.
anchor = '''blocked_remote() {
    local url="$1"
    [[ "$url" == *derekross* ]] && {
        echo "BLOCKED: remote owner derekross."
        return 1
    }
}
'''
addition = anchor + r'''
detect_platform() {
    if [[ -n "${TERMUX_VERSION:-}" || "${PREFIX:-}" == *com.termux* ]]; then
        echo termux
    elif [[ -n "${WSL_INTEROP:-}" || -n "${WSL_DISTRO_NAME:-}" ]] ||
         grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
        echo wsl
    else
        echo unknown
    fi
}

RUNTIME_PLATFORM="$(detect_platform)"
echo "RUNTIME_PLATFORM=$RUNTIME_PLATFORM"

url_to_slug() {
    local url="$1" slug
    case "$url" in
        https://github.com/*)
            slug="${url#https://github.com/}"
            ;;
        git@github.com:*)
            slug="${url#git@github.com:}"
            ;;
        *)
            echo "Unsupported GitHub remote URL: $url" >&2
            return 1
            ;;
    esac
    slug="${slug%.git}"
    [[ "$slug" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || {
        echo "Invalid GitHub owner/repository slug." >&2
        return 1
    }
    printf '%s\n' "$slug"
}

remote_slug() {
    local fetch push fetch_slug push_slug
    fetch="$(git -C "$ROOT" remote get-url origin)" || return 1
    push="$(git -C "$ROOT" remote get-url --push origin)" || return 1
    fetch_slug="$(url_to_slug "$fetch")" || return 1
    push_slug="$(url_to_slug "$push")" || return 1
    [[ "$fetch_slug" == "$push_slug" ]] || {
        echo "Fetch and push remotes identify different repositories." >&2
        return 1
    }
    blocked_remote "$fetch" || return 1
    blocked_remote "$push" || return 1
    printf '%s\n' "$fetch_slug"
}
'''
replace_once(anchor, addition, "blocked_remote helper")

# Replace PR creation with origin-bound, explicit repository handling.
old_pr = '''            7)
                branch="$(git -C "$ROOT" branch --show-current)"
                [[ -n "$branch" && "$branch" != main && "$branch" != master ]] || { echo "Use contribution branch."; continue; }
                read -r -p "PR base branch: " base
                confirm "CREATE PR FROM $branch TO $base" || continue
                gh pr create --base "$base"
                ;;'''
new_pr = '''            7)
                remote_preflight origin || continue
                slug="$(remote_slug)" || { echo "Remote identity check failed."; continue; }
                branch="$(git -C "$ROOT" branch --show-current)"
                [[ -n "$branch" && "$branch" != main && "$branch" != master ]] || { echo "Use a contribution branch."; continue; }
                [[ -z "$(git -C "$ROOT" status --porcelain)" ]] || { echo "Commit or safely preserve worktree changes before PR creation."; continue; }
                read -r -p "PR base branch: " base
                [[ "$base" =~ ^[A-Za-z0-9._/-]+$ && "$base" != "$branch" ]] || { echo "Invalid or identical base branch."; continue; }
                echo "Repository=$slug"
                echo "Head=$branch"
                echo "Base=$base"
                confirm "CREATE PR IN $slug FROM $branch TO $base" || continue
                gh pr create --repo "$slug" --base "$base" --head "$branch" --fill
                ;;'''
replace_once(old_pr, new_pr, "PR creation block")

# Replace PR merge with repository, URL, state, and branch validation.
old_merge = '''            9)
                read -r -p "PR number: " number
                gh pr view "$number"
                confirm "MERGE PR $number" || continue
                gh pr merge "$number"
                ;;'''
new_merge = '''            9)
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
                    echo "PR URL does not match configured origin."
                    continue
                }
                [[ "$pr_state" == OPEN ]] || { echo "PR is not open."; continue; }
                [[ -n "$pr_head" && -n "$pr_base" && "$pr_head" != "$pr_base" ]] || {
                    echo "PR branch metadata is invalid."
                    continue
                }
                echo "PR=$pr_url"
                echo "HEAD=$pr_head"
                echo "BASE=$pr_base"
                confirm "MERGE PR $slug#$number ($pr_head TO $pr_base)" || continue
                gh pr merge "$number" --repo "$slug"
                ;;'''
replace_once(old_merge, new_merge, "PR merge block")

# Replace the whole dependency menu with platform-aware, opt-in installation.
pattern = r'dependency_menu\(\) \{\n.*?\n\}\n(?=research_menu\(\) \{)'
matches = list(re.finditer(pattern, s, flags=re.S))
if len(matches) != 1:
    raise SystemExit(f"ABORT: expected one dependency_menu function; found {len(matches)}")

new_dependency = r'''dependency_menu() {
    while true; do
        echo
        echo "DEPENDENCIES — PLATFORM=$RUNTIME_PLATFORM"
        echo "1. Inspect installed tools"
        echo "2. Install platform packages (explicit confirmation)"
        echo "0. Back"
        read -r -p "> " c
        case "$c" in
            1)
                for t in bash python3 git gh sqlite3 jq tar gzip sha256sum diff; do
                    printf '%-12s' "$t"
                    command -v "$t" || echo MISSING
                done
                ;;
            2)
                case "$RUNTIME_PLATFORM" in
                    termux)
                        command -v pkg >/dev/null 2>&1 || {
                            echo "Termux pkg is unavailable."
                            continue
                        }
                        packages=(bash git python gh sqlite jq tar gzip coreutils diffutils)
                        echo "Termux packages: ${packages[*]}"
                        confirm "INSTALL TERMUX PACKAGES ${packages[*]}" || continue
                        pkg install "${packages[@]}"
                        ;;
                    wsl)
                        command -v apt-get >/dev/null 2>&1 || {
                            echo "apt-get is unavailable."
                            continue
                        }
                        command -v sudo >/dev/null 2>&1 || {
                            echo "sudo is unavailable; no installation attempted."
                            continue
                        }
                        packages=(bash python3 git sqlite3 jq tar gzip coreutils diffutils)
                        if command -v apt-cache >/dev/null 2>&1 &&
                           apt-cache show gh >/dev/null 2>&1; then
                            packages+=(gh)
                        else
                            echo "GitHub CLI package 'gh' is not available in configured apt sources."
                            echo "No third-party repository will be added automatically."
                        fi
                        echo "WSL packages: ${packages[*]}"
                        echo "This uses the existing apt sources; it does not run apt-get update."
                        confirm "INSTALL WSL PACKAGES ${packages[*]}" || continue
                        sudo apt-get install "${packages[@]}"
                        ;;
                    *)
                        echo "Unknown platform. Package installation is disabled."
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
s = s[:matches[0].start()] + new_dependency + s[matches[0].end():]

path.write_text(s)
PY

chmod 700 "$MENU"

echo
echo "=== VALIDATION ==="
bash -n "$MENU"
echo "MENU_BASH_SYNTAX=PASS"

echo
echo "=== CHANGE SUMMARY ==="
git diff --check
git diff --stat
git diff -- "$MENU"

echo
echo "=== WORKTREE ==="
git status --short --branch

echo
echo "PATCH_COMPLETE"
echo "No commit, push, package installation, or production operation was performed."

#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
[[ -d "$ROOT/.git" ]] || {
    echo "Platform repository not found: $ROOT" >&2
    exit 1
}

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="$ROOT/reports/platform-health-$STAMP.txt"
mkdir -p "$ROOT/reports"

source "$ROOT/config/paths.conf"

detect_platform() {
    if [[ -n "${TERMUX_VERSION:-}" ||
          "${PREFIX:-}" == *com.termux* ]]; then
        echo termux
    elif [[ -n "${WSL_INTEROP:-}" ||
            -n "${WSL_DISTRO_NAME:-}" ]] ||
         grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null; then
        echo wsl
    else
        echo unknown
    fi
}

{
    echo "PIXEL TENSOR PLATFORM HEALTH AUDIT"
    date -u
    echo "ROOT=$ROOT"
    echo "PLATFORM=$(detect_platform)"
    echo "BRANCH=$(git -C "$ROOT" branch --show-current)"
    echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"

    echo
    echo "=== GIT STATUS ==="
    git -C "$ROOT" status --short --branch
    echo
    git -C "$ROOT" remote -v

    echo
    echo "=== RUNTIME TOOLS ==="
    for t in bash python3 git gh sqlite3 jq tar gzip sha256sum diff pkg apt-get sudo; do
        printf '%-12s' "$t"
        command -v "$t" || echo MISSING
    done

    echo
    echo "=== REGISTERED PATHS ==="
    for p in \
        "$INDEXER" \
        "$INDEX_ROOT" \
        "$FULL_INDEX_ROOT" \
        "$PRODUCTION_MANAGER" \
        "$CANDIDATE_MANAGER" \
        "$PRODUCTION_DATABASE" \
        "$PROJECTION_WORKSPACE" \
        "$HISTORICAL_MANAGER" \
        "$HISTORICAL_MANAGER_BACKUP"
    do
        echo
        echo "PATH=$p"
        if [[ -e "$p" ]]; then
            ls -ld "$p"
            if [[ -f "$p" ]]; then sha256sum "$p"; fi
        else
            echo MISSING
        fi
    done

    echo
    echo "=== MENU STATIC CHECKS ==="
    bash -n "$ROOT/bin/pixel-tensor" &&
        echo "MENU_BASH_SYNTAX=PASS"
    head -n 1 "$ROOT/bin/pixel-tensor"
    grep -nE 'RUNTIME_PLATFORM|detect_platform|apt-get|pkg install|remote_slug|CREATE PR|MERGE PR' \
        "$ROOT/bin/pixel-tensor" || true

    echo
    echo "=== VALIDATION EVIDENCE DISCOVERY ==="
    find "$HOME" -maxdepth 3 -type f \
        \( -iname '*candidate*v2*readonly*.txt' \
        -o -iname '*readonly*enforcement*.txt' \
        -o -iname '*candidate*v2*readonly*.log' \
        -o -iname '*readonly*enforcement*.log' \) \
        -print 2>/dev/null || true

    echo
    echo "=== CANDIDATE TEST SCRIPT DISCOVERY ==="
    find "$HOME" -maxdepth 2 -type f \
        -iname '*candidate*v2*readonly*.sh' -print 2>/dev/null || true

    echo
    echo "=== SAFETY BOUNDARIES ==="
    echo "INDEXER_EXECUTED=NO"
    echo "MANAGER_EXECUTED=NO"
    echo "CANDIDATE_EXECUTED=NO"
    echo "DATABASE_OPENED=NO"
    echo "DATABASE_MODIFIED=NO"
    echo "PACKAGE_INSTALL=NO"
    echo "GIT_NETWORK_WRITE=NO"
    echo "DEVICE_WRITE_FLASH_REBOOT=NO"

    echo
    echo "AUDIT_COMPLETE"
} | tee "$REPORT"

echo
echo "REPORT=$REPORT"

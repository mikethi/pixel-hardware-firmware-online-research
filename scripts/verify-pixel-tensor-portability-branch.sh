#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
BASE="platform/bootstrap"
FEATURE="feature/termux-wsl-portability"

cd "$ROOT"

[[ "$(git branch --show-current)" == "$FEATURE" ]] || {
    echo "Not on expected feature branch."
    exit 1
}

git show-ref --verify --quiet "refs/heads/$BASE" || {
    echo "Bootstrap branch missing."
    exit 1
}

echo "=== BASELINE ==="
git rev-parse "$BASE"

echo
echo "=== FEATURE ==="
git rev-parse HEAD

echo
echo "=== MENU SYNTAX ==="
bash -n bin/pixel-tensor
echo PASS

echo
echo "=== DIFF VALIDATION ==="
git diff --check
echo PASS

echo
echo "=== FEATURE DIFF SUMMARY ==="
git diff --stat "$BASE"...HEAD
git diff --stat

echo
echo "=== FEATURE CONTENT ==="
git diff "$BASE" -- bin/pixel-tensor docs/PORTABILITY.md

echo
echo "=== WORKTREE ==="
git status --short --branch

echo
echo "No commit or push performed."

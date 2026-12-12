#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
cd "$ROOT"

echo "=== BRANCH AND COMMIT ==="
git branch --show-current
git rev-parse HEAD
git rev-parse platform/bootstrap

echo
echo "=== WORKTREE ==="
git status --short --branch

echo
echo "=== MENU VALIDATION ==="
bash -n bin/pixel-tensor
git diff --check
head -n 1 bin/pixel-tensor
grep -nE 'detect_platform|RUNTIME_PLATFORM|remote_slug|url_to_slug|gh pr create|gh pr merge|apt-get install|pkg install' bin/pixel-tensor

echo
echo "=== PORTABILITY PATH CONFIG ==="
cat config/paths.conf

echo
echo "=== PUSH ALLOWLIST ==="
if [[ -f config/authorized-push-slugs.txt ]]; then
    cat config/authorized-push-slugs.txt
else
    echo "MISSING"
fi

echo
echo "=== HARD-CODED TERMUX PATH SCAN ==="
if grep -nE '/data/data/com\.termux|/data/user/0/com\.termux' \
    bin/pixel-tensor config/paths.conf; then
    echo "REVIEW_REQUIRED: Termux-specific paths remain."
else
    echo "No hard-coded Termux paths in menu or path config."
fi

echo
echo "=== OPTIONAL STATIC ANALYZER ==="
if command -v shellcheck >/dev/null 2>&1; then
    shellcheck bin/pixel-tensor
else
    echo "shellcheck not installed; no installation attempted."
fi

echo
echo "=== DIFF SUMMARY ==="
git diff --stat
git diff --name-only

echo
echo "REVIEW_COMPLETE — NO FILES MODIFIED"

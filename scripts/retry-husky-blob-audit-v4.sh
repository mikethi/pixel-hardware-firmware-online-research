#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-hardware-firmware-online-research"
FAILED_RUN="$ROOT/run-lineage-audit-v4-20261212T083128Z"
REQUESTS="$FAILED_RUN/reports/candidate-blob-requests.tsv"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/run-lineage-audit-v4-retry-$STAMP"

mkdir -p "$OUT/sources/github-blobs" "$OUT/reports" "$OUT/logs"

LOG="$OUT/logs/retry-terminal.txt"
exec > >(tee -a "$LOG") 2>&1

# Preserve the actual executable search path.
ORIGINAL_PATH="$PATH"

for tool in date curl python3 find sort xargs sha256sum; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "MISSING_TOOL=$tool"
        exit 2
    }
done

[[ -s "$REQUESTS" ]] || {
    echo "REQUEST_FILE_MISSING=$REQUESTS"
    exit 3
}

PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

echo "HUSKY ZUMA BLOB AUDIT RETRY"
echo "OUTPUT=$OUT"
echo "SOURCE_REQUESTS=$REQUESTS"
echo "READ_ONLY=YES"
echo "NO_DEVICE_WRITES=YES"
echo "NO_REPOSITORY_MUTATIONS=YES"
echo "NO_GIT_OPERATIONS=YES"

cp -p "$REQUESTS" "$OUT/sources/candidate-blob-requests.tsv"

: > "$OUT/reports/candidate-blob-audit.tsv"

COUNT=0
PASS=0
FAIL=0

# IMPORTANT: CANDIDATE_PATH is not the shell's PATH variable.
while IFS=$'\t' read -r REPO CANDIDATE_PATH SHA; do
    [[ -n "$REPO" && -n "$SHA" ]] || continue

    SAFE_REPO="${REPO//\//_}"
    JSON="$OUT/sources/github-blobs/$SAFE_REPO-$SHA.json"
    BODY="$OUT/sources/github-blobs/$SAFE_REPO-$SHA.content"

    blob_http="$(
        curl -L -sS --connect-timeout 15 --max-time 120 \
          -H 'Accept: application/vnd.github+json' \
          -o "$JSON" -w '%{http_code}' \
          "https://api.github.com/repos/$REPO/git/blobs/$SHA" || true
    )"

    VERIFY="NOT_RETRIEVED"

    if [[ "$blob_http" == "200" ]]; then
        VERIFY="$(python3 - "$JSON" "$BODY" "$SHA" <<'PY'
import base64,hashlib,json,sys

obj=json.load(open(sys.argv[1]))
data=base64.b64decode(obj["content"])

actual=hashlib.sha1(
    b"blob "+str(len(data)).encode()+b"\0"+data
).hexdigest()

with open(sys.argv[2],"wb") as f:
    f.write(data)

print("PASS" if actual==sys.argv[3] else "MISMATCH")
PY
)"
    fi

    printf '%s\t%s\t%s\t%s\t%s\n' \
      "$REPO" "$CANDIDATE_PATH" "$SHA" "$blob_http" "$VERIFY" \
      >> "$OUT/reports/candidate-blob-audit.tsv"

    COUNT=$((COUNT + 1))

    if [[ "$VERIFY" == "PASS" ]]; then
        PASS=$((PASS + 1))
    else
        FAIL=$((FAIL + 1))
    fi

    echo "BLOB=$COUNT REPO=$REPO PATH=$CANDIDATE_PATH HTTP=$blob_http VERIFY=$VERIFY"

done < "$REQUESTS"

printf 'requested=%s\nverified_pass=%s\nnot_verified_or_mismatch=%s\n' \
    "$COUNT" "$PASS" "$FAIL" \
    > "$OUT/reports/audit-summary.txt"

# Confirm PATH was not altered by the candidate loop.
if [[ "$PATH" != "$ORIGINAL_PATH" ]]; then
    echo "PATH_INTEGRITY=FAIL"
    exit 4
fi

echo "PATH_INTEGRITY=PASS"

find "$OUT/sources" "$OUT/reports" -type f \
    ! -name 'audit-sha256-manifest.txt' -print0 |
    sort -z |
    xargs -0 -r sha256sum \
    > "$OUT/reports/audit-sha256-manifest.txt"

echo
echo "===== RETRY SUMMARY ====="
cat "$OUT/reports/audit-summary.txt"
echo "OUTPUT=$OUT"
echo "BLOB_AUDIT=$OUT/reports/candidate-blob-audit.tsv"
echo "MANIFEST=$OUT/reports/audit-sha256-manifest.txt"
echo "===== RETRY COMPLETE ====="

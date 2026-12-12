#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="$ROOT/reports/device-index-audit-$STAMP.txt"
mkdir -p "$ROOT/reports"

exec > >(tee -a "$REPORT") 2>&1
export PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

echo "PIXEL TENSOR DEVICE INDEX AUDIT"
echo "UTC=$STAMP"
echo "ROOT=$ROOT"
echo "MODE=READ ONLY"
echo "No indexing, evidence copying, source modification, staging, committing, or pushing."

cd "$ROOT"

failures=0
warnings=0

pass() { printf 'PASS: %s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*"; failures=$((failures+1)); }
warn() { printf 'WARN: %s\n' "$*"; warnings=$((warnings+1)); }

echo
echo "===== GIT STATE ====="
git status --short --branch
git branch --show-current
git rev-parse HEAD
git remote -v

echo
echo "===== EXPECTED FILES ====="
for f in \
  config/device-catalog.tsv \
  config/comparison-dimensions.tsv \
  config/indexer-capabilities.tsv \
  indexer/comparison/build-comparison-plan.py \
  reports/comparison-plans/pairwise-comparison-plan.tsv \
  reports/comparison-plans/husky-baseline-plan.tsv
do
  if [[ -f "$f" ]]; then
    pass "$f exists"
    stat -c 'SIZE=%s MODE=%a FILE=%n' "$f"
    sha256sum "$f"
  else
    fail "$f missing"
  fi
done

echo
echo "===== CATALOG STRUCTURE ====="
python3 - <<'PY'
import csv
from pathlib import Path

root = Path(".")
files = {
    "devices": root / "config/device-catalog.tsv",
    "dimensions": root / "config/comparison-dimensions.tsv",
    "capabilities": root / "config/indexer-capabilities.tsv",
}

tables = {}
for name, path in files.items():
    if not path.is_file():
        print(f"FAIL {name}: missing")
        continue
    with path.open(newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    tables[name] = rows
    print(f"{name.upper()}_ROWS={len(rows)}")
    if not rows:
        print(f"FAIL {name}: empty")
        continue
    fields = list(rows[0])
    print(f"{name.upper()}_COLUMNS={fields}")
    if any(not str(v).strip() for row in rows for v in row.values()):
        print(f"WARN {name}: blank field(s) found")

devices = tables.get("devices", [])
if devices:
    fields = devices[0].keys()
    id_field = next((x for x in fields if x.lower() in
                     ("device", "device_id", "id", "codename")), None)
    if not id_field:
        print("FAIL device catalog: no recognizable identifier column")
    else:
        ids = [r[id_field].strip() for r in devices]
        duplicates = sorted({x for x in ids if ids.count(x) > 1})
        print(f"DEVICE_ID_FIELD={id_field}")
        print(f"DEVICE_COUNT={len(ids)}")
        print(f"UNIQUE_DEVICE_IDS={len(set(ids))}")
        print(f"DUPLICATE_DEVICE_IDS={duplicates}")
        if duplicates:
            print("FAIL duplicate device identifiers")
        else:
            print("PASS unique device identifiers")

dimensions = tables.get("dimensions", [])
if dimensions:
    fields = dimensions[0].keys()
    id_field = next((x for x in fields if x.lower() in
                     ("dimension", "dimension_id", "id", "name", "key")), None)
    if id_field:
        ids = [r[id_field].strip() for r in dimensions]
        print(f"DIMENSION_ID_FIELD={id_field}")
        print(f"DIMENSION_COUNT={len(ids)}")
        print(f"UNIQUE_DIMENSIONS={len(set(ids))}")
        if len(ids) != len(set(ids)):
            print("FAIL duplicate dimension identifiers")
        else:
            print("PASS unique dimension identifiers")
    else:
        print("WARN no recognizable dimension identifier column")

print("CATALOG_AUDIT_COMPLETE")
PY

echo
echo "===== COMPARISON PLAN INTEGRITY ====="
python3 - <<'PY'
import csv
from pathlib import Path

paths = [
    Path("reports/comparison-plans/pairwise-comparison-plan.tsv"),
    Path("reports/comparison-plans/husky-baseline-plan.tsv"),
]

for path in paths:
    print(f"\nPLAN={path}")
    if not path.is_file():
        print("FAIL missing")
        continue
    with path.open(newline="", encoding="utf-8") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    print(f"ROWS={len(rows)}")
    if not rows:
        print("FAIL empty")
        continue
    print(f"COLUMNS={list(rows[0])}")
    blank = sum(
        1 for row in rows
        if any(not str(value).strip() for value in row.values())
    )
    print(f"ROWS_WITH_BLANK_FIELDS={blank}")
    if blank:
        print("WARN blank fields present")
    else:
        print("PASS no blank fields")
    for field in rows[0]:
        vals = [r[field] for r in rows]
        if field.lower() in ("pair_id", "comparison_id", "dimension_id"):
            print(f"UNIQUE_{field.upper()}={len(set(vals))}")
    print("PLAN_READ_COMPLETE")
PY

echo
echo "===== PLANNER STATIC VALIDATION ====="
PLANNER="indexer/comparison/build-comparison-plan.py"
if [[ -f "$PLANNER" ]]; then
  python3 -m py_compile "$PLANNER" &&
    pass "planner compiles" || fail "planner compilation failed"
  grep -nE 'open\\(|write_text|write_bytes|unlink|remove\\(|rmtree|copy2|copyfile|rename\\(|replace\\(' \
    "$PLANNER" || true
  echo "Review the above file operations; compilation alone does not prove read-only behavior."
else
  fail "planner missing"
fi

echo
echo "===== EVIDENCE TREE INVENTORY ====="
if [[ -d evidence ]]; then
  find evidence -type f -print0 |
    sort -z |
    while IFS= read -r -d '' f; do
      stat -c 'FILE=%n SIZE=%s MODE=%a' "$f"
      sha256sum "$f"
    done
  echo "EVIDENCE_FILE_COUNT=$(find evidence -type f | wc -l)"
else
  warn "evidence directory missing"
fi

echo
echo "===== SOURCE REFERENCE REVIEW ====="
grep -RInE \
  'source|provenance|reference|url|commit|sha256|baseline|confirmed|hypothesis|not.established' \
  config/device-catalog.tsv \
  config/comparison-dimensions.tsv \
  config/indexer-capabilities.tsv \
  docs/indexing \
  2>/dev/null || true

echo
echo "===== EXISTING INTEGRATION REPORT ====="
LATEST="$(find reports -maxdepth 1 -type f \
  -name 'device-index-integration-*.txt' -print | sort | tail -n 1)"
if [[ -n "$LATEST" ]]; then
  echo "REPORT=$LATEST"
  grep -nE 'DEVICE_COUNT|UNIQUE_DEVICE_PAIRS|DIMENSIONS|PAIR_DIMENSION_ROWS|VALIDATION|No indexing|No evidence|No Git' \
    "$LATEST" || true
else
  warn "integration report not found"
fi

echo
echo "===== FINAL STATE ====="
git status --short --branch
git diff --check && pass "tracked diff whitespace check" ||
  fail "tracked diff whitespace check"
git diff --stat
git ls-files --others --exclude-standard

echo
echo "AUDIT_FAILURES=$failures"
echo "AUDIT_WARNINGS=$warnings"
echo "AUDIT_REPORT=$REPORT"
echo "READ_ONLY_AUDIT_COMPLETE"
echo "No indexing was launched."
echo "No evidence was copied or modified."
echo "No Git files were staged, committed, or pushed."

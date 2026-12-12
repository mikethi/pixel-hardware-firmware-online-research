#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-hardware-firmware-online-research"
RUN="$ROOT/run-corrective-v2-20261212T081826Z"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/run-audit-v3-$STAMP"

mkdir -p "$OUT/sources" "$OUT/reports"

export PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

fail() { echo "FATAL: $*" >&2; exit 1; }

[[ -s "$RUN/reports/candidate-reconciliation.tsv" ]] ||
    fail "Reconciliation file missing."

echo "HUSKY CANDIDATE AUDIT V3"
echo "SOURCE_RUN=$RUN"
echo "OUTPUT=$OUT"
echo "READ_ONLY=YES"
echo "NO_DEVICE_WRITES=YES"
echo "NO_REPOSITORY_MUTATIONS=YES"

# Preserve the exact v2 candidate list.
cp -p "$RUN/reports/husky-zuma-review-candidates.tsv" \
    "$OUT/reports/husky-zuma-review-candidates.tsv"

# Show the actual 19 records with their provenance fields.
python3 - "$OUT/reports/husky-zuma-review-candidates.tsv" \
    "$OUT/reports/husky-zuma-candidate-detail.txt" <<'PY'
import csv,sys
from pathlib import Path

src,dest=Path(sys.argv[1]),Path(sys.argv[2])
with src.open(newline="") as f:
    rows=list(csv.DictReader(f,delimiter="\t"))

with dest.open("w") as f:
    for i,r in enumerate(rows,1):
        f.write(f"\nCANDIDATE {i}\n")
        for k in (
            "implementation_id","repository","source_path",
            "artifact_type","git_blob_sha","device_name_match",
            "evidence_status","reconciliation_class",
            "rollback_action","reconciliation_reason"
        ):
            f.write(f"{k}={r.get(k,'')}\n")

print("CANDIDATES",len(rows))
print("DETAIL_FILE",dest)
PY

cat "$OUT/reports/husky-zuma-candidate-detail.txt"

# Inspect whether each recursive tree is complete.
python3 - "$RUN/sources" "$OUT/reports/tree-completeness.tsv" <<'PY'
import json,sys
from pathlib import Path

src=Path(sys.argv[1])
out=Path(sys.argv[2])

with out.open("w") as f:
    f.write("file\tparse_status\ttruncated\tentry_count\tcommit_sha\n")
    for p in sorted(src.glob("*recursive-tree.json")):
        try:
            d=json.loads(p.read_text())
            f.write("\t".join([
                p.name,"PARSED",str(bool(d.get("truncated",False))),
                str(len(d.get("tree",[]))),d.get("sha","")
            ])+"\n")
        except Exception as e:
            f.write(f"{p.name}\tPARSE_ERROR\tunknown\t0\t{e}\n")

print(out.read_text())
PY

# Parse the AOSP Gitiles JSON response.
GITILES="$RUN/sources/aosp-device-google-shusky-tree.json"
if [[ -s "$GITILES" ]]; then
python3 - "$GITILES" "$OUT/reports/aosp-shusky-tree-summary.txt" <<'PY'
import json,sys
from pathlib import Path

raw=Path(sys.argv[1]).read_text()
raw=raw.lstrip()
if raw.startswith(")]}'"):
    raw=raw.split("\n",1)[1]

data=json.loads(raw)
out=Path(sys.argv[2])

with out.open("w") as f:
    f.write("AOSP_DEVICE_GOOGLE_SHUSKY_TREE\n")
    f.write(f"TREE_ID={data.get('id','')}\n")
    for entry in data.get("entries",[]):
        f.write(
            f"{entry.get('type','')}\t"
            f"{entry.get('name','')}\t"
            f"{entry.get('id','')}\n"
        )

print(out.read_text())
PY
else
    echo "AOSP_GITILES_CAPTURE_MISSING"
fi

# Correct postmarketOS host: its official project moved here.
# Query metadata first, then retrieve only the repository tree.
BASE="https://gitlab.postmarketos.org"
PROJECT="postmarketOS%2Fpmaports"

status="$(curl -L -sS --connect-timeout 15 --max-time 120 \
    -o "$OUT/sources/postmarketos-project.json" \
    -w '%{http_code}' \
    "$BASE/api/v4/projects/$PROJECT" || true)"

echo "POSTMARKETOS_PROJECT_HTTP=$status"

if [[ "$status" == "200" ]]; then
    python3 - "$OUT/sources/postmarketos-project.json" \
        "$OUT/reports/postmarketos-project-summary.txt" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
with open(sys.argv[2],"w") as f:
    for k in ("id","path_with_namespace","default_branch",
              "web_url","last_activity_at","archived"):
        f.write(f"{k}={d.get(k)}\n")
print(open(sys.argv[2]).read())
PY

    BRANCH="$(python3 - "$OUT/sources/postmarketos-project.json" <<'PY'
import json,sys
print(json.load(open(sys.argv[1])).get("default_branch") or "master")
PY
)"
    ENCODED_BRANCH="$(python3 - "$BRANCH" <<'PY'
import sys,urllib.parse
print(urllib.parse.quote(sys.argv[1],safe=""))
PY
)"

    tree_status="$(curl -L -sS --connect-timeout 15 --max-time 180 \
        -o "$OUT/sources/postmarketos-tree-page1.json" \
        -w '%{http_code}' \
        "$BASE/api/v4/projects/$PROJECT/repository/tree?recursive=true&per_page=100&page=1&ref=$ENCODED_BRANCH" || true)"

    echo "POSTMARKETOS_TREE_HTTP=$tree_status"
else
    echo "POSTMARKETOS_METADATA_UNAVAILABLE"
fi

# Hash the audit artifacts.
find "$OUT/sources" "$OUT/reports" -type f \
    ! -name 'audit-sha256-manifest.txt' \
    -print0 | sort -z | xargs -0 -r sha256sum \
    > "$OUT/reports/audit-sha256-manifest.txt"

echo
echo "===== AUDIT OUTPUT ====="
echo "$OUT"
echo "===== AUDIT COMPLETE ====="

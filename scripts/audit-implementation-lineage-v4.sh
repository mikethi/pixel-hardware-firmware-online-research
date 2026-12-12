#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-hardware-firmware-online-research"
SOURCE_RUN="$ROOT/run-corrective-v2-20261212T081826Z"
CANDIDATES="$ROOT/run-audit-v3-20261212T082741Z/reports/husky-zuma-review-candidates.tsv"

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/run-lineage-audit-v4-$STAMP"

mkdir -p "$OUT/sources/nura" "$OUT/sources/github-blobs" \
         "$OUT/reports" "$OUT/logs"

LOG="$OUT/logs/lineage-audit-terminal.txt"
exec > >(tee -a "$LOG") 2>&1

PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

echo "IMPLEMENTATION LINEAGE AUDIT V4"
echo "OUTPUT=$OUT"
echo "READ_ONLY=YES"
echo "NO_DEVICE_WRITES=YES"
echo "NO_REPOSITORY_MUTATIONS=YES"
echo "NO_GIT_OPERATIONS=YES"
echo "NO_PROPRIETARY_FIRMWARE_DOWNLOADS=YES"

for tool in curl python3 sha1sum sha256sum; do
    command -v "$tool" >/dev/null || {
        echo "MISSING_TOOL=$tool"
        exit 2
    }
done

[[ -s "$CANDIDATES" ]] || {
    echo "CANDIDATE_INPUT_MISSING=$CANDIDATES"
    exit 3
}

# Preserve and hash the exact input candidate file.
cp -p "$CANDIDATES" "$OUT/sources/husky-zuma-review-candidates.tsv"
sha256sum "$CANDIDATES" "$OUT/sources/husky-zuma-review-candidates.tsv" \
    > "$OUT/reports/candidate-input-integrity.txt"

# Explicit project lineage classification.
cat > "$OUT/reports/implementation-lineage.tsv" <<'EOF'
implementation_id	display_name	lineage_parent	relationship	project_repository	source_host	git_default_branch	branch_type	evidence_status
IMPL:POSTMARKETOS	postmarketOS		LEGACY_PROJECT_IDENTITY	https://gitlab.com/postmarketOS/pmaports	gitlab.com		historical_identity	SUPPORTED
IMPL:NURA_PMAPORTS	Nura (formerly postmarketOS)	IMPL:POSTMARKETOS	OFFICIAL_PROJECT_CONTINUATION	https://gitlab.nura.eco/nura/pmaports	gitlab.postmarketos.org		main	implementation_lineage_branch	SUPPORTED
EOF

# Machine-readable lineage note: "branch" here means a project lineage
# branch, not a Git branch or a claim about Git ancestry.
cat > "$OUT/reports/lineage-classification.txt" <<'EOF'
LINEAGE_CLASSIFICATION
IMPL:NURA_PMAPORTS is classified as the continuing project identity
of IMPL:POSTMARKETOS, following the project move/rebrand.

The term "implementation lineage branch" describes the research taxonomy.
It does not mean a Git branch, fork relationship, or verified commit ancestry.

The live Git default branch is recorded independently from the lineage.
The project identity and relationship are recorded as SUPPORTED, not as
proof that every historical postmarketOS device port remains maintained.
EOF

# Resolve the Nura project through the old official API host, which may
# redirect. Preserve both requested and final response metadata.
API_BASE="https://gitlab.postmarketos.org/api/v4"
PROJECT_PATH="postmarketOS%2Fpmaports"
PROJECT_JSON="$OUT/sources/nura/project.json"
PROJECT_HEADERS="$OUT/sources/nura/project.headers"

project_http="$(
    curl -L -sS --connect-timeout 15 --max-time 120 \
      -D "$PROJECT_HEADERS" -o "$PROJECT_JSON" \
      -w '%{http_code}' \
      "$API_BASE/projects/$PROJECT_PATH" || true
)"
echo "NURA_PROJECT_HTTP=$project_http"

if [[ "$project_http" != "200" ]]; then
    echo "NURA_PROJECT_METADATA_UNAVAILABLE"
    exit 4
fi

python3 - "$PROJECT_JSON" "$OUT/reports/nura-project-summary.txt" <<'PY'
import json,sys
d=json.load(open(sys.argv[1]))
keys=("id","name","path_with_namespace","default_branch","web_url",
      "last_activity_at","archived","visibility")
with open(sys.argv[2],"w") as f:
    f.write("requested_project=postmarketOS/pmaports\n")
    for k in keys:
        f.write(f"{k}={d.get(k)}\n")
print(open(sys.argv[2]).read())
PY

PROJECT_ID="$(python3 - "$PROJECT_JSON" <<'PY'
import json,sys
print(json.load(open(sys.argv[1]))["id"])
PY
)"
DEFAULT_BRANCH="$(python3 - "$PROJECT_JSON" <<'PY'
import json,sys
print(json.load(open(sys.argv[1])).get("default_branch") or "main")
PY
)"

# Resolve the mutable default branch to an immutable commit SHA.
BRANCH_ENCODED="$(python3 - "$DEFAULT_BRANCH" <<'PY'
import sys,urllib.parse
print(urllib.parse.quote(sys.argv[1],safe=""))
PY
)"

BRANCH_JSON="$OUT/sources/nura/default-branch.json"
branch_http="$(
    curl -L -sS --connect-timeout 15 --max-time 120 \
      -o "$BRANCH_JSON" -w '%{http_code}' \
      "$API_BASE/projects/$PROJECT_ID/repository/branches/$BRANCH_ENCODED" || true
)"
echo "NURA_BRANCH_HTTP=$branch_http"

if [[ "$branch_http" != "200" ]]; then
    echo "NURA_BRANCH_RESOLUTION_FAILED"
    exit 5
fi

COMMIT_SHA="$(python3 - "$BRANCH_JSON" <<'PY'
import json,sys
print(json.load(open(sys.argv[1]))["commit"]["id"])
PY
)"
echo "NURA_DEFAULT_BRANCH=$DEFAULT_BRANCH"
echo "NURA_IMMUTABLE_COMMIT=$COMMIT_SHA"

printf 'project_id=%s\ndefault_branch=%s\ncommit_sha=%s\n' \
    "$PROJECT_ID" "$DEFAULT_BRANCH" "$COMMIT_SHA" \
    > "$OUT/reports/nura-revision.txt"

# Fetch every page of the recursive tree at the immutable commit.
PAGE=1
MAX_PAGES=1000
: > "$OUT/reports/nura-tree-page-status.tsv"
: > "$OUT/sources/nura/tree-all.jsonl"

while (( PAGE <= MAX_PAGES )); do
    BODY="$OUT/sources/nura/tree-page-$PAGE.json"
    HEADERS="$OUT/sources/nura/tree-page-$PAGE.headers"

    http="$(
        curl -L -sS --connect-timeout 15 --max-time 180 \
          -D "$HEADERS" -o "$BODY" -w '%{http_code}' \
          "$API_BASE/projects/$PROJECT_ID/repository/tree?recursive=true&per_page=100&page=$PAGE&ref=$COMMIT_SHA" \
          || true
    )"

    echo "NURA_TREE_PAGE=$PAGE HTTP=$http"
    printf '%s\t%s\n' "$PAGE" "$http" \
        >> "$OUT/reports/nura-tree-page-status.tsv"

    [[ "$http" == "200" ]] || break

    python3 - "$BODY" "$OUT/sources/nura/tree-all.jsonl" <<'PY'
import json,sys
data=json.load(open(sys.argv[1]))
with open(sys.argv[2],"a") as f:
    for item in data:
        f.write(json.dumps(item,sort_keys=True)+"\n")
print("PAGE_ENTRIES",len(data))
PY

    # GitLab pagination header; stop when no next page is advertised.
    NEXT="$(awk 'BEGIN{IGNORECASE=1}
        /^x-next-page:/ {
            gsub("\r","",$2);
            print $2
        }' "$HEADERS" | tail -n 1)"

    if [[ -z "$NEXT" ]]; then
        echo "NURA_TREE_PAGINATION_COMPLETE=YES"
        break
    fi

    PAGE="$NEXT"
done

if (( PAGE > MAX_PAGES )); then
    echo "NURA_TREE_PAGE_LIMIT_REACHED"
fi

python3 - "$OUT/sources/nura/tree-all.jsonl" \
          "$OUT/reports/nura-device-port-candidates.tsv" \
          "$OUT/reports/nura-tree-summary.txt" <<'PY'
import json,sys
src,out,summary=sys.argv[1:]
items=[]
with open(src) as f:
    for line in f:
        if line.strip():
            items.append(json.loads(line))

terms=("google","pixel","husky","shiba","zuma","tensor",
       "akita","oriole","raven","gs101","gs201","gs301")
matches=[]
for x in items:
    path=x.get("path","")
    low=path.lower()
    if any(t in low for t in terms):
        matches.append(x)

with open(out,"w") as f:
    f.write("type\tpath\tid\tmode\n")
    for x in matches:
        f.write("{}\t{}\t{}\t{}\n".format(
            x.get("type",""),x.get("path",""),
            x.get("id",""),x.get("mode","")))

with open(summary,"w") as f:
    f.write(f"tree_entries={len(items)}\n")
    f.write(f"device_keyword_matches={len(matches)}\n")
    f.write("filter=path keyword candidates only; not device association proof\n")

print(open(summary).read())
PY

# Resolve current immutable commits for the two Omamobile repositories,
# then retrieve each candidate blob by its recorded Git blob SHA.
python3 - "$OUT/sources/husky-zuma-review-candidates.tsv" \
          "$OUT/reports/candidate-repositories.txt" <<'PY'
import csv,sys
seen=set()
with open(sys.argv[1],newline="") as f:
    for row in csv.DictReader(f,delimiter="\t"):
        repo=row.get("repository","").strip()
        if repo:
            seen.add(repo)
with open(sys.argv[2],"w") as f:
    for repo in sorted(seen):
        f.write(repo+"\n")
print("CANDIDATE_REPOSITORIES",len(seen))
PY

: > "$OUT/reports/github-repository-revisions.tsv"
: > "$OUT/reports/candidate-blob-audit.tsv"

while IFS= read -r REPO; do
    [[ -n "$REPO" ]] || continue

    SAFE_REPO="${REPO//\//_}"
    META="$OUT/sources/github-blobs/$SAFE_REPO-repository.json"

    meta_http="$(
        curl -L -sS --connect-timeout 15 --max-time 120 \
          -o "$META" -w '%{http_code}' \
          "https://api.github.com/repos/$REPO" || true
    )"
    echo "GITHUB_REPO=$REPO HTTP=$meta_http"

    if [[ "$meta_http" != "200" ]]; then
        printf '%s\t%s\t%s\n' "$REPO" "$meta_http" "UNRESOLVED" \
          >> "$OUT/reports/github-repository-revisions.tsv"
        continue
    fi

    DEFAULT="$(python3 - "$META" <<'PY'
import json,sys
print(json.load(open(sys.argv[1])).get("default_branch") or "main")
PY
)"

    COMMIT_JSON="$OUT/sources/github-blobs/$SAFE_REPO-default-branch-commit.json"
    commit_http="$(
        curl -L -sS --connect-timeout 15 --max-time 120 \
          -o "$COMMIT_JSON" -w '%{http_code}' \
          "https://api.github.com/repos/$REPO/commits/$DEFAULT" || true
    )"

    SHA=""
    if [[ "$commit_http" == "200" ]]; then
        SHA="$(python3 - "$COMMIT_JSON" <<'PY'
import json,sys
print(json.load(open(sys.argv[1])).get("sha",""))
PY
)"
    fi

    printf '%s\t%s\t%s\t%s\n' "$REPO" "$DEFAULT" "$commit_http" "$SHA" \
      >> "$OUT/reports/github-repository-revisions.tsv"
done < "$OUT/reports/candidate-repositories.txt"

# Blob retrieval is performed by immutable Git blob SHA. The SHA is
# independently recalculated from the returned bytes before acceptance.
python3 - "$OUT/sources/husky-zuma-review-candidates.tsv" \
          "$OUT/reports/candidate-blob-requests.tsv" <<'PY'
import csv,sys
with open(sys.argv[1],newline="") as f, open(sys.argv[2],"w") as o:
    for row in csv.DictReader(f,delimiter="\t"):
        repo=row.get("repository","").strip()
        sha=row.get("git_blob_sha","").strip()
        path=row.get("source_path","").strip()
        if repo and sha:
            o.write(f"{repo}\t{path}\t{sha}\n")
PY

while IFS=$'\t' read -r REPO PATH SHA; do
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
actual=hashlib.sha1(b"blob "+str(len(data)).encode()+b"\0"+data).hexdigest()
open(sys.argv[2],"wb").write(data)
print("PASS" if actual==sys.argv[3] else "MISMATCH")
PY
)"
    fi

    printf '%s\t%s\t%s\t%s\t%s\n' \
      "$REPO" "$PATH" "$SHA" "$blob_http" "$VERIFY" \
      >> "$OUT/reports/candidate-blob-audit.tsv"

    echo "CANDIDATE_BLOB repo=$REPO path=$PATH http=$blob_http verify=$VERIFY"
done < "$OUT/reports/candidate-blob-requests.tsv"

# Hash all captured evidence, excluding the manifest itself.
find "$OUT/sources" "$OUT/reports" -type f \
    ! -name 'audit-sha256-manifest.txt' -print0 |
    sort -z |
    xargs -0 -r sha256sum \
    > "$OUT/reports/audit-sha256-manifest.txt"

echo
echo "===== FINAL SUMMARY ====="
echo "OUTPUT=$OUT"
echo "LINEAGE=IMPL:NURA_PMAPORTS -> IMPL:POSTMARKETOS"
echo "LINEAGE_RELATIONSHIP=OFFICIAL_PROJECT_CONTINUATION"
echo "GIT_DEFAULT_BRANCH=$DEFAULT_BRANCH"
echo "GIT_COMMIT=$COMMIT_SHA"
echo "DEVICE_CANDIDATE_BLOBS=$OUT/reports/candidate-blob-audit.tsv"
echo "NURA_DEVICE_PORT_CANDIDATES=$OUT/reports/nura-device-port-candidates.tsv"
echo "READ_ONLY=YES"
echo "===== AUDIT COMPLETE ====="

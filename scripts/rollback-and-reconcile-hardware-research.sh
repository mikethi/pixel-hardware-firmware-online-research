#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

OLD_RUN="${1:-$HOME/pixel-hardware-firmware-online-research/run-20261212T080928Z}"
ROOT="$HOME/pixel-hardware-firmware-online-research"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/run-corrective-$STAMP"
mkdir -p "$OUT/sources" "$OUT/reports"

LOG="$OUT/corrective-run.txt"
exec > >(tee -a "$LOG") 2>&1
export PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

echo "ONLINE HARDWARE / FIRMWARE CORRECTIVE RECONCILIATION"
echo "UTC=$STAMP"
echo "OLD_RUN=$OLD_RUN"
echo "NEW_RUN=$OUT"
echo "MODE=READ_ONLY_SOURCE_RETRIEVAL_AND_DERIVED_CLASSIFICATION"
echo "ROLLBACK=NON_DESTRUCTIVE"
echo "No source repositories, devices, or prior reports will be modified."

fail() { echo "FATAL: $*" >&2; exit 1; }

command -v curl >/dev/null || fail "curl is required; no packages will be installed."
command -v python3 >/dev/null || fail "python3 is required; no packages will be installed."
[[ -d "$OLD_RUN" ]] || fail "Previous run directory not found: $OLD_RUN"
[[ -s "$OLD_RUN/reports/dts-candidates.tsv" ]] ||
    fail "Previous DTS candidate file missing or empty."
[[ "$OLD_RUN" == "$ROOT/"* ]] ||
    fail "Previous run must be inside $ROOT."

CANDIDATES="$OLD_RUN/reports/dts-candidates.tsv"
echo "OLD_CANDIDATES_SHA256:"
sha256sum "$CANDIDATES"

# Preserve a copy of the original candidate inventory in the new run.
cp -p "$CANDIDATES" "$OUT/reports/original-dts-candidates.tsv"
sha256sum "$OUT/reports/original-dts-candidates.tsv" \
    > "$OUT/reports/original-candidate-copy.sha256"

# Reclassify the old candidate inventory without deleting or rewriting it.
python3 - "$CANDIDATES" "$OUT/reports" <<'PY'
import csv, sys
from pathlib import Path

src, outdir = Path(sys.argv[1]), Path(sys.argv[2])
with src.open(newline="", encoding="utf-8-sig") as f:
    reader = csv.DictReader(f, delimiter="\t")
    fields = reader.fieldnames or []
    rows = list(reader)

if not fields:
    raise SystemExit("ERROR: candidate file has no TSV header")

path_fields = ("path", "file_path", "candidate_path", "dts_path", "repository_path")
path_field = next((x for x in path_fields if x in fields), None)
if not path_field:
    raise SystemExit("ERROR: cannot identify path column; no rows changed")

impl_field = next((x for x in ("implementation_id", "implementation") if x in fields), None)
sha_field = next((x for x in ("blob_sha", "sha", "object_sha", "blob") if x in fields), None)

review_fields = ["implementation_id", "path", "blob_sha", "classification",
                 "rollback_action", "reason"]
with (outdir / "candidate-reconciliation.tsv").open("w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=review_fields, delimiter="\t")
    w.writeheader()
    for row in rows:
        path = row.get(path_field, "")
        low = path.lower()
        impl = row.get(impl_field, "") if impl_field else ""
        sha = row.get(sha_field, "") if sha_field else ""

        if any(x in low for x in ("husky", "shusky", "zuma", "gs301")):
            cls = "HUSKY_ZUMA_REVIEW_CANDIDATE"
            action = "RETAIN_FOR_TARGETED_REVIEW"
            reason = "Name/path match only; not proof of device mapping or physical hardware."
        elif any(x in low for x in ("gs101", "oriole", "raven")):
            cls = "GS101_COMPARATIVE_REFERENCE"
            action = "KEEP_COMPARATIVE_ONLY"
            reason = "First-generation Tensor reference; not GS301/Husky evidence."
        elif "exynos" in low:
            cls = "UNRELATED_EXYNOS_OR_PLATFORM_REFERENCE"
            action = "EXCLUDE_FROM_HUSKY_ACTIVE_SET"
            reason = "Generic Exynos path does not establish Pixel/Husky hardware association."
        else:
            cls = "UNRESOLVED"
            action = "RETAIN_UNCLASSIFIED"
            reason = "Insufficient path evidence to classify; manual review required."

        w.writerow({
            "implementation_id": impl, "path": path, "blob_sha": sha,
            "classification": cls, "rollback_action": action, "reason": reason
        })

print("INPUT_ROWS", len(rows))
print("PATH_FIELD", path_field)
print("RECONCILIATION_CREATED", outdir / "candidate-reconciliation.tsv")
PY

# Retrieve online repository metadata and recursive tree metadata.
# These are metadata-only requests; no source archive or firmware image is downloaded.
fetch_url() {
    local name="$1" url="$2" dest="$3"
    local code
    code="$(curl --location --silent --show-error \
        --connect-timeout 15 --max-time 120 \
        --retry 2 --retry-delay 2 \
        -H 'Accept: application/vnd.github+json' \
        -H 'X-GitHub-Api-Version: 2022-11-28' \
        -o "$dest" -w '%{http_code}' "$url" 2>"$OUT/sources/${name}.stderr" || true)"
    printf '%s\t%s\t%s\n' "$name" "$code" "$dest" \
        >> "$OUT/reports/fetch-status.tsv"
    if [[ "$code" == "200" ]]; then
        echo "FETCH_OK $name HTTP=$code"
    else
        echo "FETCH_FAILED $name HTTP=$code"
    fi
}

: > "$OUT/reports/fetch-status.tsv"
printf 'source\thttp_status\tfile\n' > "$OUT/reports/fetch-status.tsv"

repos=(
  "derekross/omamobile"
  "derekross/linux-omamobile"
  "postmarketOS/pmaports"
  "torvalds/linux"
  "u-boot/u-boot"
)

for repo in "${repos[@]}"; do
    safe="${repo//\//-}"
    meta="$OUT/sources/github-${safe}-repository.json"
    fetch_url "github-${safe}-repository" \
        "https://api.github.com/repos/$repo" "$meta"

    if [[ -s "$meta" ]] && python3 - "$meta" <<'PY'
import json,sys
try:
    d=json.load(open(sys.argv[1]))
    assert d.get("default_branch")
except Exception:
    raise SystemExit(1)
PY
    then
        branch="$(python3 - "$meta" <<'PY'
import json,sys
print(json.load(open(sys.argv[1]))["default_branch"])
PY
)"
        encoded_branch="$(python3 - "$branch" <<'PY'
import sys,urllib.parse
print(urllib.parse.quote(sys.argv[1], safe=""))
PY
)"
        tree="$OUT/sources/github-${safe}-recursive-tree.json"
        fetch_url "github-${safe}-recursive-tree" \
          "https://api.github.com/repos/$repo/git/trees/$encoded_branch?recursive=1" "$tree"
    else
        echo "REPOSITORY_METADATA_FAILED $repo"
    fi
done

# Recover the missing official AOSP Husky/Shiba device repository tree.
# Gitiles JSON is prefixed with )]}' and is retained exactly as retrieved.
fetch_url "aosp-device-google-shusky-tree" \
  "https://android.googlesource.com/device/google/shusky/+/refs/heads/main/?format=JSON" \
  "$OUT/sources/aosp-device-google-shusky-tree.json"

# Fetch the official public Pixel kernel build documentation page.
fetch_url "google-pixel-kernel-build-docs" \
  "https://source.android.com/docs/setup/build/building-pixel-kernels" \
  "$OUT/sources/google-pixel-kernel-build-docs.html"

# Parse only the retrieved repository trees and retain targeted path candidates.
python3 - "$OUT/sources" "$OUT/reports" <<'PY'
import json, sys
from pathlib import Path

srcdir, outdir = Path(sys.argv[1]), Path(sys.argv[2])
out = outdir / "online-targeted-tree-candidates.tsv"
with out.open("w") as f:
    f.write("source\tpath\tobject_type\tobject_sha\tclassification\t tree_truncated\n".replace(" ", ""))
    for p in sorted(srcdir.glob("github-*-recursive-tree.json")):
        try:
            data=json.loads(p.read_text())
            truncated=bool(data.get("truncated", False))
            for item in data.get("tree", []):
                path=item.get("path","")
                low=path.lower()
                if not any(k in low for k in (
                    "husky","shusky","zuma","gs301","gs101",
                    "oriole","raven","tensor","trusty","aoc",
                    "gsa","firmware","exynos/google"
                )):
                    continue
                if any(k in low for k in ("husky","shusky","zuma","gs301")):
                    cls="HUSKY_ZUMA_REVIEW_CANDIDATE"
                elif any(k in low for k in ("gs101","oriole","raven")):
                    cls="GS101_COMPARATIVE_REFERENCE"
                else:
                    cls="PLATFORM_OR_FIRMWARE_REVIEW"
                f.write("\t".join([
                    p.name, path, item.get("type",""), item.get("sha",""),
                    cls, str(truncated).lower()
                ])+"\n")
        except Exception as e:
            print("TREE_PARSE_WARNING", p.name, str(e))
print("ONLINE_TARGETED_TREE_CANDIDATES", out)
PY

# Hash every retrieved source and generated report.
find "$OUT/sources" "$OUT/reports" -type f \
    ! -name 'source-sha256-manifest.txt' \
    -print0 | sort -z | xargs -0 -r sha256sum \
    > "$OUT/reports/source-sha256-manifest.txt"

echo
echo "===== CORRECTIVE SUMMARY ====="
echo "Previous run preserved: $OLD_RUN"
echo "New corrective run: $OUT"
echo "Original candidate list copied, not altered."
echo "Incorrect Husky associations are excluded only in the derived reconciliation."
echo "GS101 references remain comparative."
echo "No proprietary firmware binaries downloaded."
echo "No device operations, repository modifications, Git operations, or publication."

echo
echo "===== FETCH STATUS ====="
cat "$OUT/reports/fetch-status.tsv"

echo
echo "===== RECONCILIATION COUNTS ====="
python3 - "$OUT/reports/candidate-reconciliation.tsv" <<'PY'
import csv,sys
from collections import Counter
with open(sys.argv[1], newline="") as f:
    rows=list(csv.DictReader(f, delimiter="\t"))
for k,v in sorted(Counter(r["rollback_action"] for r in rows).items()):
    print(f"{k}\t{v}")
print("TOTAL",len(rows))
PY

echo
echo "===== OUTPUT ====="
echo "$OUT"
echo "CORRECTIVE_RUN_COMPLETE"

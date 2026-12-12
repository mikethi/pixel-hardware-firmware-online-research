#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-hardware-firmware-online-research"
OLD="$ROOT/run-20261212T080928Z"
FAILED="$ROOT/run-corrective-20261212T081617Z"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
OUT="$ROOT/run-corrective-v2-$STAMP"

export PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

fail() { echo "FATAL: $*" >&2; exit 1; }

echo "HARDWARE / DEVICE FIRMWARE RECONCILIATION V2"
echo "UTC=$STAMP"
echo "OLD_RUN=$OLD"
echo "FAILED_PARTIAL_RUN=$FAILED"
echo "NEW_RUN=$OUT"
echo "MODE=ONLINE_METADATA_AND_LOCAL_DERIVED_CLASSIFICATION"
echo "ROLLBACK=NON_DESTRUCTIVE"
echo "No original files, repositories, or devices will be modified."

command -v curl >/dev/null || fail "curl unavailable; no packages will be installed."
command -v python3 >/dev/null || fail "python3 unavailable."
command -v sha256sum >/dev/null || fail "sha256sum unavailable."
[[ -s "$OLD/reports/dts-candidates.tsv" ]] || fail "Original candidate TSV missing."
[[ -s "$FAILED/reports/original-dts-candidates.tsv" ]] ||
    fail "Prior backup missing; refusing to proceed."

CANDIDATES="$OLD/reports/dts-candidates.tsv"
BACKUP="$FAILED/reports/original-dts-candidates.tsv"

ORIGINAL_HASH="$(sha256sum "$CANDIDATES" | awk '{print $1}')"
BACKUP_HASH="$(sha256sum "$BACKUP" | awk '{print $1}')"

[[ "$ORIGINAL_HASH" == "$BACKUP_HASH" ]] ||
    fail "Original and backup hashes differ. No reconciliation performed."

mkdir -p "$OUT/sources" "$OUT/reports"

echo "ORIGINAL_SHA256=$ORIGINAL_HASH"
echo "BACKUP_SHA256=$BACKUP_HASH"
echo "SOURCE_INTEGRITY=PASS"

cp -p "$CANDIDATES" "$OUT/reports/original-dts-candidates.tsv"

# Schema-aware reconciliation using the actual TSV column names.
python3 - "$CANDIDATES" "$OUT/reports" <<'PY'
import csv, sys
from pathlib import Path
from collections import Counter

src, outdir = Path(sys.argv[1]), Path(sys.argv[2])

required = {
    "implementation_id", "repository", "source_path",
    "artifact_type", "git_blob_sha", "device_name_match",
    "evidence_status"
}

with src.open(newline="", encoding="utf-8-sig") as f:
    reader = csv.DictReader(f, delimiter="\t")
    fields = reader.fieldnames or []
    missing = required - set(fields)
    if missing:
        raise SystemExit("SCHEMA_ERROR missing columns: " + ", ".join(sorted(missing)))
    rows = list(reader)

def classify(row):
    path = row["source_path"].lower()
    device = row["device_name_match"].strip().lower()
    impl = row["implementation_id"].strip()

    # Exact device association takes precedence over generic path names.
    if device in {"husky", "shusky"}:
        return (
            "HUSKY_DEVICE_CANDIDATE",
            "RETAIN_FOR_HUSKY_REVIEW",
            "Device-name match identifies Husky/Shusky; still candidate-only until corroborated."
        )

    if device in {"zuma", "gs301"}:
        return (
            "ZUMA_SHARED_PLATFORM_CANDIDATE",
            "RETAIN_AS_SHARED_PLATFORM",
            "Platform association does not prove Husky board-specific mapping."
        )

    if device in {"shiba"}:
        return (
            "PIXEL_8_SHIBA_COMPARATIVE",
            "KEEP_COMPARATIVE_ONLY",
            "Related Tensor G3 generation, but Shiba is not Husky."
        )

    if device in {"oriole", "raven"} or any(
        x in path for x in ("gs101", "oriole", "raven")
    ):
        return (
            "GS101_COMPARATIVE_REFERENCE",
            "KEEP_COMPARATIVE_ONLY",
            "First-generation Tensor reference; not GS301/Husky evidence."
        )

    if device:
        return (
            "OTHER_DEVICE_CANDIDATE",
            "RETAIN_OUTSIDE_HUSKY_SET",
            "Candidate belongs to another named device; preserve its device association."
        )

    if "exynos" in path and not any(
        x in path for x in ("google/gs101", "google/zuma", "google/husky")
    ):
        return (
            "GENERIC_EXYNOS_REFERENCE",
            "EXCLUDE_FROM_HUSKY_VIEW",
            "Generic Exynos path without a Google/Husky device association."
        )

    if any(x in path for x in ("husky", "shusky")):
        return (
            "HUSKY_PATH_ONLY_CANDIDATE",
            "RETAIN_FOR_MANUAL_REVIEW",
            "Path name suggests Husky; device mapping is not independently established."
        )

    if any(x in path for x in ("zuma", "gs301")):
        return (
            "ZUMA_PATH_ONLY_CANDIDATE",
            "RETAIN_AS_PLATFORM_REVIEW",
            "Path suggests Zuma/GS301; board association remains unverified."
        )

    return (
        "UNRESOLVED_CANDIDATE",
        "RETAIN_UNCLASSIFIED",
        "Insufficient evidence for device association; do not discard."
    )

extra = [
    "reconciliation_class",
    "rollback_action",
    "reconciliation_reason"
]
out_fields = fields + extra

reconciled = []
for row in rows:
    cls, action, reason = classify(row)
    item = dict(row)
    item.update({
        "reconciliation_class": cls,
        "rollback_action": action,
        "reconciliation_reason": reason
    })
    reconciled.append(item)

with (outdir / "candidate-reconciliation.tsv").open("w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=out_fields, delimiter="\t")
    w.writeheader()
    w.writerows(reconciled)

# A separate Husky-focused view; the full inventory remains untouched.
husky_classes = {
    "HUSKY_DEVICE_CANDIDATE",
    "HUSKY_PATH_ONLY_CANDIDATE",
    "ZUMA_SHARED_PLATFORM_CANDIDATE",
    "ZUMA_PATH_ONLY_CANDIDATE"
}
subset = [r for r in reconciled if r["reconciliation_class"] in husky_classes]

with (outdir / "husky-zuma-review-candidates.tsv").open("w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=out_fields, delimiter="\t")
    w.writeheader()
    w.writerows(subset)

counts = Counter(r["reconciliation_class"] for r in reconciled)
with (outdir / "reconciliation-summary.txt").open("w") as f:
    f.write(f"INPUT_ROWS={len(rows)}\n")
    f.write(f"HUSKY_ZUMA_REVIEW_ROWS={len(subset)}\n")
    f.write("CLASSIFICATION_COUNTS\n")
    for key, value in sorted(counts.items()):
        f.write(f"{key}\t{value}\n")

print("INPUT_ROWS", len(rows))
print("HUSKY_ZUMA_REVIEW_ROWS", len(subset))
for key, value in sorted(counts.items()):
    print("CLASS", key, value)
print("RECONCILIATION=PASS")
PY

# Online-only metadata retry. No firmware binaries or source archives.
printf 'source\thttp_status\tfile\n' > "$OUT/reports/fetch-status.tsv"

fetch() {
    local name="$1"
    local url="$2"
    local dest="$3"
    local status

    status="$(curl -L -sS \
        --connect-timeout 15 --max-time 120 \
        --retry 2 --retry-delay 2 \
        -H 'Accept: application/vnd.github+json' \
        -H 'X-GitHub-Api-Version: 2022-11-28' \
        -o "$dest" -w '%{http_code}' "$url" 2>"$OUT/sources/$name.stderr" || true)"

    printf '%s\t%s\t%s\n' "$name" "$status" "$dest" \
        >> "$OUT/reports/fetch-status.tsv"

    if [[ "$status" == "200" ]]; then
        echo "FETCH_OK $name HTTP=$status"
    else
        echo "FETCH_WARNING $name HTTP=$status"
    fi
}

repos=(
    "derekross/omamobile"
    "derekross/linux-omamobile"
    "postmarketOS/pmaports"
    "torvalds/linux"
    "u-boot/u-boot"
)

for repo in "${repos[@]}"; do
    safe="${repo//\//-}"
    meta="$OUT/sources/github-$safe-repository.json"

    fetch "github-$safe-repository" \
        "https://api.github.com/repos/$repo" "$meta"

    if python3 - "$meta" <<'PY'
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
        encoded="$(python3 - "$branch" <<'PY'
import sys,urllib.parse
print(urllib.parse.quote(sys.argv[1], safe=""))
PY
)"
        fetch "github-$safe-recursive-tree" \
            "https://api.github.com/repos/$repo/git/trees/$encoded?recursive=1" \
            "$OUT/sources/github-$safe-recursive-tree.json"
    else
        echo "REPOSITORY_METADATA_UNAVAILABLE $repo"
    fi
done

# Official AOSP device repository tree.
fetch "aosp-device-google-shusky-tree" \
    "https://android.googlesource.com/device/google/shusky/+/refs/heads/main/?format=JSON" \
    "$OUT/sources/aosp-device-google-shusky-tree.json"

# Official kernel documentation.
fetch "google-pixel-kernel-build-docs" \
    "https://source.android.com/docs/setup/build/building-pixel-kernels" \
    "$OUT/sources/google-pixel-kernel-build-docs.html"

# Extract only relevant path metadata from fetched GitHub trees.
python3 - "$OUT/sources" "$OUT/reports" <<'PY'
import json, sys
from pathlib import Path

srcdir, outdir = Path(sys.argv[1]), Path(sys.argv[2])
target = outdir / "online-targeted-tree-candidates.tsv"

with target.open("w") as f:
    f.write("source\tpath\tobject_type\tobject_sha\tclassification\ttree_truncated\n")

    for p in sorted(srcdir.glob("github-*-recursive-tree.json")):
        try:
            data = json.loads(p.read_text())
            truncated = bool(data.get("truncated", False))

            for item in data.get("tree", []):
                path = item.get("path", "")
                low = path.lower()

                if not any(k in low for k in (
                    "husky", "shusky", "zuma", "gs301", "gs101",
                    "oriole", "raven", "tensor", "trusty", "aoc",
                    "gsa", "firmware"
                )):
                    continue

                if any(k in low for k in ("husky", "shusky", "zuma", "gs301")):
                    cls = "HUSKY_ZUMA_REVIEW_CANDIDATE"
                elif any(k in low for k in ("gs101", "oriole", "raven")):
                    cls = "GS101_COMPARATIVE_REFERENCE"
                else:
                    cls = "PLATFORM_FIRMWARE_REVIEW"

                f.write("\t".join([
                    p.name, path, item.get("type", ""),
                    item.get("sha", ""), cls, str(truncated).lower()
                ]) + "\n")
        except Exception as e:
            print("TREE_PARSE_WARNING", p.name, str(e))

print("ONLINE_TREE_FILTER_COMPLETE")
PY

# Validate the new outputs before declaring completion.
[[ -s "$OUT/reports/candidate-reconciliation.tsv" ]] ||
    fail "Reconciliation output missing."
[[ -s "$OUT/reports/reconciliation-summary.txt" ]] ||
    fail "Reconciliation summary missing."

python3 - "$OUT/reports/candidate-reconciliation.tsv" "$CANDIDATES" <<'PY'
import csv,sys
with open(sys.argv[1], newline="") as f:
    new=list(csv.DictReader(f, delimiter="\t"))
with open(sys.argv[2], newline="") as f:
    old=list(csv.DictReader(f, delimiter="\t"))
if len(new) != len(old):
    raise SystemExit("ROW_COUNT_MISMATCH")
for a,b in zip(old,new):
    for key in ("implementation_id","repository","source_path",
                "artifact_type","git_blob_sha","device_name_match","evidence_status"):
        if a.get(key) != b.get(key):
            raise SystemExit("SOURCE_FIELD_MISMATCH: " + key)
print("SOURCE_ROW_PRESERVATION=PASS")
print("ROWS_VERIFIED", len(old))
PY

# Manifest last, covering all generated source and report files.
find "$OUT/sources" "$OUT/reports" -type f \
    ! -name 'source-sha256-manifest.txt' \
    -print0 | sort -z | xargs -0 -r sha256sum \
    > "$OUT/reports/source-sha256-manifest.txt"

echo
echo "===== RECONCILIATION SUMMARY ====="
cat "$OUT/reports/reconciliation-summary.txt"

echo
echo "===== ONLINE FETCH STATUS ====="
cat "$OUT/reports/fetch-status.tsv"

echo
echo "===== FINAL STATUS ====="
echo "ORIGINAL_RUN_PRESERVED=$OLD"
echo "FAILED_PARTIAL_RUN_PRESERVED=$FAILED"
echo "NEW_RUN=$OUT"
echo "SOURCE_INTEGRITY=PASS"
echo "SOURCE_ROW_PRESERVATION=PASS"
echo "NO_DEVICE_WRITES"
echo "NO_REPOSITORY_MUTATIONS"
echo "NO_GIT_OPERATIONS"
echo "NO_PROPRIETARY_FIRMWARE_DOWNLOADS"
echo "CORRECTIVE_V2_COMPLETE"

#!/data/data/com.termux/files/usr/bin/bash
# Online-only hardware, device-firmware, implementation and DTS research.
# Compatible with Termux and WSL.
#
# READ ONLY:
# - Does not inspect local repositories or workspaces.
# - Does not clone repositories or download firmware binaries.
# - Does not access a connected device.
# - Does not modify the engineering platform repository.
# - Collects public source metadata, repository trees and reference pages.

set -Eeuo pipefail
umask 077

case "$(uname -s 2>/dev/null || true)" in
    Linux)
        if [[ -n "${PREFIX:-}" && "$PREFIX" == *com.termux* ]]; then
            PLATFORM=termux
        elif grep -qi microsoft /proc/version 2>/dev/null; then
            PLATFORM=wsl
        else
            PLATFORM=linux
        fi
        ;;
    *) PLATFORM=unknown ;;
esac

STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
ROOT="${HOME:?HOME is not set}/pixel-hardware-firmware-online-research"
RUN="$ROOT/run-$STAMP"
SOURCES="$RUN/sources"
TREES="$RUN/repository-trees"
REPORTS="$RUN/reports"
LOG="$RUN/collection-$STAMP.txt"

mkdir -p "$SOURCES" "$TREES" "$REPORTS"
chmod 700 "$RUN" "$SOURCES" "$TREES" "$REPORTS"

exec > >(tee -a "$LOG") 2>&1
PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

echo "============================================================"
echo "ONLINE HARDWARE / FIRMWARE / IMPLEMENTATION RESEARCH"
echo "============================================================"
echo "Platform: $PLATFORM"
echo "UTC:      $STAMP"
echo "Output:   $RUN"
echo
echo "READ ONLY / ONLINE SOURCES ONLY"
echo "No local source repositories will be inspected."
echo "No firmware binaries will be downloaded."
echo "No device operations will be performed."
echo

FAILURES=0
WARNINGS=0

for cmd in curl python3 sha256sum; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "REQUIRED TOOL MISSING: $cmd"
        FAILURES=$((FAILURES + 1))
    fi
done

if (( FAILURES > 0 )); then
    echo "COLLECTION_ABORTED: install missing tools explicitly, then rerun."
    exit 2
fi

echo "===== ENVIRONMENT ====="
python3 --version
curl --version | head -n 1
echo

fetch_url() {
    local name="$1"
    local url="$2"
    local output="$3"

    echo
    echo "FETCH: $name"
    echo "URL: $url"

    if curl \
        --fail \
        --location \
        --silent \
        --show-error \
        --connect-timeout 20 \
        --max-time 120 \
        --retry 2 \
        --retry-delay 2 \
        --user-agent "Pixel-Hardware-Firmware-Research/1.0" \
        --dump-header "$output.headers" \
        --output "$output" \
        "$url"; then

        sha256sum "$output" | tee "$output.sha256"
        echo "FETCH_STATUS=SUCCESS"
    else
        echo "FETCH_STATUS=FAILED"
        WARNINGS=$((WARNINGS + 1))
        rm -f "$output"
    fi
}

echo "===== PUBLIC REFERENCE PAGES ====="

fetch_url \
    "Google Pixel hardware specifications" \
    "https://support.google.com/pixelphone/answer/7158570" \
    "$SOURCES/google-pixel-hardware-specifications.html"

fetch_url \
    "Google Pixel driver binaries" \
    "https://developers.google.com/android/drivers" \
    "$SOURCES/google-pixel-driver-binaries.html"

fetch_url \
    "Google Pixel factory images" \
    "https://developers.google.com/android/images" \
    "$SOURCES/google-pixel-factory-images.html"

fetch_url \
    "Google Pixel full OTA images" \
    "https://developers.google.com/android/ota" \
    "$SOURCES/google-pixel-full-ota-images.html"

fetch_url \
    "AOSP Pixel kernel build documentation" \
    "https://source.android.com/docs/setup/build/building-pixel-kernels" \
    "$SOURCES/aosp-pixel-kernel-build-documentation.html"

fetch_url \
    "AOSP device tree bindings documentation" \
    "https://docs.kernel.org/devicetree/bindings/" \
    "$SOURCES/linux-device-tree-bindings.html"

fetch_url \
    "Linux device tree usage documentation" \
    "https://docs.kernel.org/devicetree/usage-model.html" \
    "$SOURCES/linux-device-tree-usage.html"

fetch_url \
    "Omamobile project overview" \
    "https://github.com/derekross/omamobile" \
    "$SOURCES/omamobile-project.html"

fetch_url \
    "Omamobile device matrix" \
    "https://github.com/derekross/omamobile/blob/main/docs/DEVICES.md" \
    "$SOURCES/omamobile-device-matrix.html"

fetch_url \
    "Omamobile Husky bring-up notes" \
    "https://github.com/derekross/omamobile/blob/main/device/husky/NOTES.md" \
    "$SOURCES/omamobile-husky-notes.html"

fetch_url \
    "Omamobile release architecture" \
    "https://github.com/derekross/omamobile/blob/main/docs/RELEASES.md" \
    "$SOURCES/omamobile-release-architecture.html"

fetch_url \
    "Omamobile multi-device roadmap" \
    "https://github.com/derekross/omamobile/blob/main/docs/ROADMAP.md" \
    "$SOURCES/omamobile-roadmap.html"

echo
echo "===== GITILES PUBLIC SOURCE REFERENCES ====="

fetch_url \
    "AOSP Husky and Shiba device source tree" \
    "https://android.googlesource.com/platform/device/google/shusky/+/refs/heads/main/?format=JSON" \
    "$SOURCES/aosp-device-google-shusky-tree.json"

fetch_url \
    "Google GS301/Zuma kernel source tree" \
    "https://android.googlesource.com/kernel/devices/google/zuma/+/refs/heads/android-gs-shusky-6.1-android16/?format=JSON" \
    "$SOURCES/google-zuma-kernel-tree.json"

fetch_url \
    "Google Shusky kernel source tree" \
    "https://android.googlesource.com/kernel/devices/google/shusky/+/refs/heads/android-gs-shusky-6.1-android16/?format=JSON" \
    "$SOURCES/google-shusky-kernel-tree.json"

echo
echo "===== GITHUB REPOSITORY TREE METADATA ====="
echo "Unauthenticated GitHub API is used; rate limits may apply."

# These are separate implementation tracks.
# A repository appearing here does not establish device support.
cat > "$RUN/repositories.tsv" <<'EOF'
implementation_id	repository	tag
IMPL:OMAMOBILE	derekross/omamobile	community-omarchy-mobile
IMPL:OMAMOBILE_KERNEL	derekross/linux-omamobile	community-kernel
IMPL:POSTMARKETOS	postmarketOS/pmaports	postmarketos-device-ports
IMPL:UPSTREAM_LINUX	torvalds/linux	upstream-kernel
IMPL:UBOOT	u-boot/u-boot	bootloader
EOF

while IFS=$'\t' read -r impl repo tag; do
    [[ "$impl" == "implementation_id" ]] && continue

    safe="${repo//\//__}"
    meta="$TREES/$safe-repository.json"
    tree="$TREES/$safe-recursive-tree.json"

    echo
    echo "REPOSITORY: $repo"
    echo "IMPLEMENTATION_TAG: $impl"

    if ! curl --fail --location --silent --show-error \
        --connect-timeout 20 --max-time 120 \
        --user-agent "Pixel-Hardware-Firmware-Research/1.0" \
        "https://api.github.com/repos/$repo" \
        -o "$meta"; then
        echo "REPOSITORY_METADATA=FAILED"
        WARNINGS=$((WARNINGS + 1))
        continue
    fi

    branch="$(
        python3 - "$meta" <<'PY'
import json,sys
try:
    print(json.load(open(sys.argv[1])).get("default_branch",""))
except Exception:
    print("")
PY
    )"

    if [[ -z "$branch" ]]; then
        echo "DEFAULT_BRANCH=UNKNOWN"
        WARNINGS=$((WARNINGS + 1))
        continue
    fi

    echo "DEFAULT_BRANCH=$branch"

    encoded_branch="$(
        python3 - "$branch" <<'PY'
import sys,urllib.parse
print(urllib.parse.quote(sys.argv[1],safe=""))
PY
    )"

    if curl --fail --location --silent --show-error \
        --connect-timeout 20 --max-time 240 \
        --user-agent "Pixel-Hardware-Firmware-Research/1.0" \
        "https://api.github.com/repos/$repo/git/trees/$encoded_branch?recursive=1" \
        -o "$tree"; then
        echo "TREE_STATUS=SUCCESS"
        sha256sum "$meta" "$tree"
    else
        echo "TREE_STATUS=FAILED"
        WARNINGS=$((WARNINGS + 1))
    fi
done < "$RUN/repositories.tsv"

echo
echo "===== DEVICE INVENTORY ====="

cat > "$RUN/devices.tsv" <<'EOF'
device_id	role	catalog_note
husky	primary-baseline	Pixel 8 Pro
shiba	comparison	Pixel 8
akita	comparison	Pixel 8a
oriole	comparison	Pixel 6
raven	comparison	Pixel 6 Pro
panther	comparison	Pixel 7
cheetah	comparison	Pixel 7 Pro
lynx	comparison	Pixel 7a
caiman	comparison	Identity requires source verification
komodo	comparison	Identity requires source verification
tokay	comparison	Identity requires source verification
tegu	comparison	Pixel 9a
frankel	comparison	Identity requires source verification
blazer	comparison	Identity requires source verification
kodiak	comparison	Identity requires source verification
EOF

echo
echo "===== BUILD DTS / IMPLEMENTATION CANDIDATE INDEX ====="

python3 - "$TREES" "$RUN" <<'PY'
import json
import os
import re
import sys
import csv
import hashlib
from pathlib import Path

trees = Path(sys.argv[1])
run = Path(sys.argv[2])
out = run / "reports"
out.mkdir(exist_ok=True)

devices = [
    "husky","shiba","akita","oriole","raven","panther","cheetah",
    "lynx","caiman","komodo","tokay","tegu","frankel","blazer","kodiak"
]

repos = {
    "derekross__omamobile": "IMPL:OMAMOBILE",
    "derekross__linux-omamobile": "IMPL:OMAMOBILE_KERNEL",
    "postmarketOS__pmaports": "IMPL:POSTMARKETOS",
    "torvalds__linux": "IMPL:UPSTREAM_LINUX",
    "u-boot__u-boot": "IMPL:UBOOT",
}

dts_rows = []
impl_rows = []
tree_rows = []

for prefix, impl in repos.items():
    files = list(trees.glob(prefix + "-recursive-tree.json"))
    if not files:
        impl_rows.append([impl, prefix.replace("__","/"), "not-retrieved",
                          "", "No repository tree available"])
        continue

    try:
        data = json.loads(files[0].read_text())
    except Exception as e:
        impl_rows.append([impl, prefix.replace("__","/"), "parse-failed",
                          "", str(e)])
        continue

    sha = data.get("sha", "")
    truncated = data.get("truncated", False)
    entries = data.get("tree", [])

    impl_rows.append([
        impl, prefix.replace("__","/"),
        "retrieved", sha,
        "truncated=" + str(truncated)
    ])

    for entry in entries:
        path = entry.get("path", "")
        if not path:
            continue

        lower = path.lower()
        matched = [d for d in devices if re.search(
            r"(^|[/_.-])" + re.escape(d) + r"($|[/_.-])", lower
        )]

        suffix = Path(path).suffix.lower()
        dts_type = ""
        if suffix in (".dts", ".dtsi", ".dtso"):
            dts_type = suffix[1:].upper()
        elif suffix == ".dtb":
            dts_type = "DTB"
        elif suffix == ".dtbo":
            dts_type = "DTBO"

        relevant_name = (
            dts_type or
            any(x in lower for x in (
                "device.conf", "device.mk", "boardconfig",
                "dtb", "dtbo", "devicetree", "device-tree",
                "exynos/google", "zuma", "shusky", "husky"
            ))
        )

        if relevant_name:
            tree_rows.append([
                impl, prefix.replace("__","/"), path,
                entry.get("type",""), entry.get("sha",""),
                entry.get("size",""), ",".join(matched),
                dts_type or "IMPLEMENTATION_REFERENCE"
            ])

        if dts_type:
            dts_rows.append([
                impl, prefix.replace("__","/"), path, dts_type,
                entry.get("sha",""), ",".join(matched),
                "CANDIDATE_ONLY"
            ])

def write(name, header, rows):
    with (out/name).open("w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, delimiter="\t", lineterminator="\n")
        w.writerow(header)
        w.writerows(rows)

write("implementation-repositories.tsv",
      ["implementation_id","repository","retrieval_status",
       "tree_revision","notes"], impl_rows)

write("dts-candidates.tsv",
      ["implementation_id","repository","source_path","artifact_type",
       "git_blob_sha","device_name_match","evidence_status"], dts_rows)

write("implementation-path-candidates.tsv",
      ["implementation_id","repository","source_path","git_object_type",
       "git_blob_sha","size","device_name_match","path_classification"],
      tree_rows)

print("IMPLEMENTATION_REPOSITORIES:", len(impl_rows))
print("DTS_CANDIDATE_ROWS:", len(dts_rows))
print("IMPLEMENTATION_PATH_ROWS:", len(tree_rows))
print("NOTE: These are repository-tree candidates, not verified device mappings.")
print("NOTE: A path match is not proof of physical hardware presence.")
PY

echo
echo "===== SOURCE MANIFEST ====="

(
    cd "$RUN"
    find sources repository-trees -type f -print0 |
        sort -z |
        xargs -0 -r sha256sum
) > "$REPORTS/source-sha256-manifest.txt"

echo
echo "===== COLLECTION SUMMARY ====="

{
    echo "ONLINE HARDWARE / FIRMWARE RESEARCH"
    echo "UTC=$STAMP"
    echo "PLATFORM=$PLATFORM"
    echo "OUTPUT=$RUN"
    echo
    echo "Scope:"
    echo "- Physical hardware"
    echo "- Device firmware and boot chain"
    echo "- Google production implementation"
    echo "- Omamobile / Omarchy implementation"
    echo "- Omamobile kernel implementation"
    echo "- postmarketOS implementation"
    echo "- Upstream Linux implementation"
    echo "- U-Boot implementation"
    echo "- DTS, DTSI, DTSO, DTB and DTBO candidates"
    echo
    echo "Device inventory:"
    wc -l < "$RUN/devices.tsv"
    echo
    echo "Implementation inventory:"
    cat "$RUN/repositories.tsv"
    echo
    echo "DTS candidate count:"
    if [[ -f "$REPORTS/dts-candidates.tsv" ]]; then
        tail -n +2 "$REPORTS/dts-candidates.tsv" | wc -l
    fi
    echo
    echo "Warnings=$WARNINGS"
    echo "Failures=$FAILURES"
    echo
    echo "Important:"
    echo "A candidate DTS path is not yet a confirmed device mapping."
    echo "A repository tree is not proof of a built or booted DTB."
    echo "A DTB is not proof that all described peripherals are populated."
    echo "A shared DTSI does not prove identical board hardware."
    echo "No proprietary firmware binaries were downloaded."
} | tee "$REPORTS/collection-summary.txt"

echo
echo "===== OUTPUT HASHES ====="
find "$RUN" -type f ! -name '*.sha256' -print0 |
    sort -z |
    xargs -0 -r sha256sum |
    tee "$REPORTS/final-output-manifest.sha256"

echo
echo "============================================================"
echo "ONLINE COLLECTION COMPLETE"
echo "============================================================"
echo "Output: $RUN"
echo "Log:    $LOG"
echo "Warnings: $WARNINGS"
echo
echo "No project repository was modified."
echo "No device was accessed or changed."
echo "No firmware binaries were downloaded."

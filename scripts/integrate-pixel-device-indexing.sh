#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
INDEXER="$HOME/pixel-tensor-full-index.sh"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="$ROOT/reports/device-index-integration-$STAMP.txt"

[[ -d "$ROOT/.git" ]] || {
    echo "ERROR: Platform repository not found."
    exit 1
}
[[ -f "$INDEXER" ]] || {
    echo "ERROR: Existing full indexer not found: $INDEXER"
    exit 1
}

cd "$ROOT"

BRANCH="$(git branch --show-current)"
[[ "$BRANCH" == "feature/termux-wsl-portability" ]] || {
    echo "ERROR: Expected feature/termux-wsl-portability; found $BRANCH"
    exit 1
}

mkdir -p reports
: > "$REPORT"
exec > >(tee -a "$REPORT") 2>&1

PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

echo "PIXEL MULTI-DEVICE INDEX INTEGRATION"
echo "UTC=$STAMP"
echo "BRANCH=$BRANCH"
echo "INDEXER=$INDEXER"
echo "MODE=LOCAL SCAFFOLD; NO INDEXER EXECUTION"
echo "NO EVIDENCE COPIES; NO SOURCE MODIFICATIONS; NO GIT MUTATIONS"

# Create a file only if absent. Identical existing files are preserved.
# Conflicting existing files stop the operation.
write_file() {
    local target="$1"
    local tmp
    mkdir -p "$(dirname "$target")"
    tmp="$(mktemp)"
    cat > "$tmp"

    if [[ -e "$target" ]]; then
        if cmp -s "$tmp" "$target"; then
            echo "UNCHANGED: $target"
            rm -f "$tmp"
            return 0
        fi
        echo "CONFLICT: Existing file differs: $target"
        rm -f "$tmp"
        return 1
    fi

    install -m 600 "$tmp" "$target"
    rm -f "$tmp"
    echo "CREATED: $target"
}

echo
echo "===== VERIFY EXISTING INDEXER ====="
bash -n "$INDEXER"
sha256sum "$INDEXER"
git status --short --branch

echo
echo "===== CREATE SHARED INDEXING CONTRACT ====="

write_file config/device-catalog.tsv <<'EOF'
device_id	generation	role	catalog_status
husky	Pixel-8	BASELINE	established
shiba	Pixel-8	COMPARISON	codename-recorded
akita	Pixel-8	COMPARISON	codename-recorded
oriole	Pixel-6	COMPARISON	codename-recorded
raven	Pixel-6	COMPARISON	codename-recorded
panther	Pixel-7	COMPARISON	codename-recorded
cheetah	Pixel-7	COMPARISON	codename-recorded
lynx	Pixel-7a	COMPARISON	codename-recorded
caiman	Pixel-9	COMPARISON	codename-recorded
komodo	Pixel-9	COMPARISON	codename-recorded
tokay	Pixel-9	COMPARISON	codename-recorded
tegu	Pixel-9	COMPARISON	codename-recorded
frankel	Pixel-10	COMPARISON	codename-recorded
blazer	Pixel-10	COMPARISON	codename-recorded
kodiak	Pixel-11	COMPARISON	provisional-unverified
EOF

write_file config/indexer-capabilities.tsv <<'EOF'
capability	shared_or_device_specific	status
source-discovery	shared	pending-interface-inspection
release-metadata	shared	pending-interface-inspection
archive-inventory	shared	pending-interface-inspection
firmware-hashing	shared	pending-interface-inspection
partition-inventory	device-specific	pending-interface-inspection
boot-chain-analysis	device-specific	pending-interface-inspection
kernel-analysis	device-specific	pending-interface-inspection
hardware-inventory	device-specific	pending-interface-inspection
security-subsystem-analysis	device-specific	pending-interface-inspection
cross-device-comparison	shared	scaffolded
provenance	shared	pending-interface-inspection
EOF

write_file config/comparison-dimensions.tsv <<'EOF'
dimension
hardware
soc-cpu-gpu
memory-storage
boot-chain
bootloader-avb
partition-layout
firmware
radio-modem
kernel
kernel-config
drivers
device-tree
display-camera-audio
connectivity
power-thermal
security-trusty-gsa
aoc
ldfw
tzsw
selinux
operating-system
build-toolchain
capabilities
EOF

write_file indexer/README.md <<'EOF'
# Multi-device Pixel indexing

Husky is the canonical comparison baseline.

The existing full indexer remains the established indexing implementation.
Its interface and output contract must be inspected before orchestration is
connected. Do not create a second indexer or evidence database.

Shared code belongs under core/. Device-specific configuration and derived
outputs belong under devices/<device_id>/.

Comparison reads device evidence; it must not rewrite source evidence.
EOF

write_file indexer/core/README.md <<'EOF'
# Shared indexing core

This directory is reserved for adapters around the existing full indexer.

Integration requirements:
- Inspect the existing indexer's actual CLI and functions first.
- Reuse existing discovery, parsing, hashing and provenance behavior.
- Do not fork or duplicate indexing logic without a demonstrated need.
- Keep source evidence immutable.
- Every run must identify its device, source, timestamp and indexer version.
- Never silently reuse another device's output directory.
EOF

write_file indexer/comparison/README.md <<'EOF'
# Cross-device comparison engine

Husky is the canonical reference device.

Required comparison modes:
1. Every comparison device against Husky.
2. Every unique device pair.
3. Per-subsystem comparisons.
4. Cross-generation comparisons.
5. Multi-source comparisons when evidence exists.

Comparison results must retain source evidence references and hashes.
Missing evidence is not proof of missing capability.

Required classifications:
MATCH, DIFFERENT, ADDED, MISSING, NOT_APPLICABLE,
UNVERIFIED, CONFLICT.

Do not normalize away meaningful hardware, firmware, kernel or security
differences.
EOF

write_file evidence/README.md <<'EOF'
# Evidence layout

Evidence is isolated by device.

The existing Husky evidence remains in its established external location.
Do not move, copy, rename or rewrite it as part of this integration.

New device evidence must be placed under devices/<device_id>/ and must
include run metadata, source provenance, hashes and an immutable manifest.
EOF

write_file docs/indexing/MULTI-DEVICE-INDEXING.md <<'EOF'
# Multi-device Pixel indexing design

## Canonical baseline

Husky is the reference implementation and comparison baseline.
Its existing indexer and evidence remain authoritative and in place.

## Device isolation

Each comparison device receives its own tree:

- indexer/devices/<device_id>/
- evidence/devices/<device_id>/
- reports/device-comparisons/<device_id>/

Shared tools may be reused. Evidence and run state are not shared by default.

## Comparison coverage

The system must support:
- every device against Husky;
- every unique pair of devices;
- every registered subsystem across applicable devices;
- cross-generation comparisons;
- comparison of capabilities found on other devices but absent from Husky.

## Evidence classifications

- MATCH: equivalent behavior or artifact verified.
- DIFFERENT: a verified difference.
- ADDED: verified capability present on target, absent on baseline.
- MISSING: expected evidence not found.
- NOT_APPLICABLE: subsystem does not apply.
- UNVERIFIED: evidence is insufficient.
- CONFLICT: sources disagree.

MISSING and UNVERIFIED must never be interpreted as proof of hardware
or software incapability.

## Integration sequence

1. Inspect the existing Husky indexer and its output schema.
2. Define an adapter without replacing the existing implementation.
3. Create device-specific configuration and output roots.
4. Validate one comparison device in read-only/planning mode.
5. Validate evidence isolation and provenance.
6. Expand to the remaining devices.
7. Generate pairwise and subsystem comparison reports.

No indexing run is launched by the scaffold installer.
EOF

echo
echo "===== CREATE DEVICE TREES ====="

while IFS=$'\t' read -r DEVICE GENERATION ROLE STATUS; do
    [[ "$DEVICE" == "device_id" || -z "$DEVICE" ]] && continue

    mkdir -p \
        "indexer/devices/$DEVICE" \
        "reports/device-comparisons/$DEVICE"

    if [[ "$DEVICE" == "husky" ]]; then
        write_file "indexer/devices/husky/README.md" <<'EOF'
# Husky — canonical baseline

This device is the established reference implementation.

Existing Husky indexing logic, external paths, reports and evidence must
remain intact. This directory is the integration reference, not a replacement
for the existing Husky tree.

All registered comparison devices must be comparable against Husky.
EOF
    else
        write_file "indexer/devices/$DEVICE/DEVICE.md" <<EOF
# $DEVICE

Generation recorded in the initial catalog: $GENERATION
Role: $ROLE
Catalog status: $STATUS

This is an isolated device integration tree.

Do not assume hardware, firmware, kernel or security equivalence with Husky.
Populate its configuration only from verified device-specific sources.
EOF
        mkdir -p "evidence/devices/$DEVICE"
        write_file "evidence/devices/$DEVICE/README.md" <<EOF
# $DEVICE evidence

Independent evidence namespace for $DEVICE.

Do not place Husky evidence here.
Every imported artifact must retain source URL/path, retrieval timestamp,
SHA-256, device identity and provenance classification.
EOF
    fi
done < config/device-catalog.tsv

echo
echo "===== CREATE PAIRWISE COMPARISON PLANNER ====="

write_file indexer/comparison/build-comparison-plan.py <<'PY'
#!/usr/bin/env python3
import csv
import itertools
import sys
from pathlib import Path

root = Path(__file__).resolve().parents[2]
catalog = root / "config" / "device-catalog.tsv"
dimensions_file = root / "config" / "comparison-dimensions.tsv"
outdir = root / "reports" / "comparison-plans"
outdir.mkdir(parents=True, exist_ok=True)

with catalog.open(newline="", encoding="utf-8") as f:
    devices = list(csv.DictReader(f, delimiter="\t"))

with dimensions_file.open(newline="", encoding="utf-8") as f:
    dimensions = [
        row["dimension"]
        for row in csv.DictReader(f, delimiter="\t")
    ]

ids = [d["device_id"] for d in devices]
if len(ids) != len(set(ids)):
    raise SystemExit("ERROR: duplicate device IDs in catalog")

if "husky" not in ids:
    raise SystemExit("ERROR: Husky baseline missing")

pairs = list(itertools.combinations(ids, 2))
baseline_pairs = [
    (a, b) for a, b in pairs if a == "husky" or b == "husky"
]

plan = outdir / "pairwise-comparison-plan.tsv"
with plan.open("w", newline="", encoding="utf-8") as f:
    w = csv.writer(f, delimiter="\t")
    w.writerow([
        "device_a", "device_b", "dimension",
        "comparison_mode", "evidence_status"
    ])
    for a, b in pairs:
        mode = "HUSKY_BASELINE" if "husky" in (a, b) else "CROSS_DEVICE"
        for dimension in dimensions:
            w.writerow([a, b, dimension, mode, "NOT_YET_EVALUATED"])

baseline = outdir / "husky-baseline-plan.tsv"
with baseline.open("w", newline="", encoding="utf-8") as f:
    w = csv.writer(f, delimiter="\t")
    w.writerow(["baseline", "target", "dimension", "evidence_status"])
    for a, b in baseline_pairs:
        target = b if a == "husky" else a
        for dimension in dimensions:
            w.writerow(["husky", target, dimension, "NOT_YET_EVALUATED"])

print("DEVICE_COUNT:", len(ids))
print("UNIQUE_DEVICE_PAIRS:", len(pairs))
print("HUSKY_BASELINE_PAIRS:", len(baseline_pairs))
print("DIMENSIONS:", len(dimensions))
print("PAIR_DIMENSION_ROWS:", len(pairs) * len(dimensions))
print("HUSKY_DIMENSION_ROWS:", len(baseline_pairs) * len(dimensions))
print("PAIRWISE_PLAN:", plan)
print("HUSKY_PLAN:", baseline)
print("NOTE: This creates comparison plans, not comparison findings.")
PY

chmod 700 indexer/comparison/build-comparison-plan.py

echo
echo "===== BUILD COMPARISON PLAN ====="
python3 indexer/comparison/build-comparison-plan.py

echo
echo "===== VALIDATE CATALOG AND PLANNER ====="
python3 - <<'PY'
import csv
from pathlib import Path

with open("config/device-catalog.tsv", newline="", encoding="utf-8") as f:
    rows = list(csv.DictReader(f, delimiter="\t"))

ids = [r["device_id"] for r in rows]
assert len(ids) == len(set(ids)), "Duplicate device IDs"
assert ids.count("husky") == 1, "Husky must appear exactly once"
assert next(r for r in rows if r["device_id"] == "husky")["role"] == "BASELINE"

for device in ids:
    assert Path("indexer/devices", device).is_dir(), device
    if device != "husky":
        assert Path("evidence/devices", device).is_dir(), device

assert Path("indexer/comparison/build-comparison-plan.py").is_file()
print("CATALOG_VALIDATION=PASS")
print("DEVICE_TREE_VALIDATION=PASS")
print("HUSKY_BASELINE_VALIDATION=PASS")
PY

echo
echo "===== FINAL VALIDATION ====="
bash -n "$HOME/integrate-pixel-device-indexing.sh"
python3 -m py_compile indexer/comparison/build-comparison-plan.py
sha256sum "$INDEXER"
git status --short --branch
git diff --stat

echo
echo "INTEGRATION_SCAFFOLD_COMPLETE"
echo "REPORT=$REPORT"
echo "No indexing was launched."
echo "No evidence was copied or modified."
echo "No Git files were staged, committed, or pushed."

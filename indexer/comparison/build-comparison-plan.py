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

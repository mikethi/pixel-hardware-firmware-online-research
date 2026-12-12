#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail
umask 077

ROOT="$HOME/pixel-tensor-engineering"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="$ROOT/reports/source-provenance-audit-$STAMP.txt"

mkdir -p "$ROOT/reports"
chmod 700 "$ROOT/reports"

exec > >(tee "$REPORT") 2>&1
PS4='+ [$(date -u +%Y-%m-%dT%H:%M:%SZ)] ${BASH_SOURCE##*/}:${LINENO}: '
set -x

failures=0

echo "============================================================"
echo "PIXEL TENSOR SOURCE-PROVENANCE AUDIT"
echo "============================================================"
echo "UTC=$STAMP"
echo "ROOT=$ROOT"
echo "REPORT=$REPORT"
echo "MODE=READ_ONLY"
echo
echo "No source files, catalogs, evidence, or Git state will be changed."
echo "No planner or indexer will be executed."
echo

if [[ ! -d "$ROOT" ]]; then
    echo "FATAL: repository directory not found"
    exit 2
fi

cd "$ROOT"

echo "===== GIT CONTEXT (READ ONLY) ====="
git branch --show-current || true
git rev-parse HEAD || true
git status --short || true
echo

echo "===== REQUIRED INPUTS ====="
for f in \
    config/device-catalog.tsv \
    config/comparison-dimensions.tsv \
    config/indexer-capabilities.tsv \
    docs/indexing
do
    if [[ -e "$f" ]]; then
        echo "PRESENT $f"
    else
        echo "MISSING $f"
        failures=$((failures + 1))
    fi
done
echo

echo "===== DEVICE DOCUMENT INVENTORY ====="
find indexer/devices -type f -name DEVICE.md -print 2>/dev/null | sort || true
echo

echo "===== SOURCE-PROVENANCE ANALYSIS ====="

if ! python3 - "$ROOT" <<'PY'
import csv
import hashlib
import re
import sys
from pathlib import Path

root = Path(sys.argv[1])

catalog_path = root / "config/device-catalog.tsv"
dimensions_path = root / "config/comparison-dimensions.tsv"
capabilities_path = root / "config/indexer-capabilities.tsv"

def read_tsv(path):
    if not path.is_file():
        return [], []
    with path.open("r", encoding="utf-8-sig", newline="") as f:
        rows = list(csv.reader(f, delimiter="\t"))
    if not rows:
        return [], []
    header = [x.strip() for x in rows[0]]
    records = []
    for number, row in enumerate(rows[1:], start=2):
        if not row or all(not x.strip() for x in row):
            continue
        values = row + [""] * max(0, len(header) - len(row))
        records.append({
            "_line": number,
            **{header[i]: values[i].strip()
               for i in range(min(len(header), len(values)))}
        })
    return header, records

def norm(value):
    return re.sub(r"[^a-z0-9]+", " ", value.lower()).strip()

def slug(value):
    return re.sub(r"[^a-z0-9]+", "", value.lower())

def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()

def source_columns(headers):
    terms = ("source", "evidence", "reference", "citation",
             "url", "commit", "revision", "sha", "provenance",
             "document", "path", "origin")
    return [h for h in headers if any(t in h.lower() for t in terms)]

def is_identifier(name):
    n = name.lower()
    return any(x in n for x in (
        "id", "slug", "device", "codename", "name", "model",
        "dimension", "category", "group"
    ))

def is_provenance_field(name):
    n = name.lower()
    return any(x in n for x in (
        "source", "evidence", "reference", "citation", "url",
        "commit", "revision", "sha", "provenance", "document",
        "path", "origin"
    ))

def read_text(path):
    try:
        return path.read_text(encoding="utf-8", errors="replace")
    except OSError:
        return ""

def find_refs(text):
    patterns = {
        "URL": r"https?://[^\s\])}>\"']+",
        "GIT_COMMIT": r"\b[0-9a-fA-F]{40}\b",
        "SHA256": r"\b[0-9a-fA-F]{64}\b",
        "PATH_LIKE": r"(?<!\w)(?:[A-Za-z0-9_.-]+/)+[A-Za-z0-9_.-]+",
    }
    found = []
    for label, pattern in patterns.items():
        for value in re.findall(pattern, text):
            found.append((label, value))
    return found

catalog_headers, devices = read_tsv(catalog_path)
dimension_headers, dimensions = read_tsv(dimensions_path)
cap_headers, capabilities = read_tsv(capabilities_path)

docs = sorted((root / "indexer/devices").glob("*/DEVICE.md"))
doc_data = {}
for path in docs:
    text = read_text(path)
    doc_data[path.parent.name] = {
        "path": path.relative_to(root).as_posix(),
        "text": text,
        "norm": norm(text),
        "sha256": digest(path),
    }

index_docs = sorted((root / "docs/indexing").rglob("*"))
index_docs = [p for p in index_docs if p.is_file()]

print("INPUT_SUMMARY")
print(f"DEVICE_ROWS={len(devices)}")
print(f"DEVICE_COLUMNS={len(catalog_headers)}")
print(f"DIMENSION_ROWS={len(dimensions)}")
print(f"DIMENSION_COLUMNS={len(dimension_headers)}")
print(f"CAPABILITY_ROWS={len(capabilities)}")
print(f"DEVICE_DOCUMENTS={len(docs)}")
print(f"INDEXING_DOCUMENTS={len(index_docs)}")
print()

print("CATALOG_SCHEMA")
print("DEVICE_HEADERS=" + " | ".join(catalog_headers))
print("DEVICE_PROVENANCE_COLUMNS=" +
      (" | ".join(source_columns(catalog_headers)) or "NONE DETECTED"))
print()

print("DIMENSION_SCHEMA")
print("DIMENSION_HEADERS=" + " | ".join(dimension_headers))
print("DIMENSION_PROVENANCE_COLUMNS=" +
      (" | ".join(source_columns(dimension_headers)) or "NONE DETECTED"))
print()

print("DEVICE_DOCUMENT_HASHES")
for name, data in sorted(doc_data.items()):
    print(f"{name}\t{data['path']}\t{data['sha256']}")
print()

print("DEVICE_TO_DOCUMENT_MAPPING")
mapping_failures = 0
for row in devices:
    values = list(row.values())
    candidates = []
    for key, value in row.items():
        if key == "_line" or not value:
            continue
        if is_identifier(key):
            candidates.append(value)

    candidates += [
        row.get("device", ""),
        row.get("codename", ""),
        row.get("id", ""),
        row.get("name", ""),
    ]

    candidates = [slug(x) for x in candidates if x]
    candidates = [x for x in candidates if x]

    matches = []
    for dirname in doc_data:
        dslug = slug(dirname)
        if dslug and any(x == dslug or x in dslug or dslug in x
                         for x in candidates):
            matches.append(dirname)

    if len(matches) == 1:
        print(f"CATALOG_LINE={row['_line']} DOC={matches[0]}")
    elif len(matches) == 0:
        mapping_failures += 1
        print(f"CATALOG_LINE={row['_line']} DOC=NOT_MAPPED")
        print("  IDENTIFIERS=" + " | ".join(candidates[:8]))
    else:
        mapping_failures += 1
        print(f"CATALOG_LINE={row['_line']} DOC=AMBIGUOUS")
        print("  CANDIDATES=" + " | ".join(matches))
print()

print("DEVICE_FIELD_TEXTUAL_SUPPORT")
print("NOTE=Textual overlap is not independent evidence or proof.")
textual_matches = 0
textual_unmatched = 0
provenance_gaps = 0

for row in devices:
    identifiers = [
        row.get(k, "") for k in
        ("device", "codename", "id", "name", "model")
    ]
    candidates = [slug(x) for x in identifiers if x]
    matches = [
        dirname for dirname in doc_data
        if any(slug(dirname) == x for x in candidates)
    ]

    doc_text = doc_data[matches[0]]["norm"] if len(matches) == 1 else ""

    print(f"DEVICE_ROW={row['_line']}")
    for key, value in row.items():
        if key == "_line" or not value:
            continue
        if is_identifier(key):
            continue

        if is_provenance_field(key):
            if value.strip():
                print(f"  PROVENANCE_FIELD {key}={value}")
            else:
                provenance_gaps += 1
                print(f"  PROVENANCE_FIELD_EMPTY {key}")
            continue

        # Long, meaningful values only. This is a discovery aid,
        # not a semantic verification engine.
        phrase = norm(value)
        if len(phrase) >= 8 and doc_text and phrase in doc_text:
            textual_matches += 1
            print(f"  DOC_TEXT_MATCH {key}={value}")
        elif len(phrase) >= 8:
            textual_unmatched += 1
            print(f"  NO_EXACT_DOC_TEXT_MATCH {key}={value}")
    print()

print("DIMENSION_PROVENANCE_REVIEW")
for row in dimensions:
    print(f"DIMENSION_ROW={row['_line']}")
    for key, value in row.items():
        if key == "_line":
            continue
        if is_provenance_field(key):
            print(f"  {key}={value if value else 'MISSING'}")
            if not value:
                provenance_gaps += 1
    print("  RECORD=" + " | ".join(
        f"{k}={v}" for k, v in row.items() if k != "_line"
    ))
print()

print("DOCUMENT_REFERENCE_INVENTORY")
for path in docs + index_docs:
    text = read_text(path)
    refs = find_refs(text)
    rel = path.relative_to(root).as_posix()
    print(f"DOCUMENT={rel}")
    if not refs:
        print("  EXPLICIT_URL_COMMIT_HASH_PATH=NONE_DETECTED")
    for kind, value in refs:
        print(f"  {kind}={value}")
print()

print("CAPABILITY_CATALOG_REVIEW")
print("CAPABILITY_HEADERS=" + " | ".join(cap_headers))
for row in capabilities:
    print("CAPABILITY_ROW=" + str(row["_line"]) + " " +
          " | ".join(f"{k}={v}" for k, v in row.items()
                     if k != "_line"))
print()

print("SUMMARY")
print(f"DEVICE_DOCUMENT_MAPPING_PROBLEMS={mapping_failures}")
print(f"DEVICE_FIELD_TEXTUAL_MATCHES={textual_matches}")
print(f"DEVICE_FIELD_NO_EXACT_MATCHES={textual_unmatched}")
print(f"EMPTY_PROVENANCE_FIELDS={provenance_gaps}")
print()
print("INTERPRETATION")
print("1. DEVICE.md overlap only establishes that text appears in that file.")
print("2. DEVICE.md files may themselves be secondary or generated material.")
print("3. A URL, hash, or path is a reference candidate, not proof of validity.")
print("4. Missing references must remain not_established.")
print("5. No provenance status is automatically promoted to confirmed.")
print("6. Human review against primary sources is still required.")
print()

# Nonzero means the audit found catalog-to-document mapping gaps.
# Missing provenance is reported separately because schemas may
# legitimately place provenance in the device documentation.
if mapping_failures:
    print("AUDIT_RESULT=REVIEW_REQUIRED")
    sys.exit(1)

print("AUDIT_RESULT=STRUCTURAL_MAPPING_PASS")
print("CLAIM_VERIFICATION=NOT_PERFORMED")
PY
then
    failures=$((failures + 1))
fi

echo
echo "===== REPORT HASH ====="
sha256sum "$REPORT" || failures=$((failures + 1))

echo
echo "===== FINAL GIT STATE (READ ONLY) ====="
git status --short || true

echo
echo "AUDIT_FAILURES=$failures"
echo "AUDIT_REPORT=$REPORT"
echo "SOURCE_PROVENANCE_AUDIT_COMPLETE"
echo "No indexing was launched."
echo "No planner was executed."
echo "No evidence or source files were modified."
echo "No files were staged, committed, or pushed."

if (( failures > 0 )); then
    exit 1
fi

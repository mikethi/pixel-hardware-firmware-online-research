# Evidence Indexer

Entry point: `$HOME/pixel-tensor-full-index.sh`

Evidence root: `$HOME/pixel-tensor-online-index`

Run root: `$HOME/pixel-tensor-online-index/full-index`

Known source hash:
`b28801a47a42d7ef09db6196606384f38eca62ccc0c1add4385ef0fd9a9c05e0`

Known runs:
- `20261212T014557Z`: 121,472 records, 7 JSONL files.
- `20261212T015340Z`: 43,423 records, 6 JSONL files.

Known scan function: `scan_local_file`.

Known performance concern: `tarfile.is_tarfile(path)` is called during local
file scanning. Review the exact current source and line numbers before
modifying it.

Do not assume an index run is missing until the run directory and its
artifacts have been inspected.

# Retraction v2 Database Schema

Documented known schema. Verify the actual production schema before migration.

## runs
- `run_key TEXT PRIMARY KEY`
- `run_path TEXT UNIQUE`
- `provenance_status`
- `source_inventory_json`
- `state`
- `imported_at`
- `changed_at`

## records
- `record_id TEXT PRIMARY KEY`
- `run_key`
- `source_file`
- `line_number`
- `payload_json`
- `fingerprint`
- `active INTEGER CHECK(active IN (0,1))`
- `UNIQUE(run_key, source_file, line_number)`

## events
- `event_id INTEGER PRIMARY KEY AUTOINCREMENT`
- `run_key`
- `event_time`
- `action`
- `detail_json`

Index: `records_run_active` on `(run_key, active)`.

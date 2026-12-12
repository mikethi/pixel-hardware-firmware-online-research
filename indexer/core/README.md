# Shared indexing core

This directory is reserved for adapters around the existing full indexer.

Integration requirements:
- Inspect the existing indexer's actual CLI and functions first.
- Reuse existing discovery, parsing, hashing and provenance behavior.
- Do not fork or duplicate indexing logic without a demonstrated need.
- Keep source evidence immutable.
- Every run must identify its device, source, timestamp and indexer version.
- Never silently reuse another device's output directory.

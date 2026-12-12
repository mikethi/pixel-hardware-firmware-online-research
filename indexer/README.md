# Multi-device Pixel indexing

Husky is the canonical comparison baseline.

The existing full indexer remains the established indexing implementation.
Its interface and output contract must be inspected before orchestration is
connected. Do not create a second indexer or evidence database.

Shared code belongs under core/. Device-specific configuration and derived
outputs belong under devices/<device_id>/.

Comparison reads device evidence; it must not rewrite source evidence.

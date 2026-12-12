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

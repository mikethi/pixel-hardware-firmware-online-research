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

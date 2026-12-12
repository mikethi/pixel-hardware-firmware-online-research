# Husky U-Boot / Bare-Metal Integration

Target work includes Husky board initialization, DRAM layout, UFS integration,
device tree, APKBUILD, DTB, board configuration, and runtime API compatibility.

Implementation should remain bare-metal. Linux userspace observations may
support research or validation but are not a substitute for U-Boot runtime
implementation.

For each change record:
- Repository and branch.
- Exact source commit.
- APKBUILD and patch references.
- Kconfig and Makefile integration.
- Board source and header references.
- DTS/DTB and defconfig references.
- Build dependencies and toolchain.
- Static checks and build results.
- Hardware validation status.
- Rollback procedure.

Do not claim hardware validation when only a build or static check passed.

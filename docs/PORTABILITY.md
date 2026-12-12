# Portability

The platform repository is designed to run from either Termux or WSL.

- The platform root is resolved from `$HOME`.
- External subsystem paths are resolved from `$HOME`.
- Do not assume Termux's `/data/data/...` path exists in WSL.
- Do not assume WSL's `/home/...` path exists in Termux.
- Detect the runtime environment before invoking platform-specific commands.
- External evidence, databases, and source trees are not copied or migrated
  automatically by this repository.
- Optional historical and candidate paths may not exist on every installation.
- Verify path existence before invoking any subsystem.

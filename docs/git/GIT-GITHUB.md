# Git and GitHub Operational Contract

The menu supports local Git and GitHub workflows. It does not grant blanket
authorization to publish.

Before a remote write, inspect account, repository, URLs, branch, destination,
working tree, and allowlist.

Protected:
- `main`
- `master`
- owner `derekross`

Push destinations are default-deny. Exact authorization must be recorded in
`config/authorized-push-slugs.txt` after the user explicitly approves it.

The historical investigation-log destination is purpose-limited:
`mikethi/zuma-ldfw-investigation-logs-20261204`

Do not configure it as a default remote for unrelated work.

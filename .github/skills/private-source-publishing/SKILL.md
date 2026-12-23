---
name: private-source-publishing
description: Capture and publish Apple app changes without personal data, signing material, account state or unreviewed Git history.
---

# Private source publishing

Start with a content-minimized repository and private visibility unless the user
explicitly chooses public. Repository ownership and hosting metadata identify
the GitHub account; private visibility is not anonymity.

## Before capture

Inspect source status and provenance. Do not copy `.git`, Git history, local
builds, DerivedData, archives, logs, certificates, provisioning profiles, device
IDs, account screenshots, browser bookmarks/history, live account exports,
Keychains, credentials, personal workspace paths or user settings.

Store pinned upstream revisions plus reviewed patches and added files. Use
`tools/capture_sources.py`; extra private display names can be supplied through
its local `--private-brand` option without storing those names in the recipe.
The normalizer strips development teams, replaces bundle IDs with neutral
examples and removes personal home-directory prefixes. Keep OAuth client IDs
distinct from secrets. Never rely on normalization as a complete privacy audit.

Review text patches, added JavaScript/Swift/Objective-C, binary artwork and
metadata. Exclude real account media. Synthetic fixture artwork may still come
from external hosts at runtime; do not save authenticated screenshots to Git.
Preserve required upstream copyright/license attribution even when minimizing
personal application configuration. Do not relicense code you do not own.

## Gate before committing

```bash
python3 -m unittest discover -s tests -v
python3 tools/check_privacy.py
git diff --check
git diff --cached --stat
```

Use local `--deny` inputs to check additional private identifiers without putting
them into the scanner or its tests. The scanner reports file/line/rule, never the
sensitive value. Review the staged diff and filenames too: pattern matching
cannot establish the absence of all personal information.

Configure a neutral author for this repository if requested; do not inherit an
employer identity. Create a fresh root commit rather than pushing upstream
history that has not been reviewed. Do not publish, change remotes, change
visibility or force-push unless the user authorized that operation.

Verify the GitHub repository is private, pushed HEAD matches local HEAD, the
working tree is clean, and ahead/behind counts are zero. Do not promise continuous
sync: ordinary Git pushes or separately approved automation are required.

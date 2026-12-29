# FIX-CTLD-TOOLS-LOCAL-UPKEEP - ctld-tools local app and release upkeep

Status: merged (PR #435)

## Scope

- The ctld-tools local web app only answers the page it opened.
- Installing keeps a `<name>.miz.bak` copy of the mission; an emptied number field keeps its value.
- Workflows: read-only default permissions, pinned actions and tools, tests before a release, SHA-256
  files attached to it. Documentation dependencies pinned.
- Shared Claude Code settings no longer allow every shell command.

## Out of scope

- Lua load check of `CTLD.lua` in the release job.
- Other numeric fields of the editors.
- Branch protection (a repository setting).

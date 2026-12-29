# FIX-CTLD-TOOLS-UPKEEP - ctld-tools and release upkeep

Status: merged (PR #436)

## Scope

- ctld-tools: internal updates to the local web app.
- Installing keeps a `<name>.miz.bak` copy of the mission; an emptied number field keeps its value.
- Workflows and documentation dependencies: pinned versions, tests before a release, checksum files.
- Shared Claude Code settings tidied.

## Out of scope

- Lua load check of `CTLD.lua` in the release job.
- Other numeric fields of the editors.

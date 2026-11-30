# 02 — Live check: stop and start a JTAC three times, as VMCT markers do

**Status:** ⬜ ready · **Type:** HITL (the mission must be reloaded on the new build and the user must be in game; no visual check)

## Parent

[PRD — FIX-JTAC-STOP-AUTOLASE](../PRD.md), issue [#333](https://github.com/VEAF/CTLD/issues/333). Stories 2, 3, 12, 13 and 19.

## What to build

Before the pull request, the fix is checked in a running mission. Injection goes through the HTTP runner, never the MCP tool.

- **An automatic scenario with no player**, tier `auto-check`: an enemy ground target and a ground JTAC group named `JTAC 1 6 8 8` are spawned **several kilometres from the player's aircraft** (nothing is ever spawned near a player's unit).
- **It checks** that the JTAC lases, then stops and starts it three times under the same name, as three VMCT markers would. After each start: the JTAC is registered and out of standby, it lases again on the right code, and a single loop runs (loop passes counted over a minute).
- **Everything is removed** at the end: the groups, the registry entry, every replaced function.

The result is recorded in this ticket, with the log lines that prove it. Then issue #333 is answered with what changed and closed.

## Acceptance criteria

- [ ] Each check is recorded PASS or FAIL with its proof.
- [ ] Nothing the scenario created or replaced is left in the mission afterwards.
- [ ] Issue #333 is answered and closed with a comment.

## Blocked by

- [01 — A JTAC stopped by script is deregistered, and runs a single loop](01-stop-deregisters-one-loop.md)

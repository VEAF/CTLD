# 02 — Replay stage A in game

**Status:** ⬜ ready · **Type:** HITL (the mission reloaded on the new build, the user in game)

## Parent

[PRD — REFACTOR-PARASIM-MODULE](../PRD.md). Story 16.

## What to build

Stage A of the animated troop parachute scenario (the drop handed to ParaSimNative over Batumi's runway) replayed once on the new build, through the HTTP runner, never the MCP tool. Its 13 checks must pass as they did for FEAT-PARASIM-PARADROP; the result is recorded in this ticket with the log lines, and the map is cleaned afterwards.

## Acceptance criteria

- [ ] Stage A passes 13/13 on the new build.
- [ ] The result is recorded here with its log lines.
- [ ] Nothing the scenario created is left in the mission afterwards.

## Blocked by

- [01 — Move the ParaSim code into the CTLDParaSim module](01-move-into-ctldparasim.md)

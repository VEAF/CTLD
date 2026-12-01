# 04 — Live check

**Status:** ⬜ ready · **Type:** HITL (the mission reloaded on the new build, the user watches the group)

## Parent

[PRD — FEAT-IMMOBILE-TYPES-MARCH](../PRD.md). Story 24.

## What to build

An automatic scenario with no player, over the HTTP runner (never the MCP tool), several kilometres from the user's aircraft (never near a player's unit): a scripted spawn of a test template with a mortar and its servant and a DCS `JTAC` unit, sent on a route of about 300 m.

- **At departure:** the mortar is off the field and recorded as carried; the JTAC's stand-in stands under the same unit name.
- **During the march:** the group moves.
- **At arrival:** the mortar stands 1 m from its servant; the JTAC has its real type.
- The group stays on the ground until the user has seen it, then the scenario cleans up (stage / `CLEAN` pattern, as in the animated parachute scenario).

The result is recorded in this ticket with the log lines.

## Acceptance criteria

- [ ] Each check recorded PASS or FAIL with its proof.
- [ ] The user's visual check recorded.
- [ ] Nothing the scenario created is left in the mission afterwards.

## Blocked by

- [02 — An immobile JTAC marches under a stand-in](02-jtac-stand-in.md)

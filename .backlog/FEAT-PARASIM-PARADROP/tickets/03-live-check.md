# 03 — Live check in DCS with ParaSimNative 0.3.0

**Status:** ⬜ ready · **Type:** HITL (the mission must be reloaded on the new build, and the user checks the visual)

## Parent

[PRD — FEAT-PARASIM-PARADROP](../PRD.md). Stories 20 and 24.

## What to build

Before the pull request, the animated troop parachute is checked in a running mission with ParaSimNative 0.3.0 installed. Injection goes through the HTTP runner, never the MCP tool.

- **An automatic scenario with no player:**
  - an AI transport is spawned in flight, several kilometres from the player's aircraft, over open ground: nothing is ever spawned near a player's unit;
  - it carries a group shaped like CTLD's templates (riflemen, M249, RPG, JTAC, a mortar and its servant), and CTLD's troop parachute is triggered on it.
- **It checks:**
  - the group recreated under its name, with its real types and unit names;
  - the servant 1 m from its mortar;
  - the JTAC registered for the laser;
  - the group registered as dropped, with its order given;
  - the parachute-landed event published once;
  - the announcement made with ParaSim's descent rate.
- **Then, in the same scenario:** ParaSim hidden, and ParaSim answering "not ready" (its readiness replaced for the test). Both times, the virtual troops parachute runs and the log says why.
- **Everything is cleaned up** at the end: the transport, the groups, the replaced functions.
- **The user's visual check:** a troop parachute from his own aircraft, to judge what a pilot sees (the jumps, the canopies, the scatter, the group on the ground). A script cannot judge this.

The result is recorded in this ticket, with the log lines that prove it.

## Acceptance criteria

- [ ] Each check of the nominal case is recorded PASS or FAIL with its proof.
- [ ] The fallback with ParaSim hidden and with ParaSim not ready is recorded PASS or FAIL, with the log line.
- [ ] Nothing the scenario created or replaced is left in the mission afterwards.
- [ ] The user's visual check is recorded.

## Blocked by

- [01 — Hand the parachuted group to ParaSimNative, act on its signal, fall back otherwise](01-hand-the-group-to-parasim.md)

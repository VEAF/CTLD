# 04 — Live check

**Status:** ✅ done (PR #347) · **Type:** HITL (the mission reloaded on the new build, the user watches the group)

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

- [x] Each check recorded PASS or FAIL with its proof.
- [x] The user's visual check recorded.
- [x] Nothing the scenario created is left in the mission afterwards.

## Result (2026-12-01, `Test_CTLDNEXT_01.miz`, the user in `c130-1` 3.8 km away): PASS 8/8, after one fix

Scenario `tests/dcs/noPlayer/scenario_immobile_types_march.lua`, HTTP runner. Group `TroopGrp_IMT_Mix-1` (template
`IMT Mix`: `INF-2`, `INF-3`, `MORTAR-4` 2B11, `SVNT-5` its servant, `JTAC-6` of the DCS `JTAC` type through
`componentTypes`), 4 km north-east of Batumi's runway, sent 300 m further north-east.

**First run: FAIL on D.1.** `march: … sets off with 1 carried and 1 stand-in unit(s)`, the group walked off, but the
mortar was still on the field (the user's screenshots: the servant gone with the group, `MORTAR-4` alone). Cause: the
mortar destroyed at departure was still listed among the group's units when the stand-in rebuild ran in the same
instant, and was put back. Fixed (a departure rebuild never puts back a carried mortar), with a busted case that keeps
the destroyed unit listed in that instant: red before, green after.

**Second run, on the fixed build: PASS 8/8.**

```
march: 'TroopGrp_IMT_Mix-1' sets off with 1 carried and 1 stand-in unit(s)
[IMT] PASS D.1 the mortar is off the field and carried
[IMT] PASS D.2 the JTAC walks as a rifleman under its name
[IMT] PASS M.1 the group moves
march: 'TroopGrp_IMT_Mix-1' arrived, rebuilt with its immobile units
[IMT] PASS A.0 the march ended · A.1 the mortar is back beside its servant · A.2 the JTAC has its own type
[IMT] PASS A.3 the group is still a dropped group
[IMT] [IMT] PASS 8/8
```

The group walked strung out over 90 m: the lead rifleman reached 40 m from the destination ("arrived", as the rule
says: a unit within 50 m) while the servant was 132 m behind; the mortar came back beside the servant, 131 m from the
destination.

**The user's visual check:** the mortar disappeared at departure and the four units walked together; at arrival the
mortar stood again beside its servant (screenshot `SVNT-5` / `MORTAR-4`).

**Cleanup:** stage `CLEAN` removed the group; no group or march left.

## Blocked by

- [02 — An immobile JTAC marches under a stand-in](02-jtac-stand-in.md)

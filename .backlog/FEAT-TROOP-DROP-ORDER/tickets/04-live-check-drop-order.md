# 04 — Live check of the drop order in DCS

Status: done · AFK · Blocked by: 01 · Stories: 18

## What to build

An automatic scenario (`-- @tier: auto`, from `tests/dcs/_template_scenario.lua`), run over the HTTP runner
(`tools/integration-runner/run_scenarios.py`, never the MCP tool) on the test mission, far from any player (more than
500 m from every player unit): three groups of a test troop template spawned by script, one per drop order, beside a
waypoint zone and an enemy ground group placed so that each value has a different expected destination. About 30 s
later each group has moved toward its expected destination (closer to it than at the drop). Full cleanup at the end.
DCS is started and the coalition chosen by script; no in-game visual check by the user.

## Acceptance criteria

- [x] The scenario passes against the rebuilt `CTLD.lua`, with its per-check results recorded here.
- [x] Each group's destination checked: default → the waypoint zone it lands in (or enemy), `zoneOnly` → the nearest
  waypoint zone, `enemyOnly` → the enemy group.
- [x] Cleanup verified: no group, unit or zone object left by the scenario.
- [x] Run before the PR is opened.

## Deviations

- Four groups instead of three: a fourth `enemyOnly` group with a 100 m search distance and no enemy in range checks
  that a group with nothing that fits stays where it was dropped.
- One rifleman per group, spawned by script and given its order through the drop routing (`_orderDropped`) with each
  value, rather than a test troop template: every drop path calls that routing, and the unit tests cover each path.
  The scenario also checks how a template's drop order is read (a value, the old names, an unknown value, every loaded
  template).
- The area is about 34 km from the player's slot (the scene headings scenario's anchor was 1.3 km from uh2), on dry
  ground with 21 m of relief. Two checks make sure the test zone and the test enemy are the nearest of the mission.

## Result (2026-12-15)

`tests/dcs/noPlayer/scenario_troop_drop_order.lua` over the HTTP runner, DCS started by script on
`Test_CTLDNEXT_01.miz` with the rebuilt `CTLD.lua`, blue coalition, slot uh2: **PASS 26/26** in 30.9 s.

| Group | Drop order | Moved in 30 s | Off its target | Off the other target |
|---|---|---|---|---|
| A, inside the zone | `zoneThenEnemyThenWander` | 108 m | 0° (zone) | 180° (enemy) |
| B, outside every zone | `zoneOnly` | 108 m | 0° (zone) | 47° (enemy) |
| C, inside the zone | `enemyOnly` | 107 m | 8° (enemy) | 157° (zone) |
| D, no enemy within 100 m | `enemyOnly` | 0 m | stays put | — |

Cleanup checked afterwards in the mission: no group of the scenario and no test zone left.

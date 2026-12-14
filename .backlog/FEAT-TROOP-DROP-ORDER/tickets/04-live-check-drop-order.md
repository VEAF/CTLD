# 04 — Live check of the drop order in DCS

Status: ready · AFK · Blocked by: 01 · Stories: 18

## What to build

An automatic scenario (`-- @tier: auto`, from `tests/dcs/_template_scenario.lua`), run over the HTTP runner
(`tools/integration-runner/run_scenarios.py`, never the MCP tool) on the test mission, far from any player (more than
500 m from every player unit): three groups of a test troop template spawned by script, one per drop order, beside a
waypoint zone and an enemy ground group placed so that each value has a different expected destination. About 30 s
later each group has moved toward its expected destination (closer to it than at the drop). Full cleanup at the end.
DCS is started and the coalition chosen by script; no in-game visual check by the user.

## Acceptance criteria

- [ ] The scenario passes against the rebuilt `CTLD.lua`, with its per-check results recorded here.
- [ ] Each group's destination checked: default → the waypoint zone it lands in (or enemy), `zoneOnly` → the nearest
  waypoint zone, `enemyOnly` → the enemy group.
- [ ] Cleanup verified: no group, unit or zone object left by the scenario.
- [ ] Run before the PR is opened.

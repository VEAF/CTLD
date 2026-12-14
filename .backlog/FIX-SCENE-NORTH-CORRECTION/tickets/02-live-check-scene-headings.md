# 02 — Live check in DCS: each scene object has its expected heading

Status: ready · AFK · Blocked by: 01 · Stories: 11

## What to build

An automatic `noPlayer` scenario, injected over the HTTP runner (never the MCP tool), on the test mission (Caucasus, where grid north departs from true north): a FARP scene played at an AI helicopter far from the player, the real heading of each object it placed read back from DCS and compared with the expected heading, then everything cleaned up. Run before the PR is opened.

## Acceptance criteria

- [ ] A new scenario from `tests/dcs/_template_scenario.lua`, tier `auto`, modelled on `scenario_farp_countryside_spawn.lua`; nothing spawned within tens of metres of a player unit.
- [ ] For each object of the scene's polar steps: real heading (from the object's position) = reference heading + step's relative heading, within ±1°.
- [ ] Full cleanup (scene objects, AI helicopter), checked by the scenario.
- [ ] CTLD rebuilt and the mission restarted before the run; the scenario passes; the result (date, map, objects checked, largest deviation) recorded in this ticket.
- [ ] No visual check by the user (his decision, 2026-12-14).

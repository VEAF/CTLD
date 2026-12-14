# 02 — Live check in DCS: each scene object has its expected heading

Status: merged (PR #372; live check 2026-12-14) · AFK · Blocked by: 01 · Stories: 11

## What to build

An automatic `noPlayer` scenario, injected over the HTTP runner (never the MCP tool), on the test mission (Caucasus, where grid north departs from true north): a FARP scene played at an AI helicopter far from the player, the real heading of each object it placed read back from DCS and compared with the expected heading, then everything cleaned up. Run before the PR is opened.

## Acceptance criteria

- [x] A new scenario from `tests/dcs/_template_scenario.lua`, tier `auto`, modelled on `scenario_farp_countryside_spawn.lua`; nothing spawned within tens of metres of a player unit.
- [x] For each object of the scene's polar steps: real heading (from the object's position) = reference heading + step's relative heading, within ±1°.
- [x] Full cleanup (scene objects, AI helicopter), checked by the scenario.
- [x] CTLD rebuilt and the mission restarted before the run; the scenario passes; the result (date, map, objects checked, largest deviation) recorded in this ticket.
- [x] No visual check by the user (his decision, 2026-12-14).

## Deviations from the plan

- The reference is a unit double turned 37° (as `playSceneAtPos` builds one, but not facing north), not an AI helicopter: the scene reads the same `getPoint` / `getPosition` either way, and nothing is left to remove. A heading other than 0 makes a wrong frame show.
- The scene is a test model of polar steps with statics only (tent, ammo storage, windsock, tent; relative headings 0, 90, 220, 310), not a built-in FARP scene: removing a FARP during a mission is unsafe (it once crashed DCS), and these are the same registry entries the FARP scenes use.
- DCS removes a destroyed static at a later frame, so the cleanup check runs two seconds after the scene is destroyed.

## Result (2026-12-14)

- `tests/dcs/noPlayer/scenario_scene_object_headings.lua`, run with `run_scenarios.py --scenario scenario_scene_object_headings` on `missions/Test_CTLDNEXT_01.miz` (Caucasus), DCS started on that mission by the workshop's `tools/dcs.py` with the rebuilt `CTLD.lua` of commit 065545d (checked first: the loaded `getNorthCorrectionInRadians` returns the `math.atan2` angle).
- Place: x = -356482, z = 616908, more than 500 m from the only player (Mi-8MT). North correction there: **-5.786°**; the old code's `atan(dz)` was -89.995° (dz = -11 263 m), so it turned every object by about +90°.
- **PASS 8/8**: 4 objects, headings 37.00, 127.00, 257.00, 347.00 for 37, 127, 257, 347 expected; **largest deviation 0.000°**; every object destroyed, none left at the place (searched afterwards).

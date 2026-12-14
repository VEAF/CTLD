# 02 — Live check in DCS: parachuted troops carry the landed troops' names

Status: merged (PR #373; live check 2026-12-14) · AFK · Blocked by: 01 · Stories: 12

## What to build

The existing automatic scenario `tests/dcs/noPlayer/scenario_animated_troop_parachute.lua` (an AI transport drops a mixed group kilometres from the player, with ParaSimNative, then with the virtual fallback) gains checks on the names of the groups and units it drops. Run over the HTTP runner (never the MCP tool) before the PR is opened.

## Acceptance criteria

- [x] For each drop (animated, then virtual): the group's name is `TroopGrp_<sanitised template>-<id>`; every unit's name is `<ROLE>-<id>`, the JTAC's starting with `JTAC-` and the servant's with `SVNT-`.
- [x] The scenario's existing checks still pass (group recreated, servant beside the mortar, JTAC registered, dropped group registered and ordered, landing event once, cleanup).
- [x] CTLD rebuilt and the mission restarted before the run; the result (date, checks passed, names seen) recorded in this ticket.
- [x] No visual check required (the user's decision, 2026-12-14). The user watched the drop from the `uh2-1` slot anyway and saw the canopies and the landing.

## Notes

- A virtual group that has already started marching has its mortar carried by its servant (ADR 0031), so the mortar is out of the group while it marches. The name check therefore lets a marching group skip its `MORTAR` unit. The first run failed only on that (`6 units for 7`); every name was right.
- The scenario's drops are over Batumi; the observer was in the slot `uh2-1`, 465 m from the airbase centre. DCS was started by the workshop's `tools/dcs.py` with the blue coalition chosen by script.

## Result (2026-12-14)

- `run_scenarios.py --scenario scenario_animated_troop_parachute --poll-timeout 500` on `missions/Test_CTLDNEXT_01.miz` (Caucasus), ParaSimNative 0.3.1, rebuilt `CTLD.lua` of commit 09c150c: **PASS 23/23**.
- Animated (ParaSimNative): `TroopGrp_ATP_Mix-41` = `INF-42, INF-43, MG-44, AT-45, MORTAR-46, SVNT-47, JTAC-48`; JTAC registered for the laser, servant 1 m from its mortar, group registered and ordered, `OnTroopsParachuteLanded` once.
- Virtual, ParaSim hidden: `TroopGrp_ATP_Mix-25` = `INF-26, INF-27, MG-28, AT-29, SVNT-31, JTAC-32` (marching, mortar carried).
- Virtual, ParaSim not ready: `TroopGrp_ATP_Mix-33` = `INF-34, INF-35, MG-36, AT-37, SVNT-39, JTAC-40` (marching, mortar carried).
- The ground groups were then removed with the scenario's `CLEAN` stage.

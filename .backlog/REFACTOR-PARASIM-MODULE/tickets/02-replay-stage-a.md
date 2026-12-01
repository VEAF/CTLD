# 02 — Replay stage A in game

**Status:** ✅ done (PR #346) · **Type:** HITL (the mission reloaded on the new build, the user in game)

## Parent

[PRD — REFACTOR-PARASIM-MODULE](../PRD.md). Story 16.

## What to build

Stage A of the animated troop parachute scenario (the drop handed to ParaSimNative over Batumi's runway) replayed once on the new build, through the HTTP runner, never the MCP tool. Its 13 checks must pass as they did for FEAT-PARASIM-PARADROP; the result is recorded in this ticket with the log lines, and the map is cleaned afterwards.

## Acceptance criteria

- [x] Stage A passes 13/13 on the new build.
- [x] The result is recorded here with its log lines.
- [x] Nothing the scenario created is left in the mission afterwards.

## Result (2026-12-01, `Test_CTLDNEXT_01.miz` reloaded on the new build, ParaSimNative 0.3.0): PASS 13/13

The new build was loaded (`CTLDParaSim` present); the user in `c130-1`, 796 m from the runway centre.

```
[ParaSimNative] drop 1 (ParaSimNative_G135_1): 6 paratroopers from ATP_C130-1 as group ATP Mix-1
[CTLD][INFO] parachuteTroops: 'ATP Mix-1' handed to ParaSimNative (7 units)
[ATP] PASS A.1 the group is handed to ParaSim · A.2 the group left the hold · A.3 the announcement uses ParaSim's descent rate
[ATP] PASS A.3b during the descent, every jumper exists under its final name
[ParaSimNative] group ATP Mix-1 rebuilt: 7 units (landed 6, lost 0, refused 0)
[CTLD][INFO] parachuteTroops: startLaseTroopUnit('JTAC-ATP Mix-1-7')
[ATP] PASS A.4 OnTroopsParachuteLanded fired · A.5 once · A.6 the group exists under its name
[ATP] PASS A.7 real types and names · A.8 the servant 1 m from its mortar · A.9 the JTAC lased · A.10 registered · A.11 ordered
[ATP] [ATP] PASS 13/13
```

The log lines are the same as with the pre-refactor build (FEAT-PARASIM-PARADROP ticket 03). Cleanup: stage `CLEAN`
removed `ATP Mix-1`; no `ATP…` or `ParaSimNative_…` group left.

## Blocked by

- [01 — Move the ParaSim code into the CTLDParaSim module](01-move-into-ctldparasim.md)

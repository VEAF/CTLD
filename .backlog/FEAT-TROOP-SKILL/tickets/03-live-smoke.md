# 03 — Live smoke test

**Status:** ✅ done · **Type:** HITL (the mission reloaded on the new build)

## Parent

[PRD — FEAT-TROOP-SKILL](../PRD.md). Story 22.

## What to build

In a running mission on the new build, through the HTTP runner (never the MCP tool), several kilometres from the user's aircraft: the setting is loaded (its value read back), `setTroopSkill` accepts a valid value and refuses an unknown one, and a troop group spawned by script appears normally. The skill itself cannot be read from the mission; the user may confirm the real level with his own engine probe, outside every repository. Everything is removed afterwards. The result is recorded in this ticket.

## Acceptance criteria

- [x] The setting's value, the two `setTroopSkill` answers and the spawned group recorded with their log lines.
- [x] Nothing the test created is left in the mission afterwards.

## Result — 2026-12-01, PASS 6/6

`tests/dcs/noPlayer/scenario_troop_skill.lua` (tier auto-check) over the HTTP runner, on Test_CTLDNEXT_01.miz reloaded with the new build; the group was spawned 5 km from the user's aircraft.

```
[TSK] troopSkill = Excellent
[WARN] setTroopSkill: unknown skill 'Expert' refused (Average, Good, High, Excellent or Random)
[INFO] setTroopSkill: troop groups that appear from now on get the skill 'Good'
CTLDTroopManager:spawnGroupAtPoint — 'TroopGrp_Anti_Air-1' spawned (blue, 5 units)
[TSK] group TroopGrp_Anti_Air-1: 5 unit(s) handed with skill Good
[TSK] PASS 3.3 the group exists in DCS with its units
[TSK] PASS 6/6 (cleanup done)
```

Cleanup: the group destroyed and removed from CTLD's dropped groups, the runtime level cleared (CTLD back to `troopSkill`), `coalition.addGroup` restored. The real level DCS resolved was not read (no mission API); the user may confirm it with his own engine probe.

## Blocked by

- [02 — `setTroopSkill`, and the skill that travels with the group](02-set-troop-skill-and-group-skill.md)

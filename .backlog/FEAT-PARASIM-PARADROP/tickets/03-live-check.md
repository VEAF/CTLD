# 03 — Live check in DCS with ParaSimNative 0.3.0

**Status:** ✅ done (PR #336) · **Type:** HITL (the mission must be reloaded on the new build, and the user checks the visual)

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

- [x] Each check of the nominal case is recorded PASS or FAIL with its proof.
- [x] The fallback with ParaSim hidden and with ParaSim not ready is recorded PASS or FAIL, with the log line.
- [x] Nothing the scenario created or replaced is left in the mission afterwards.
- [x] The user's visual check is recorded.

## Result (2026-11-30, `Test_CTLDNEXT_01.miz`, ParaSimNative 0.3.0, real time)

Scenario `tests/dcs/noPlayer/scenario_animated_troop_parachute.lua`, injected with the HTTP runner. One AI C-130,
`ATP_C130` (unit `ATP_C130-1`), flies a straight line at heading 240 over the centre of Batumi's runway, 450 m above
the runway at 90 m/s. Each drop has its own target: A (ParaSim) the runway's centre, B (ParaSim hidden) 4 km
east-north-east, C (ParaSim not ready) 1.2 km south-west. At the user's request each drop was run on its own pass
(`_SCN_ATP_STAGE` = `A`, `B`, `C`), the user confirming the group on the ground before the next one, and the map
cleaned (`_SCN_ATP_STAGE` = `CLEAN`) between passes.

**A — the animated troop parachute: PASS 13/13.**

```
[ParaSimNative] drop 4 (ParaSimNative_G2302_4): 6 paratroopers from ATP_C130-1 as group ATP Mix-8
[CTLD][INFO] parachuteTroops: 'ATP Mix-8' handed to ParaSimNative (7 units)
[ATP] PASS A.0 transport in the air · A.1 the group is handed to ParaSim · A.2 the group left the hold
[ATP] PASS A.3 the announcement uses ParaSim's descent rate
[ATP] descent: JTAC-ATP Mix-8-7 (Soldier M4, group ParaSimNative_G2302_4_06, coalition 2) 202 m above the ground ...
[ATP] PASS A.3b during the descent, every jumper exists under its final name
[ParaSimNative] group ATP Mix-8 rebuilt: 7 units (landed 6, lost 0, refused 0)
[CTLD][INFO] parachuteTroops: startLaseTroopUnit('JTAC-ATP Mix-8-7')
[ATP] PASS A.4 OnTroopsParachuteLanded fired · A.5 once · A.6 the group exists under its name
[ATP] landed: ATP Mix-8-3 (Soldier M249) 54 m · ATP Mix-8-4 (Paratrooper RPG-16) 96 m · ATP Mix-8-5 (2B11 mortar) 188 m
          · SVNT-ATP Mix-8-6 (Soldier M4 GRG) 189 m · JTAC-ATP Mix-8-7 (Soldier M4 GRG) 265 m from the runway centre
[ATP] PASS A.7 every unit stands under its name with its real type · A.8 the servant is 1 m from its mortar
[ATP] PASS A.9 the JTAC is registered for the laser · A.10 registered as dropped · A.11 the group got its order
```

**B — ParaSim hidden: PASS 4/4.** The group `ATP Mix-9` landed 69 m from its target, 83 s after the drop.

```
[CTLD][INFO] CTLDTroopManager: animated troop parachute not used (ParaSimNative is not installed): virtual troops parachute
```

**C — ParaSim not ready: PASS 4/4.** The group `ATP Mix-10` landed 39 m from its target.

```
[CTLD][INFO] CTLDTroopManager: animated troop parachute not used (ParaSimNative is not ready: ATP test): virtual troops parachute
```

**Cleanup.** After `CLEAN`, no group named `ATP…` or `ParaSimNative_…` remains, the hold of `ATP_C130-1` is empty and
every replaced function is restored (`finish`).

**The user's visual check**, from the player's UH-1 parked at Batumi, about 500 m from the C-130's track (the user
chose to watch an AI drop rather than parachute from the player's own aircraft): the C-130 and the canopies of A seen;
the group of each pass seen on the ground; no canopy for B and C, as expected from the virtual troops parachute.

**Earlier attempts, not counted.**
- Two runs over the sea north of Batumi: the six paratroopers were lost in the water (`rebuilt: 0 units (landed 0,
  lost 6, refused 0)`), and CTLD logged `no unit of 'ATP Mix-4' reached the ground (lost 6, refused 0)`, as designed.
  The scenario was moved over the runway.
- One full run over the runway: 19/20. A.9 failed because the scenario boarded the group without its JTAC slot; the
  scenario now numbers the slots as boarding does (`CTLDTroopManager._ROLE_ORDER`), and A.9 passed on the next run.
  The rebuilt group was also removed at once by the cleanup, so the user could not see it: the groups now stay on the
  ground until `CLEAN`.

**Seen in passing (outside this lot, recorded in `dev/roadmap.md`).** Once down, the group set off on its dropped-group
order; the servant followed, the mortar stayed at its landing point: the `2B11 mortar` has `MaxSpeed = 0` in DCS.

## Blocked by

- [01 — Hand the parachuted group to ParaSimNative, act on its signal, fall back otherwise](01-hand-the-group-to-parasim.md)

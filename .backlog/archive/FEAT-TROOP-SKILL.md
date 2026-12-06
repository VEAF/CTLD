# FEAT-TROOP-SKILL

**Status:** merged (PR #348). Compacted from `FEAT-TROOP-SKILL/` on 2026-12-06; the ticket files live on in git history.

The AI skill of CTLD's troops was fixed in code and inconsistent (v1 Excellent, v2 registry High, parachutes random by omission, march rebuild High). A ctld-tools setting `troopSkill` (default Excellent, v1 parity), a runtime `setTroopSkill` for the groups to come, and a level that travels with each group.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-troop-skill-setting` | ✅ done (PR #348) | 01 — The `troopSkill` setting, applied to every troop CTLD spawns |
| `02-set-troop-skill-and-group-skill` | ✅ done (PR #348) | 02 — `setTroopSkill`, and the skill that travels with the group |
| `03-live-smoke` | ✅ done (PR #348) | 03 — Live smoke test |

## PRD

## FEAT-TROOP-SKILL — the AI skill of CTLD's troops, set by the mission maker and changeable during the mission

**Status:** ✅ merged (PR #348) — decisions taken in the grill of 2026-12-01 (below); live smoke PASS 6/6.

No GitHub issue: follows the skill limit found in FEAT-IMMOBILE-TYPES-MARCH (PR #347) and the user's engine investigation of 2026-12-01. Formalizes the skill part of the `dev/roadmap.md` entry "Besoins non couverts par l'API de mission".

### Problem Statement

The AI skill of the troops CTLD spawns is fixed in the code, and not even consistent:

- CTLD v1 gave every troop unit `Excellent`.
- CTLD v2 gives `High` to the troops its object registry spawns (unloaded from a helicopter or a vehicle, redeployed after an extraction, fast-roped, spawned by a script).
- The virtual troops parachute and the animated troop parachute (ParaSimNative) give no skill at all, so DCS draws a random level for each soldier when it appears (found by the engine investigation: a unit created with no skill, or an unknown one, gets its own random level).
- The march rebuild of ADR 0031 gives `High` to every unit it recreates, because the mission scripting API cannot read a unit's skill: a parachuted group becomes uniformly `High` after its march.

A mission maker cannot choose how good CTLD's troops are, nor change it while the mission runs.

### Solution

A setting, `troopSkill`, editable in ctld-tools, sets the skill of every troop unit CTLD spawns: `Average`, `Good`, `High`, `Excellent`, or `Random` (DCS draws a level per soldier). Its default is `Excellent`, as in CTLD v1. A mission script can change it during the mission with one call; the groups that appear after the call get the new level, those already in the field keep theirs.

CTLD remembers the skill it gave each troop group, so a group keeps its level for its whole life: when the march rebuilds it, and when a pilot extracts it and drops it again.

### User Stories

1. As a mission maker, I want to set the skill of CTLD's troops in ctld-tools, so that I can tune a mission's difficulty.
2. As a mission maker, I want a choice among `Average`, `Good`, `High`, `Excellent` and `Random`, so that I use the levels DCS knows.
3. As a mission maker, I want `Random` to give each soldier his own level, so that a group is mixed like DCS does it.
4. As a mission maker, I want the setting to default to `Excellent`, as in CTLD v1, so that troops behave as they used to before the rewrite.
5. As a mission maker whose configuration predates the setting, I want my mission to load and use `Excellent`, so that nothing breaks.
6. As a mission maker, I want to be told that the default level of CTLD's troops changed from previous versions, so that I am not surprised.
7. As a mission maker, I want the level to apply to troops unloaded from a helicopter or a vehicle, fast-roped, redeployed after an extraction, or spawned by a script, so that every way troops appear is covered.
8. As a mission maker, I want it to apply to parachuted troops, virtual or animated, so that parachuted troops are no longer drawn at random by omission.
9. As a mission maker using ParaSimNative, I want CTLD to hand the level to the mod for each soldier, so that the rebuilt group has it.
10. As a mission script author, I want to change the level during the mission with one call, so that I can raise or lower the difficulty as the mission goes on.
11. As a mission script author, I want the change to apply to the groups that appear after the call, so that I control when it takes effect.
12. As a mission script author, I want the groups already in the field to keep their level, so that a change does not rewrite the past.
13. As a mission script author, I want an unknown value to be refused with a warning and nothing changed, so that a typo does not silently give random troops.
14. As a mission script author, I want the call to tell me whether it was accepted, so that my script can react.
15. As a mission script author, I want to know that the change lasts until the mission restarts, so that I re-apply it if needed.
16. As a pilot, I want a group I extract and drop again to keep its level, so that troops do not change by riding my helicopter.
17. As a pilot, I want a group that marches with its mortar to keep its level when CTLD rebuilds it, so that the march does not change how good it is.
18. As a server operator, I want a log line when the level changes during the mission, so that I can follow it.
19. As a mission maker, I want vehicles, AA systems, JTAC drones and the Fat Cow left as they are, so that only troops change.
20. As a CTLD developer, I want the setting described in the ctld-tools schema (English and French) with its list of values, so that ctld-tools offers it properly.
21. As a CTLD developer, I want the catalogue version raised with its shape file, so that ctld-tools completes an older configuration with the new key.
22. As the project owner, I want to be able to confirm the real level in game with my own engine probe, since a mission script cannot read it.

### Implementation Decisions

- **The setting `troopSkill`** in the catalogue: a parameter with the values `Average`, `Good`, `High`, `Excellent`, `Random`; default `Excellent`. A catalogue change: the catalogue version is raised and a shape file added (as `CLAUDE.md` requires); the ctld-tools schema gives it a family, its list of values and a description in English and French. Missing from a mission's configuration, it takes the default, like every parameter.
- **Default `Excellent`, a requested behaviour change** for existing missions without the key: the object registry's troops go from `High` to `Excellent`, parachuted troops from a random level per soldier to `Excellent`, the march rebuild from `High` to `Excellent`. It restores CTLD v1's level.
- **Scope:** every troop unit CTLD spawns — troop templates through the object registry (helicopter or vehicle unload, redeploy after an extraction, fast-rope, scripted spawns), the virtual troops parachute, the animated troop parachute (the level is passed per unit through the optional skill field of ParaSimNative's contract; `Random` is passed as is), and the march rebuild. Vehicles (`Random` today), AA systems, JTAC drones, the Fat Cow and beacons keep their own levels.
- **The runtime function** `setTroopSkill(skill)` on the troop manager: it changes the current level, used for every troop group that appears after the call. An unknown value is refused (returns `false`, a WARN line, nothing changed); a valid one returns `true` and writes an INFO line. Not persisted: a mission restart starts from `troopSkill`. One level for both coalitions; a per-coalition level could later come as a second argument without breaking the call.
- **The skill travels with the group.** CTLD records the level given to each troop group when it appears (one value per group, never empty) and reuses it: the march rebuild recreates the units with the group's recorded level (replacing the fixed `High` of PR #347); an extracted group carries its level aboard and is dropped again with it. `setTroopSkill` therefore concerns new groups only.
- **Documentation:** the mission maker's settings table (English and French) — the setting, its values, its default and the change from previous versions, and the runtime function; the developer API reference (English and French) — `setTroopSkill`; the developer troops page — the march rebuild uses the group's recorded level.
- **CHANGELOG:** *Added* (the setting and the function) and *Changed* (the default level of CTLD's troops is `Excellent`; parachuted troops are no longer drawn at random).
- **Roadmap:** the entry on needs the mission API does not cover is updated: the skill need is covered for CTLD's own groups (recorded at spawn); the engine getter stays relevant only for groups spawned by other scripts.

### Testing Decisions

- **A good test** checks what CTLD asks of DCS and of ParaSimNative: the skill written in each unit it spawns or hands over, and the log lines. The real level cannot be read from a mission.
- **Seams (busted, tests first, failing for the right reason):** the object registry's troop spawn; the troop manager's parachute paths, virtual and animated (against the existing fake ParaSimNative); the march rebuild (the existing fake world of the march specs); the extraction and redeploy path. Cases: the current `troopSkill` in every one of them; `setTroopSkill` changing the next groups, refusing an unknown value, leaving the groups in the field alone; an extracted and redeployed group keeping its level; a configuration without the key giving `Excellent`. The existing specs pass, adjusted only where they assert the former fixed `High`.
- **Catalogue:** the ctld-tools tests (catalogue version, shape file, schema coverage).
- **Live:** a light smoke test in game — the setting loads, `setTroopSkill` answers, a group appears. The level itself cannot be checked from the mission; the user may confirm it with his own engine probe (outside every repository).

### Out of Scope

- Vehicles, AA systems, JTAC drones, the Fat Cow, beacons.
- Reading the real skill from the engine.
- A per-coalition level.
- Keeping a level set at runtime across a mission restart.

### Further Notes

- Lot ID `FEAT-TROOP-SKILL`, branch `feature/FEAT-TROOP-SKILL`.
- CTLD v1 gave troop units `Excellent`; v2 had moved to `High` with no recorded decision. This lot restores `Excellent` as the default, as the user decided.

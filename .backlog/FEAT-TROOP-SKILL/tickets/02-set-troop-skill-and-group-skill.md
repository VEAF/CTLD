# 02 — `setTroopSkill`, and the skill that travels with the group

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — FEAT-TROOP-SKILL](../PRD.md). Stories 10 to 18.

## What to build

- **`setTroopSkill(skill)`** on the troop manager: changes the level used for the troop groups that appear after the call. An unknown value is refused (`false`, a WARN line, nothing changed); a valid one returns `true` and writes an INFO line. Not persisted across a mission restart; one level for both coalitions.
- **The skill travels with the group:** CTLD records the level given to each troop group when it appears; the march rebuild recreates the units with the group's recorded level (replacing the fixed `High`); an extracted group carries its level aboard and is dropped again with it.
- **Documentation:** the developer API reference (EN + FR) — `setTroopSkill`; the developer troops page (EN + FR) — the march rebuild uses the group's recorded level; the mission maker's guide mentions the runtime function next to the setting.
- **Roadmap:** the entry on needs the mission API does not cover — the skill need is covered for CTLD's own groups; the engine getter stays relevant only for groups spawned by other scripts.

## Acceptance criteria

- [ ] Tests written first, failing for the right reason, then green: `setTroopSkill` changes the next groups, refuses an unknown value, leaves groups in the field alone; a march rebuild uses the group's level; an extracted and redeployed group keeps its level.
- [ ] Full busted suite and luacheck green; `CTLD.lua` rebuilt.
- [ ] API reference, troops page, mission maker's guide (EN + FR) and roadmap updated.

## Blocked by

- [01 — The `troopSkill` setting, applied to every troop CTLD spawns](01-troop-skill-setting.md)

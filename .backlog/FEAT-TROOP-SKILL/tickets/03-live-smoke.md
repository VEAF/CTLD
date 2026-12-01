# 03 — Live smoke test

**Status:** ⬜ ready · **Type:** HITL (the mission reloaded on the new build)

## Parent

[PRD — FEAT-TROOP-SKILL](../PRD.md). Story 22.

## What to build

In a running mission on the new build, through the HTTP runner (never the MCP tool), several kilometres from the user's aircraft: the setting is loaded (its value read back), `setTroopSkill` accepts a valid value and refuses an unknown one, and a troop group spawned by script appears normally. The skill itself cannot be read from the mission; the user may confirm the real level with his own engine probe, outside every repository. Everything is removed afterwards. The result is recorded in this ticket.

## Acceptance criteria

- [ ] The setting's value, the two `setTroopSkill` answers and the spawned group recorded with their log lines.
- [ ] Nothing the test created is left in the mission afterwards.

## Blocked by

- [02 — `setTroopSkill`, and the skill that travels with the group](02-set-troop-skill-and-group-skill.md)

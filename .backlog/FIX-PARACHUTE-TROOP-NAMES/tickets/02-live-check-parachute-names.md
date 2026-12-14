# 02 — Live check in DCS: parachuted troops carry the landed troops' names

Status: ready · AFK · Blocked by: 01 · Stories: 12

## What to build

The existing automatic scenario `tests/dcs/noPlayer/scenario_animated_troop_parachute.lua` (an AI transport drops a mixed group kilometres from the player, with ParaSimNative, then with the virtual fallback) gains checks on the names of the groups and units it drops. Run over the HTTP runner (never the MCP tool) before the PR is opened.

## Acceptance criteria

- [ ] For each drop (animated, then virtual): the group's name is `TroopGrp_<sanitised template>-<id>`; every unit's name is `<ROLE>-<id>`, the JTAC's starting with `JTAC-` and the servant's with `SVNT-`.
- [ ] The scenario's existing checks still pass (group recreated, servant beside the mortar, JTAC registered, dropped group registered and ordered, landing event once, cleanup).
- [ ] CTLD rebuilt and the mission restarted before the run; the result (date, checks passed, names seen) recorded in this ticket.
- [ ] No visual check by the user (his decision, 2026-12-14).

# 01 — Parachuted troops are named like landed troops

Status: done (PR pending) · AFK · Blocked by: none · Stories: 1–11

## What to build

Both parachute paths, virtual and animated (ParaSimNative), name the dropped group `TroopGrp_<sanitised template>-<id>` and each unit `<ROLE>-<id>`, exactly as the landed troops are named through the object registry: the role is the template unit description's name prefix (`JTAC`, `SVNT`, …), one fresh unique id per unit. JTAC lasing, the servant filter, dropped-group registration and order, and the field pickup work as before with these names. A requested change (issue #363).

## Acceptance criteria

- [x] busted first, red for the right reason, in `parachute_spec.lua` and `parachute_animated_spec.lua` (ParaSimNative double):
  - [x] the group handed to DCS (virtual) and to ParaSimNative (animated) is named `TroopGrp_<sanitised template>-<id>`;
  - [x] each unit is named `<ROLE>-<id>`, with `JTAC-` for a JTAC and `SVNT-` for a servant, unique per unit;
  - [x] a parachuted JTAC is registered for the laser; a servant is not counted as a troop;
  - [x] a parachuted group can be picked up again (field pickup) with its template, its JTAC and its logical count (what a redeploy uses).
- [x] The template-not-found fallback names its units with the infantry role.
- [x] Existing parachute specs still pass (updated only where they assert the old names).
- [x] Developer troops page, EN + FR: landed and parachuted troops share the names `TroopGrp_<sanitised template>-<id>` (group) and `<ROLE>-<id>` (unit).
- [x] CHANGELOG `[Unreleased]`: **Changed** entry with the new names and a warning for scripts or tools matching the old parachute names.
- [x] Rebuild (`merge_CTLD.ps1`), `busted tests/ci/` (both file orders) and luacheck clean.
- [ ] PR description says "Fixes #363"; the lot's index line in `.backlog/README.md` set to `merged (PR #NN)` in the PR.

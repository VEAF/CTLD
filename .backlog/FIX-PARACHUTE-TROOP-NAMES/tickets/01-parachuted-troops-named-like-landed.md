# 01 — Parachuted troops are named like landed troops

Status: ready · AFK · Blocked by: none · Stories: 1–11

## What to build

Both parachute paths, virtual and animated (ParaSimNative), name the dropped group `TroopGrp_<sanitised template>-<id>` and each unit `<ROLE>-<id>`, exactly as the landed troops are named through the object registry: the role is the template unit description's name prefix (`JTAC`, `SVNT`, …), one fresh unique id per unit. JTAC lasing, the servant filter, dropped-group registration and order, and the field pickup work as before with these names. A requested change (issue #363).

## Acceptance criteria

- [ ] busted first, red for the right reason, in `parachute_spec.lua` and `parachute_animated_spec.lua` (ParaSimNative double):
  - [ ] the group handed to DCS (virtual) and to ParaSimNative (animated) is named `TroopGrp_<sanitised template>-<id>`;
  - [ ] each unit is named `<ROLE>-<id>`, with `JTAC-` for a JTAC and `SVNT-` for a servant, unique per unit;
  - [ ] a parachuted JTAC is registered for the laser; a servant is not counted as a troop;
  - [ ] a parachuted group can be picked up again (field pickup) and redeployed.
- [ ] The template-not-found fallback names its units with the infantry role.
- [ ] Existing parachute specs still pass (updated only where they assert the old names).
- [ ] Developer troops page, EN + FR: landed and parachuted troops share the names `TroopGrp_<sanitised template>-<id>` (group) and `<ROLE>-<id>` (unit).
- [ ] CHANGELOG `[Unreleased]`: **Changed** entry with the new names and a warning for scripts or tools matching the old parachute names.
- [ ] Rebuild (`merge_CTLD.ps1`), `busted tests/ci/` (both file orders) and luacheck clean.
- [ ] PR description says "Fixes #363"; the lot's index line in `.backlog/README.md` set to `merged (PR #NN)` in the PR.

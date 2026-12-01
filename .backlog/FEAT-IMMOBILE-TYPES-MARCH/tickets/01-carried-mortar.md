# 01 — The mortar is carried by its servant during the march

**Status:** ✅ done (PR #347) · **Type:** AFK

## Parent

[PRD — FEAT-IMMOBILE-TYPES-MARCH](../PRD.md), [ADR 0031](../../../dev/adr/0031-immobile-units-are-carried-or-stand-in-during-a-march.md). Stories 1 to 11, 15 to 17, and 21 to 23.

## What to build

A dropped group sent on a march by CTLD takes its mortar along: carried by its servant, back beside it where the group arrives or stops.

- **One choke point:** the three places where the troop manager gives a dropped group a route (the default order and the waypoint zone of the shared routing, the inline waypoint zone of the helicopter unload, the template task) go through one function. A group with no immobile unit gets its route exactly as today.
- **Immobile types:** a constant list (`2B11 mortar`, `JTAC`).
- **Carried mortar:** at departure a listed unit that has a servant is recorded as carried and removed from the field; the dead-unit handler ignores its removal and never takes the group for orphaned servants.
- **End of the march:** every 5 s, arrived (a unit within 50 m of the last point) or stopped (no unit moved more than 5 m in 60 s); the group is recreated where it stands, the carried mortar 1 m from its servant, or beside the first surviving unit if the servant died; the recreation's deaths ignored; no new route. No survivor: notes cleared, nothing recreated.
- **Extraction mid-march:** the carried mortar counts (capacity, weight, message) and is taken aboard, so it comes back when the group is unloaded.
- **Logs:** an INFO line when a march starts with carried units, one when the group is recreated.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: carried at departure; put back beside the servant on arrival (50 m) and on a stop (60 s); no false death, no orphaned-servant removal; extraction mid-march counts and takes the mortar; servant killed → beside a survivor; group annihilated → nothing recreated; a group with no immobile unit unchanged.
- [x] The three routing places go through one function; the existing dropped-group and route specs pass unchanged.
- [x] Full busted suite and luacheck green; `CTLD.lua` rebuilt.

## Blocked by

None — can start immediately.

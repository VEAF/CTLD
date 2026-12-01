# 02 — An immobile JTAC marches under a stand-in

**Status:** ✅ done (PR #347) · **Type:** AFK

## Parent

[PRD — FEAT-IMMOBILE-TYPES-MARCH](../PRD.md), [ADR 0031](../../../dev/adr/0031-immobile-units-are-carried-or-stand-in-during-a-march.md). Stories 12 to 14 and 20.

## What to build

A unit of an immobile type with no servant (the DCS `JTAC` type, from a template's `componentTypes`) follows its group.

- **At departure** the group is recreated under its name, every unit where it stands, the immobile unit replaced by its coalition's rifleman (`Soldier M4 GRG` blue, `Infantry AK` red) under the same unit name; the route is given to the recreated group. The recreation's deaths are ignored.
- **At the end of the march** (the watch of ticket 01) the unit gets its own type back.
- **The troop JTAC laser** keeps working throughout, since it looks its unit up by name.
- **Log:** the march-start line counts the carried and stand-in units.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: stand-in of the same name at departure; real type on arrival and on a stop; the JTAC laser still registered for that unit name; no false death.
- [x] A group with a mortar and a DCS `JTAC` unit gets both treatments in one march.
- [x] Full busted suite and luacheck green; `CTLD.lua` rebuilt.

## Blocked by

- [01 — The mortar is carried by its servant during the march](01-carried-mortar.md)

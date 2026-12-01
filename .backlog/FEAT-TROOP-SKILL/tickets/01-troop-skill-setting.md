# 01 — The `troopSkill` setting, applied to every troop CTLD spawns

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — FEAT-TROOP-SKILL](../PRD.md). Stories 1 to 9, and 19 to 21.

## What to build

- **The setting** `troopSkill` in the catalogue: values `Average`, `Good`, `High`, `Excellent`, `Random`; default `Excellent`. The catalogue version is raised and its shape file added; the ctld-tools schema gives it its family, its list of values and its description in English and French.
- **Applied** to every troop unit CTLD spawns: troop templates through the object registry (unload, redeploy after an extraction, fast-rope, scripted spawns), the virtual troops parachute, the animated troop parachute (passed per unit to ParaSimNative; `Random` passed as is). The march rebuild is ticket 02. Vehicles, AA systems, JTAC drones, the Fat Cow and beacons unchanged.
- **Mission maker's settings table** (EN + FR): the setting, its values, its default and the change from previous versions.
- **CHANGELOG:** *Added* (the setting) and *Changed* (troops default to `Excellent`; parachuted troops no longer random).

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: the registry's troops, the virtual parachute's units and the units handed to ParaSimNative carry the current `troopSkill`; a configuration without the key gives `Excellent`.
- [x] Catalogue version raised, shape file added, schema entry with values and EN + FR description; the ctld-tools tests (incl. `ruff check` and `ruff format --check`) and the catalogue-shape test pass.
- [x] Full busted suite and luacheck green; `CTLD.lua` rebuilt.
- [x] Settings table (EN + FR) and CHANGELOG updated.

## Result

Tests written first, 9 red for the missing skill, then green: the registry's troops (ground drop, fast-rope, scripted spawn), the virtual parachute's units and the units handed to ParaSimNative carry `troopSkill`; an unknown value gives `Excellent`; the catalogue default and a 2.5.0 snapshot without the key give `Excellent`; registry scenes keep `High`. Catalogue 2.6.0 (shape file, oracle, ctld-tools version tests). Busted 2150/0, luacheck 0/0, `ruff check` and `ruff format --check` clean; pytest green except `test_every_payload_gets_a_resource_key`, which reads the locally modified, uncommitted test mission (unrelated to this lot).

## Blocked by

None — can start immediately.

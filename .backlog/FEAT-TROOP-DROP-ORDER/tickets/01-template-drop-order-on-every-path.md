# 01 — A troop template carries a drop order, applied on every drop path

Status: done · AFK · Blocked by: none · Stories: 5–13, 17

## What to build

Each troop template (`loadableGroups` entry) may declare a **drop order**, `dropOrder`, which decides what its dropped
group does on its own:

| Value | What the group does | With nothing that fits |
|---|---|---|
| `zoneThenEnemyThenWander` (default) | the waypoint zone it lands in, else the nearest enemy ground group within `maximumSearchDistance`, else a random walk within `maximumMoveDistance` (ADR 0029, unchanged) | stays where it was dropped when both distances are 0 |
| `zoneOnly` | marches to the nearest waypoint zone of its side, wherever it lands | stays |
| `enemyOnly` | marches to the nearest enemy ground group within `maximumSearchDistance` | stays |

A template without the field behaves exactly as today. The hidden `specificParams.task` goes away: its names
`gotoNearestWPZ` and `AttackNearestEnemyOnLos` are accepted as aliases of `zoneOnly` and `enemyOnly` (the line-of-sight
search is not kept). An unknown value logs one WARN per template and the default applies. The order applies on every
path that drops a template's group: ground unload, fast-rope, virtual and animated troop parachute, redeploy after an
extraction (the group carries its order aboard), AI transport unload, scripted spawns. Routes still go through the one
place every CTLD route goes (ADR 0031), 2 s after the drop.

## Acceptance criteria

- [x] busted first, red for the right reason (prior art: `troop_dropped_group_spec.lua`, `troop_scripted_unload_spec.lua`,
  `parachute_spec.lua`, `parachute_animated_spec.lua`), on the destination of the route CTLD gives (or none):
  - [x] each value sends the group to the right place, and leaves it in place when nothing fits;
  - [x] no field = the current sequence (a waypoint zone it lands in still wins, then enemy, then wander);
  - [x] `zoneOnly` from outside any zone goes to the nearest waypoint zone of its side, never an enemy's zone;
  - [x] `enemyOnly` ignores a waypoint zone it lands in;
  - [x] the two aliases; an unknown value warns once and applies the default;
  - [x] every drop path listed above, including a group extracted then redeployed keeping its order.
- [x] Catalogue: `dropOrder` on the `loadableGroups` entries (schema with its choices, description EN + FR) —
  see the deviation below for `configVersion`.
- [x] ctld-tools validation reports an unknown `dropOrder` value (pytest); `ruff check` + `ruff format --check` clean.
- [x] CHANGELOG `[Unreleased]`: **Added** (`dropOrder`), **Changed** (the hidden template task replaced; old names kept
  as aliases; no line-of-sight search any more).
- [x] Rebuild (`merge_CTLD.ps1`), `busted tests/ci/` (both file orders), luacheck clean on the changed files.

## Deviations

- **No `configVersion` increment, no new catalogue shape.** `dropOrder` is optional and absent from the default
  catalogue (absent = the default order), so `src/CTLD_config.yaml` gains no key and no field; the catalogue shape only
  tracks the fields of keyed entries (`capabilitiesByType`), not those of list entries such as `loadableGroups`. The
  field exists in the schema (choices + descriptions) only. The guard test `test_catalogue_shape.py` still passes.
- **Six live scenarios removed** (`tests/dcs/`): `pilotPassive/scenario_ai_attack_enemy`, `scenario_ai_goto_wpz`,
  `scenario_feature_i_attack_enemy`, `scenario_feature_i_goto_wpz`, `scenario_mt10_ai_postspawn_task`, and
  `noPlayer/scenario_b4_maximum_distances`. Each called the removed `_assignPostSpawnTask` or read its log lines (b4
  checked the radius of the line-of-sight search). Ticket 04 replaces them with a drop order scenario.
- ctld-tools' guard `test_the_troop_path_keeps_specificparams` (it protected the old template task from the crate
  retirement of FEAT-JTAC-DRONE-GLOBALS) now checks that CTLD still reads the old `specificParams.task` and reads
  `dropOrder`.
- `createLoadableGroup` (the scripted template API) also takes `dropOrder`.

## Result (2026-12-14)

- busted: 2208 passing, in forward and reverse file order; the new tests were red first (dropOrder ignored).
- ctld-tools: 493 passed; ruff check and ruff format --check clean.
- luacheck `src/CTLD_troop.lua`: 0 warnings. Build OK, no BOM.

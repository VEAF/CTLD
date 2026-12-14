# 01 — A troop template carries a drop order, applied on every drop path

Status: ready · AFK · Blocked by: none · Stories: 5–13, 17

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

- [ ] busted first, red for the right reason (prior art: `troop_dropped_group_spec.lua`, `troop_scripted_unload_spec.lua`,
  `parachute_spec.lua`, `parachute_animated_spec.lua`), on the destination of the route CTLD gives (or none):
  - [ ] each value sends the group to the right place, and leaves it in place when nothing fits;
  - [ ] no field = the current sequence (a waypoint zone it lands in still wins, then enemy, then wander);
  - [ ] `zoneOnly` from outside any zone goes to the nearest waypoint zone of its side, never an enemy's zone;
  - [ ] `enemyOnly` ignores a waypoint zone it lands in;
  - [ ] the two aliases; an unknown value warns once and applies the default;
  - [ ] every drop path listed above, including a group extracted then redeployed keeping its order.
- [ ] Catalogue: `dropOrder` on the `loadableGroups` entries (schema with its choices, description EN + FR),
  `configVersion` 2.7.0 → 2.8.0, `tests/ci/data/catalogue_shapes/2.8.0.json` (`ctld-tools shape`).
- [ ] ctld-tools validation reports an unknown `dropOrder` value (pytest); `ruff check` + `ruff format --check` clean.
- [ ] CHANGELOG `[Unreleased]`: **Added** (`dropOrder`), **Changed** (the hidden template task replaced; old names kept
  as aliases; no line-of-sight search any more).
- [ ] Rebuild (`merge_CTLD.ps1`), `busted tests/ci/` (both file orders), luacheck clean on the changed files.

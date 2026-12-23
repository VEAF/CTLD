# FEAT-TROOP-DROP-ORDER

**Status:** merged (PR #378). Compacted from `FEAT-TROOP-DROP-ORDER/` on 2026-12-23; the ticket files live on in git history.

Each troop template gets a drop order, set in ctld-tools with readable labels and tooltips: zone then enemy then wander (default, today's behaviour), nearest zone only, nearest enemy only. Replaces the hidden template task; the zones page now says waypoint zones act on parachuted troops too. busted + live check.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-template-drop-order-on-every-path` | done | 01 — A troop template carries a drop order, applied on every drop path |
| `02-ctld-tools-drop-order-column` | done | 02 — ctld-tools: the drop order column, with readable labels and tooltips |
| `03-document-the-drop-order` | done | 03 — Document the drop order and the waypoint zones on every drop |
| `04-live-check-drop-order` | done | 04 — Live check of the drop order in DCS |

## PRD

# FEAT-TROOP-DROP-ORDER — choose, per troop template, what its dropped group does

Status: merged (PR #378)

Grill done 2026-12-14, after checking the waypoint zones and the hidden template task in the code (roadmap entry
"Dropped groups — follow a route drawn in the Mission Editor on a template group", PR #374). Includes the waypoint
zone documentation fix (the parachute was missing).

## What was found (2026-12-14)

- A dropped troop group (landed, fast-roped, parachuted, redeployed after an extraction, unloaded by an AI transport,
  spawned by a script) gets an order from CTLD 2 s after it appears, in this order (ADR 0029): the waypoint zone it
  lands in (march to its centre), else the nearest enemy ground group within `maximumSearchDistance`, else a random
  walk within `maximumMoveDistance`; both distances at 0 leave it in place.
- The code also has a per-template task, `specificParams.task`, with two presets that take priority over the sequence:
  `gotoNearestWPZ` (march to the nearest waypoint zone of its side) and `AttackNearestEnemyOnLos` (march to the nearest
  enemy unit of any kind in line of sight). Nothing exposes it: no field in the catalogue schema, the default
  configuration, ctld-tools or the mission-maker documentation.
- The mission-maker zones page (EN + FR) says waypoint zones act on a ground drop or a fast-rope; they also act on a
  parachute drop.

## Problem Statement

A mission maker cannot choose what a troop group does once dropped: every template follows the same sequence, and the
only per-template control in the code is hidden. A mission whose troops should always head for a waypoint zone, or
always for the enemy, has no simple way to say so, and the zones page does not even say that parachuted troops use
waypoint zones.

## Solution

Each troop template gets a **drop order**, set in ctld-tools from a list with readable labels and a tooltip on every
value:

| Value | What the group does | With nothing that fits |
|---|---|---|
| `zoneThenEnemyThenWander` (default) | the current sequence: the waypoint zone it lands in, else the nearest enemy, else a random walk | stays where it was dropped when both distances are 0 |
| `zoneOnly` | marches to the nearest waypoint zone of its side, wherever it lands | stays |
| `enemyOnly` | marches to the nearest enemy ground group within `maximumSearchDistance` | stays |

A template without the field keeps the current behaviour: no existing mission changes. The zones page says that
waypoint zones act on every drop, parachute included, and points to the drop order.

## User Stories

1. As a mission maker, I want to choose a drop order for each troop template in ctld-tools, so that each kind of group
   behaves as my mission needs.
2. As a mission maker, I want the list to show readable labels (EN + FR) rather than technical names, so that I pick the
   right one without reading the code.
3. As a mission maker, I want a tooltip on each value and on the selected value, saying what the group does and what
   happens when nothing fits, so that I understand the choice where I make it.
4. As a mission maker, I want the column header's tooltip to sum the three values up, so that I know what the column is
   for.
5. As a mission maker, I want a template without a drop order to behave exactly as today, so that my existing missions
   do not change.
6. As a mission maker, I want `zoneOnly` to send the group to the nearest waypoint zone of its side even when it lands
   outside any zone, so that a zone can gather troops dropped anywhere.
7. As a mission maker, I want `enemyOnly` to send the group to the nearest enemy ground group within
   `maximumSearchDistance`, ignoring waypoint zones, so that assault troops never wander off to a zone.
8. As a mission maker, I want a group with nothing that fits its drop order to stay where it was dropped, so that its
   behaviour is predictable.
9. As a pilot, I want the drop order to apply however the group reaches the ground (unloaded, fast-roped, parachuted
   virtually or with ParaSimNative), so that the delivery does not change what the troops do.
10. As a pilot, I want a group I extract and redeploy to keep its template's drop order, so that it does not change
    behaviour by riding a helicopter.
11. As a mission maker, I want AI transports and scripted spawns of a template to follow its drop order too, so that
    every group of a template acts alike.
12. As a mission maker with a hand-written configuration, I want the old names `gotoNearestWPZ` and
    `AttackNearestEnemyOnLos` still accepted (as `zoneOnly` and `enemyOnly`), so that it keeps working.
13. As a mission maker, I want an unknown value refused with a warning (in ctld-tools and in the CTLD log) and the
    default applied, so that a typo does not leave troops doing something unexpected.
14. As a mission maker, I want the zones page to say that waypoint zones act on parachuted troops too, and how the drop
    order interacts with them, so that the documentation matches the game.
15. As a mission maker, I want the configuration page to describe `dropOrder` with its values, so that I find it
    without ctld-tools.
16. As a developer, I want the troops documentation to describe the drop order and its place in the code path, so that
    I do not have to read the code.
17. As a maintainer, I want the catalogue version raised and its shape recorded, so that ctld-tools completes an older
    mission configuration correctly.
18. As a maintainer, I want tests on every value and every drop path, and a live check, so that the behaviour cannot
    drift.

## Implementation Decisions

- **Catalogue**: a new optional field `dropOrder` on each `loadableGroups` entry, with the closed set
  `zoneThenEnemyThenWander | zoneOnly | enemyOnly`. Absent means `zoneThenEnemyThenWander`. Planned: raise
  `configVersion` (2.7.0 → 2.8.0) with a new catalogue shape. Done instead (ticket 01): no increment, since the field
  stays out of the default catalogue (absent = default) and the shape does not track list-entry fields.
- **Schema**: the table field declares its choices and, for each value, a label and a description (EN + FR). This
  per-value metadata is a new, reusable capability of the schema's table fields.
- **ctld-tools**: the troop templates table gets a `dropOrder` column, a select showing the labels; the select's
  tooltip is the description of the selected value, each option carries its own description, and the column header
  carries the field's description summing up the three values. ctld-tools' validation reports an unknown value.
- **Runtime**: the drop order replaces the hidden `specificParams.task` as the per-template order. `zoneOnly` keeps
  the behaviour of the old `gotoNearestWPZ`; `enemyOnly` uses the default sequence's nearest-enemy search (enemy ground
  groups within `maximumSearchDistance`, no line-of-sight condition): the old line-of-sight search goes away (nothing
  could select it). The old names are accepted as aliases; an unknown value logs a WARN once per template and the
  default applies. Every path that drops a template's group uses it: ground unload, fast-rope, both troop parachutes,
  redeploy after an extraction (the group carries its order aboard), AI transports, scripted spawns.
- CONTEXT.md: the term **Drop order** (added during the grill). No ADR: the default keeps ADR 0029's sequence.

## Testing Decisions

- A good test checks what a dropped group is ordered to do (the destination of the route CTLD gives, or none) through
  the public drop paths, and what ctld-tools shows and validates; not internals.
- busted, red first: each value sends the group to the right place and leaves it in place when nothing fits; absent =
  current sequence; the two aliases; an unknown value warns and applies the default; every drop path (ground,
  fast-rope, virtual and animated parachute, redeploy after extraction, AI transport, scripted spawn). Prior art:
  `troop_dropped_group_spec.lua`, `troop_scripted_unload_spec.lua`, `parachute_spec.lua`, `parachute_animated_spec.lua`.
- ctld-tools: pytest (schema field and per-value metadata, `configVersion`, shape file via `test_catalogue_shape.py`,
  validation of an unknown value); web tests (the select shows the labels; option, selected-value and header tooltips);
  `ruff check` + `ruff format --check`. A screenshot of the column and its tooltip from the web app in the built-in
  browser.
- Live check: an automatic scenario over the HTTP runner (never the MCP tool), far from any player, on the test
  mission: three groups dropped by script, one per value, beside a waypoint zone and an enemy group; about 30 s later
  each has moved toward its expected destination; full cleanup. Result recorded in the ticket. No in-game visual check
  by the user.

## Out of Scope

- Routes or tasks drawn in the Mission Editor (roadmap entry, PR #374).
- Changing the default sequence, the distances or the waypoint zones themselves.
- Vehicles and crates (their own orders stay as they are).
- An order given by a mission script after the drop.

## Further Notes

- Documentation, EN + FR: the mission-maker zones page (waypoint zones act on every drop, parachute included, and
  their place in the drop order), the configuration page (`dropOrder` and its values), the developer troops page.
- CHANGELOG `[Unreleased]`: **Added** (`dropOrder`, ctld-tools column with tooltips), **Changed** (the hidden
  line-of-sight preset replaced, old names kept as aliases), **Fixed** (the zones page now mentions the parachute).

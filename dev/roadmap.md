# Roadmap — CTLD

Register of future ideas not yet formalised as backlog lots. Minimal format: title + context.
Before creating any lot, check whether the idea is already here and formalise it from the existing entry.
Path to formalisation: `grill-with-docs` → `to-prd` → `to-issues`.

---

## AA System → Scenes — Replace CTLDCrateAssemblyManager with scenes

Context: analyse whether the AA system mechanism (`CTLD_aasystem.lua` / `CTLDCrateAssemblyManager`)
can be replaced by scenes driven by `CTLDSceneManager`. Scenes already handle the
spawn; the question is about the *assembly* mechanism (progressive build from
crates): can scenes absorb it, or is a separate layer unavoidable?

## AA system — defence axis of an AI delivery set by script

Context: discussed on 2026-12-27 while closing the lot `FEAT-AA-SYSTEM-TEMPLATES`. An AI transport deploys an AA
system facing its heading at landing, which is usually into the wind, not towards the threat.

Idea: a public function, for instance `ctld.setAIDeployAxis("<AI unit name>", 270)`, called from a Mission Editor
waypoint action ("Perform command > Run script", the same pattern as the AI paradrop lot), stores a magnetic heading
for that aircraft; `nil` clears it. At the drop, the axis is chosen in this order: the scripted heading, else the
drop zone's defence axis (if that zone field exists by then), else the aircraft's heading at landing.

Already settled: headings are magnetic, like the deployment message. The declination is read with the `magvar`
module of DCS through `net.dostring_in("gui", ...)`, which works on a stock (sanitized) install; if reading it fails,
the heading is taken from map north and a log line says so. Open point: the scripted heading stays valid until
changed or cleared (proposed: one route delivering several sites keeps the same axis), or applies to the next
delivery only. Estimated cost once the axis machinery exists: one function, a few busted tests (priority, clearing,
unknown unit name in the log), a paragraph of mission-maker docs EN + FR, one more MT-14 step in live DCS.

## AA system — take the terrain into account when laying out a site

Context: found in the overall review of the lot `FEAT-AA-SYSTEM-TEMPLATES` (2026-12-27). A site is laid out from its
template without looking at the ground, as in CTLD 2: a unit can land in trees, on a steep slope, on a building or in
water (seen with a Patriot in the trees at Sukhumi).

Ideas, not decided: move a unit that falls on an obstacle to the nearest clear spot within the template's
`minSpacing`, or refuse the unpack and say why so the pilot moves. To find out first: what DCS lets a mission script
read about trees, buildings and surface type at a point, and whether a moved unit keeps its coverage.

## AA system — re-orient a deployed site

Context: taken out of the lot `FEAT-AA-SYSTEM-TEMPLATES` on 2026-12-26 (its tickets 01 and 05, stories 12-19 and 35).
A pilot landed near a deployed AA site could turn it from the CTLD menu ("Rotate 45° left / right", "Align on my
heading"), for templates the mission maker ticks re-orientable.

What is known: a rotation has to re-create the site, and a re-created launcher comes back full, so a rotation would
be a free rearm unless refused while the site is not full. Measured on 2026-12-26 (DCS 2.9, single player): `getAmmo`
reads a launcher's missiles (Patriot 4, HAWK 3, none once fired); no reload seen within 5.5 minutes; extra ammunition
fields in the spawn data make the spawn fail; no scripting call sets a unit's ammunition, position or heading. A
deeper study of what DCS allows is under way; formalise once its conclusions are in. Splitting a site into one group
per unit would allow per-unit routes, but launchers are reported to fire only with radars of their own group.

<!-- ctld-tools — deprecation of the asset-check companion: handled by the lot
     `.backlog/archive/REFACTOR-REMOVE-ASSET-CHECK-COMPANION.md` — ctld-tools validation extended, companion removed,
     addendum to ADR 0007. -->

## ctld-tools — generate the docs' config tables from the schema

The settings **descriptions** (EN+FR) now live in `src/CTLD_config_schema.yaml`
(seeded from `configuration(.fr).md`, lot CTLD-TOOLS-TUI-POLISH) and are displayed + searchable
in the TUI. A **duplication** remains: the settings tables of `docs/mission-maker/
configuration.md` / `.fr.md` repeat these descriptions. Candidate lot: **generate** these tables from
the schema (the schema is the source of truth) to remove the double maintenance.

<!-- ctld-tools — missing descriptions for about thirty settings: formalised as lot
     `.backlog/archive/DOC-SETTING-DESCRIPTIONS.md` — the 31 settings described (EN + FR), guard test. -->

<!-- Beacons — the map layer is offered by no menu: handled by the lot
     `.backlog/archive/REFACTOR-REMOVE-BEACON-LAYER.md` — layer, its five settings and its event removed. -->

## Generic zone ↔ reference object link (owner-triggered)

Idea set aside as premature, to reconsider: the generic `linkZonesToOwner` /
`unlinkOwner` registry is NOT built. `FEAT-FARP-TROOP-PICKUP` confirmed that the FARP (the only second
"composite owner" candidate considered) does not need it (binary Airbase, not a composite
judgment like the FOB) — only one real consumer remains (the FOB), which makes the generic registry
premature (CLAUDE.md, no speculative abstraction). To reconsider if a real second
composite owner ever appears.

## Native cargo — adopt the objects CTLD does not track

The lot `FIX-NATIVE-CARRY-DETECTION` ignores (debug trace) any object of the on-board cargo list that is not a
tracked vehicle or crate: cargo created by the loadmaster tablet, editor crates of an unknown type
(`ammo_cargo` placed in the editor). Idea: adopt them as generic CTLD crates, so that they
get the tracking (unpacking, menus). To scope: which descriptor, which coalition, which weight.
Close to issue [#332](https://github.com/VEAF/CTLD/issues/332) (lot `FIX-NATIVE-GROUND-UNLOAD-LOST`), which
concerns crates that CTLD tracks and lost on unloading, not foreign cargo. Linking a crate to
a DCS object found again by its name, added by that lot, could serve here too.

## Native cargo — extend `convertNativeLoadToCTLD` to vehicles

The conversion of a native load into a CTLD load (UH-1H, CH-47Fbl1 by default) only applies to
crates. For types whose DCS cargo interface would accept a whole vehicle, the same conversion
would give access to the virtual parachute and to CTLD's menus. Not applicable to the Mi-8MT, whose DCS cargo
interface accepts only crates (seen in game).

## Native cargo — vehicle weight limit applied to AI only

`maxVehicleWeight` is only applied to automatic loading by AI; a native load by a player
is limited by DCS only. Idea: a configurable manual limit, if the need is confirmed.

## `WAITING` vehicle whose unit has disappeared stays tracked

Seen in game on 2026-10-01: `veh_15`, requested through Request Equipment, stayed in `WAITING` state in
`CTLDVehicleSpawner` without a living unit (`isExist() == false`), without an `OnVehicleDead` event. Cause not
established (outside the native lot: it was never loaded). To reproduce and fix.

## Native cargo — types not checked in game

The CH-47F and the Mi-24P have not been checked in game (modules not owned): reading the on-board cargo
list, loading and release. The CH-47F's `canTransportWholeVehicle: true` default is only covered by
busted. The lot `FEAT-NATIVE-CRATE-SPAWN-NEAR` adds the `crateSpawnDistance` values of the CH-47F (3.7 m) and of the
Mi-24P (5.1 m), deduced from their collision hull alone.

The risk of a crate object recreated by DCS under a new identity is handled by the lot
`FIX-NATIVE-GROUND-UNLOAD-LOST` (#332): a crate whose object has disappeared is found again by its name, or reported
in the log after 10 s. Measured solo on the C-130J-30 on 2026-11-30: never observed (15 crates loaded,
one flight, ground unloading, leaving the slot), but the CH-47F and Mi-24P remain to be checked.

## Native cargo — ground position check of a crate still listed

The user's idea (grill of #332, 2026-11-30), not kept for lack of an observed case: if DCS kept in the on-board list
a crate already out, compare its place in the aircraft's frame with its place when loaded, **aircraft on the ground
only** (in flight, a gravity extraction rolls the crates backwards while they are still on
board). Measured figures: DCS stows the C-130J-30's crates in pairs, 1.5 m apart, starting 9 m forward
of the aircraft's origin, on the floor (y = -3); the place does not vary by half a metre during a flight. No
crate stayed listed after leaving. Would need an addendum to ADR 0022 (a check on top of the list, no
box per type) and a decision on a crate DCS still holds (unpacking would leave a ghost entry in
the tablet). To revisit if the case is observed.

## Native cargo — DCS's loading range and measuring point

Seen in game on 2026-10-01 (lot `FEAT-NATIVE-CRATE-SPAWN-NEAR`): a crate about 8 m from the Mi-8MT loads
through the native cargo interface, one at 23 m is refused for its distance. The exact limit and the point from
which DCS measures (aircraft centre or hull) have not been established; as the declared value is the hull
clearance distance, the closest possible, this bound does not change it. What really limits a
load is the hold's capacity (Mi-8MT three crates, UH-1H one), not the weight (DCS does not apply the
displayed ceiling) nor the distance. To measure if a need to move the crates further away appears.

## ctld-tools — completion covers only key → entry tables

The lot `FEAT-CTLD-TOOLS-CONFIG-COMPLETION` (PR #222) completes the missing scalar fields of the entries of a
table identified by key (`capabilitiesByType`, `spawnableCratesModels`) when the configuration is older
than the catalogue. Record lists (`loadableGroups`, `spawnableCrates`, `aiZones`…), whose entries
have no stable key, are not completed: a field added to these records would not be propagated to
existing configurations. To scope the day the catalogue gains such a field: which entry identity (name,
`unit`…).

<!-- ctld-tools — "Configuration only" forgotten on a mission with a dev engine: formalised as lot
     `.backlog/archive/FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK.md` — detection of the mission's `CTLD.lua` loaders, warning
     before writing in both directions. -->

<!-- ctld-tools — the tests read the working copy of the shared mission: formalised as lot
     `.backlog/archive/FIX-TEST-SHARED-STATE.md` — frozen copy of the mission for the ctld-tools tests, guard test. -->

## Fat Cow — player-flown Mi-8 as a "small cow" (lot 3, optional)

The Mi-8MTV2 flyable as a cow: 13,000 kg max, 8,866 kg empty, 1,929 kg of fuel, i.e. 2,591 kg of payload at 80% fuel.
Enough for one or two helicopters (for example 1,400 kg of fuel and 20 Vikhr): true to life, where the tanker Mi-8 carries ferry tanks of about 900 L.
Needs a tank smaller than the CH-47's 800 gal one, and its entry in `fatCowTypes` / `capabilitiesByType`.

<!-- Scenes — the "Pack" button is offered before the FARP's layout is finished: formalised as lot
     `.backlog/archive/FIX-FARP-PACK-DURING-LAYOUT.md` — pack refused during the layout, with the time left. -->

## Dropped groups — gather a scattered paratroop group before it marches

A paratroop group is rebuilt with each soldier where he landed, so after a long drop its soldiers can be spread over
a wide area. Such a group may not start the march CTLD orders after the landing (drop order, waypoint zone, or the
target of FEAT-AI-PARADROP). Idea: route the group first through a rally point inside its own spread, then to its
destination. To scope: where the rally point is taken, which orders use it (every order given after a paradrop, or a
distance threshold), and how a live test measures every soldier, not the leader only.

<!-- Paradrop — AI transports: board groups, drop them on a point, then send them to an objective: formalised as lot
     `.backlog/FEAT-AI-PARADROP/` — script boarding with a drop plan, drop points triggered by waypoint actions, a target
     zone per group, start check of the routes. Building plans from a zone naming convention is left to a later lot. -->

<!-- Dropped groups — the mortar and the JTAC do not follow their group's route: formalised as lot
     `.backlog/archive/FEAT-IMMOBILE-TYPES-MARCH.md` (ADR 0031) — mortar carried by its servant, JTAC immobile under a stand-in
     of the same name, group rebuilt where it arrives or stops. -->

## Dropped groups — configurable list of immobile types

The lot `FEAT-IMMOBILE-TYPES-MARCH` (ADR 0031) keeps the list of types that do not follow a route (`2B11 mortar`,
`JTAC`) in the code. If a mission maker uses a mod type with the same flaw, the list could become
a catalogue setting (`configVersion` increment and catalogue shape, per `CLAUDE.md`). To do the day the
need arises.

## Needs not covered by the mission API

Register of CTLD's needs that DCS's mission scripting API cannot meet, each with its concrete
case and its possible workaround.

- **Read the skill of a living unit.** Case: rebuilding a marching group (ADR 0031,
  `FEAT-IMMOBILE-TYPES-MARCH`) cannot copy the skill. **Covered for CTLD's groups by
  `FEAT-TROOP-SKILL`**: every troop CTLD creates gets the `troopSkill` setting (or the level set by
  `setTroopSkill`), CTLD remembers each group's level when it appears and reuses it on rebuilding and
  after an extraction. Still not covered: a group created by another script.
  The API offers no getter (`Unit`, `Group`, `Controller`); `env.mission` knows only the editor's units.

## Dropped groups — resume the march after a stop

With ADR 0031, a group that stops on its way (a fight, a lasing JTAC, an obstacle) is rebuilt on the spot,
with its mortar, and its march ends there: it does not set off again towards its objective after the fight. Resuming it
would require removing the mortar again and putting it back at the next stop, at every stop. Set aside for
now (more fragile, debatable gain); to revisit if crews ask for it. A fire order given to the
mortars (CTLD gives none today) also remains to be defined.

## Dropped groups — follow a route drawn in the Mission Editor on a template group

Asked on 2026-12-14 while reviewing the docs: a mission maker has no simple way to send a group CTLD has just spawned
(landed, fast-roped, parachuted) to a point of their choice. Rebuilding a Mission Editor of tasks inside CTLD (routes,
tasks, options, ROE, triggers, formations) is out of the question. The simple path is to **reuse the Mission Editor**:
the mission maker draws the route (and tasks) of a late-activated template group, and CTLD applies that route to the
group it spawns.

What exists today (checked in the code on 2026-12-14), by priority when a group is dropped (`_orderDropped`):

1. a troop template's `specificParams.task`, with two presets: `gotoNearestWPZ` (march to the nearest waypoint zone)
   and `AttackNearestEnemyOnLos` (march to the nearest enemy in line of sight). It has no field in the catalogue schema,
   the default configuration or ctld-tools, and no mission-maker documentation;
2. a waypoint zone `WPZ_<name>` the group lands in: it marches to the zone's centre (documented in the mission-maker
   zones page, which mentions only the ground drop and the fast-rope, though the parachute uses it too);
3. otherwise the nearest enemy within `maximumSearchDistance`, or a random walk within `maximumMoveDistance` (ADR 0029).

To scope: how a template group is named and linked (per troop template, per zone, per scripted call), which of its
waypoints and tasks are copied (route only first?), the priority against the three orders above, the march of immobile
units (ADR 0031: the mortar carried by its servant, the JTAC), and what happens when the template group does not exist.
CTLD's own order is given 2 s after the landing: a script that routes the group itself before that is overwritten.

## Metal FARP (CTLD_plugins) — hide the pad on pack with a draw argument

Context: [VEAF/CTLD_plugins#30](https://github.com/VEAF/CTLD_plugins/issues/30). A packed Metal FARP leaves its pad.
Idea: give the `FG_small_Helipad` model an argument that hides it, and set that argument when the pad is packed.

## Crate sections — hide or show a section from a mission script

Noted on 2026-12-17 with FEAT-CRATE-SECTION-VISIBILITY (GitHub issue #380), which hides crate sections from the
Request Equipment menu through the catalogue setting `hiddenCrateSections`, fixed for the whole mission. A mission
script could want to open a section later (a SAM section unlocked by an objective, a drone section after a briefing).
To scope: the function (by section name, per coalition or for both), the refresh of the Request Equipment menu of
every grounded transport, and whether the state survives a mission restart (today the setting is read once, at start).

## ctld-tools — empty a Mission data list in one click

Asked on 2026-12-17 while checking FEAT-CRATE-SECTION-VISIBILITY, which added a red cross that empties one crate
section after one confirmation. The other Mission data lists (logistic units, troop zones, waypoint zones, AI transport
zones, and the other list panels) still remove their entries one by one. Idea: the same red cross on each list panel's
title, with the same confirmation ("the N entries of X will be removed"); the panel stays, empty, with its add button.
To scope: which panels get it (plain lists only, or also maps such as the aircraft capabilities), and whether an
emptied list that the engine needs (for example no logistic unit at all) deserves a warning.

## Troops — require the aircraft's doors open to board or disembark

Asked on 2026-12-23: check whether CTLD offers a setting that makes boarding and disembarking troops (F10 orders)
depend on the aircraft's doors being open, and if not, whether one is wanted. To check first: what the code and the
catalogue already do with doors (native cargo conversion and parachute fitting read door states on some types), which
types expose a readable door state, and how an aircraft without one would behave.

## Troops — let DCS's own troop menu (F7) board the groups CTLD provides

Asked on 2026-12-25 by the maintainer, from the unit link mod work (DCS-mods-dev), to study, nothing to code yet.
CTLD's troop loading exists because DCS's standard interface could not board script-made groups. Seen in game on
2026-12-25 (single player; UH-1H, C-130J, Mi-8): a group spawned by script is offered by DCS's troop menu (F7) once it
has the task EmbarkToTransport {x, y, zoneRadius}, with its own position as the meeting point (otherwise the men walk
through the aircraft); a script can also board it with `group:embarking(<aircraft object id>)`. DCS then counts and
remembers the men aboard. Known limits: no one is drawn in the cabin, and two groups disembark on the very same spot.
Idea: replace the CTLD menu that loads a group directly by one that only provides a group near the aircraft, with a
CTLD option for the ergonomics: one step (the group appears and CTLD boards it through DCS, like F7) or several steps
(the group appears, the pilot boards it with F7). The unit link mod would then show those boardings in the hold
(scoping only, nothing delivered there). To check: what CTLD's troop functions do that DCS does not (stock, zones,
fast rope, parachute, mission order after landing, weight), a server with clients, the other aircraft types.

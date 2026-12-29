# Troop + JTAC lifecycle

**Source:** `src/CTLD_troop.lua`, `src/CTLD_jtac.lua`
**Entities:** `CTLDTroopGroup`, `CTLDJTAC`, `CTLDJTACDetector` (static helpers), `CTLDJTACMessage` (static)
**Singletons:** `CTLDTroopManager`, `CTLDJTACManager`

Troops and JTAC are documented together because a JTAC is **not a unit type** — it is a
capability that can ride on three different carriers, one of which is an infantry soldier inside a
composite troop group. The troop state machine and the JTAC registry are therefore tightly
coupled: deploying, extracting or losing a troop group has to start, freeze or tear down the JTAC
instances that live inside it.

Both managers follow the singleton idiom described in [Architecture](../architecture.md): one
instance per domain, obtained via `CTLDTroopManager.getInstance()` / `CTLDJTACManager.getInstance()`,
each built on `class()` from `src/core/class.lua`. Cross-cutting notifications are published on the
event bus (`EventDispatcher`) — see [Events](../events.md) for the full `OnJTAC*` /
`OnTroops*` catalogue.

Two diagrams accompany this page:

- [Troop + JTAC lifecycle state machine](../../assets/troops_jtac_lifecycle.svg) — every state and transition.
- [Troop transport flows](../../assets/troops_transport_flows.svg) — load / deploy / parachute paths.

## The three JTAC flavours

A JTAC descriptor drives lasing regardless of its DCS category. What differs between flavours is
whether the carrier can be **packed** (destroyed back into crates) and whether it can be **loaded**
(embarked onto a transport).

| Flavour | DCS category | Spawned by | Packable | Loadable | Registry key |
| --- | --- | --- | --- | --- | --- |
| **Troop** (infantry with `jtac=N`) | GROUND group | `embarkFromTroopZone()` → `disembark()` | No | Yes — held virtually in `_inTransit` | `unitName` (unit-keyed) |
| **Vehicle** (Hummer / SKP-11) | GROUND group | `spawnJTACVehicleForTransport()` or crate unpack | Yes — `packVehicle()` → `deregisterJTAC()` | Yes — `loadVehicle()` (virtual or DCS-native) | `groupName` (group-keyed) |
| **Drone** (MQ-9 / RQ-1A) | AIRPLANE | `deployAirJTAC()` or drone crate (`spawnAs = "AIRPLANE"`) | No (aircraft) | No — aircraft are not cargo in CTLD | `groupName` (group-keyed) |

Detection is by descriptor flag only: a crate descriptor with `isJTAC == true` becomes a JTAC on
unpack. There is no separate `JTAC_unitTypeNames` table — that legacy setting was removed, and
drones now reach the map through the standard Request Equipment crate menu
(`spawnAs = "AIRPLANE"`), not a dedicated vehicle-spawn menu.

The vehicle- and drone-side spawn/pack/load methods live in the crate and vehicle managers
(`CTLDVehicleSpawner:registerJTACVehicle()`, `CTLDVehicleSpawner:packVehicle()`,
`CTLDJTACManager:deployAirJTAC()`); this page describes how they call into `CTLDJTACManager`, not
their internals.

## Troop group state machine

A `CTLDTroopGroup` tracks troops from load to final disposal. It is **not a DCS object** — it lives
entirely in Lua memory, inside `CTLDTroopManager._inTransit[unitName]` (a list, so a transport can
carry several groups) or, once on the ground, as a name in `CTLDTroopManager._droppedGroups[coalition]`.

`CTLDTroopGroup.STATE` declares five constants:

```lua
CTLDTroopGroup.STATE = {
    TRZ_LOADED      = "TRZ_LOADED",    -- onboard, loaded from a TroopZone
    DEPLOYED        = "deployed",      -- on the ground as a live DCS group
    FIELD_LOADED    = "FIELD_LOADED",  -- onboard, recovered from the field
    DEPLOYED_EXZ    = "DEPLOYED_EXZ",  -- (declared; see note below)
    RETURNED_TO_TRZ = "RETURNED_TO_TRZ",
}
```

The transitions actually driven by the current code:

```
                 embarkFromTroopZone()                    disembark()
   (pickup TRZ) ─────────────────────► TRZ_LOADED ───────────────────────► DEPLOYED
                                            │                              (DCS group spawned)
                                            │                                   │
                     returnToTroopZone()    │                                   │ embarkFromField()
              (instance discarded, stock    │                                   ▼
               restored, JTACs freed)  ◄─────┘                              FIELD_LOADED
                                                                                │
                                                     disembark() (re-deploy)    │
                                            DEPLOYED ◄──────────────────────────┘

   disembark() while inside an extract zone with objectiveFlag:
              troops counted into the flag, group:deploy(nil), no DCS group, no JTAC
```

- On a **new load** (`embarkFromTroopZone()`) the group is stored in `_inTransit` with
  `_aliveUnits` / `_jtacUnits` pre-built from the template role composition. **No DCS group and no
  JTAC exist yet.**
- On **deploy** (`disembark()`) the DCS group is spawned by `CTLDObjectRegistry.spawnObject()`,
  `group:disembark(dcsGroup)` runs `_syncFromDCSGroup()` to rebuild `_aliveUnits` / `_jtacUnits`
  from the real DCS unit names, the group name is pushed into `_droppedGroups`, and its
  template/weight/total are cached in `_droppedTemplates` for accurate re-deploy after a field
  pickup.
- On **field pickup** (`embarkFromField()`) the nearest friendly dropped group is turned back into a
  `FIELD_LOADED` `CTLDTroopGroup` and its DCS group is destroyed.

**Names.** Landed and parachuted troops (virtual or animated) share the same names: the DCS group is
`TroopGrp_<sanitised template name>-<id>` and each unit `<ROLE>-<id>` (`INF`, `MG`, `JTAC`, `MORTAR`, `SVNT`…),
one unique id each, so two groups of the same template never collide. CTLD reads only the `JTAC` and `SVNT` unit
prefixes.

**Note — declared-but-unassigned states.** `DEPLOYED_EXZ` and `RETURNED_TO_TRZ` are declared in the
`STATE` table but the current paths do not assign them. An objective-zone drop reuses `DEPLOYED`
(via `group:deploy(nil)` — no DCS group, the extract zone's `objectiveFlag` is simply incremented by
`group.unitTotal`), and `returnToTroopZone()` discards the instance outright
(`_inTransit[unitName] = nil`) rather than parking it in a terminal state.

### `CTLDTroopGroup` unit tracking

```lua
self._aliveUnits = {}  -- [unitName] = dcsUnit (DCS Unit reference, not an index)
self._jtacUnits  = {}  -- [unitName] = true (subset of _aliveUnits flagged as JTAC)
```

`_syncFromDCSGroup()` fully rebuilds both maps from the live DCS group. JTAC soldiers are
identified by the **`JTAC` name prefix** (`name:match("^JTAC")`), set by `_registerOneTemplate()`
for every `jtac`-role unit; the prefix is exclusive to that role — all other roles use
`INF` / `MG` / `AT` / `AA` / `MORTAR` / custom prefixes. Mortar servant crew (`SVNT` prefix) are
excluded from both maps and from `unitTotal`. Keying by `unitName` (never by group index) means DCS
re-indexing surviving units after a death cannot corrupt the tracking.

## JTAC instance model

`CTLDJTAC.STATE` has five values: `IDLE`, `LASING`, `ORBITING` (flying, implies lasing),
`IN_TRANSIT` (ground JTAC embarked), and `DEAD`. The manager keeps **one `CTLDJTAC` per alive JTAC
unit**, not one per group — a composite troop group with two JTAC soldiers holds two entries.

Two registry conventions coexist in `CTLDJTACManager.jtacs`, distinguished by the entity's
`unitName` field:

| JTAC type | Entry point | Key in `jtacs` | `unitName` field | Loop resolves unit via |
| --- | --- | --- | --- | --- |
| Drone / vehicle JTAC | `startLase(groupName)` → `autoLase()` → `spawnJTAC()` | `groupName` | `nil` | `Group.getByName(groupName):getUnits()[1]` |
| Infantry JTAC in a troop group | `startLaseTroopUnit(unitName)` | `unitName` | set | `Unit.getByName(unitName)` |

The distinction is critical on death. A **group-keyed** JTAC whose DCS group has vanished is cleaned
up by `killJTAC(groupName)`, which destroys the group and publishes `OnJTACDead`. A **unit-keyed**
infantry JTAC must **never** call `killJTAC` — doing so would destroy the whole composite group and
kill its surviving infantry. Instead its `_autoLaseLoop` simply returns `nil` (stops) when
`Unit.getByName()` fails, and cleanup is done by `S_EVENT_DEAD → onUnitDead → deregisterJTAC(unitName)`.

Each JTAC is assigned a laser code from a pool (`jtacLaserCodeMin = 1111` …
`jtacLaserCodeMax = 1688`, codes with a 0 or a 9 left out), drawn from the top and freed on death/deregister.
A code imposed by the caller (`cfg.laserCode`, `autoLase(group, code)`) goes through `_resolveLaserCode()`: it leaves the pool for good (`jtac.codeImposed`, never freed), a JTAC holding it automatically is re-coded by `_recodeJTAC()` (lasing stopped with `STOP_REASON.CODE_CHANGED`, `code_changed` message on its previous radio), and another imposed holder keeps it with a WARN.
A radio passed in `cfg.radio` is kept as given (`jtac.radioSupplied`, `name` defaulted, `freq` stringified); otherwise `CTLDJTACDetector.calculateFMRadio()` derives
an FM guidance frequency from the code (`30 + floor((code-1000)/100) + ((code-1000) mod 100) * 0.05`),
giving roughly 31.5–40.4 MHz across the pool.

## JTAC spawn entry points per flavour

| Flavour | Path | JTAC registered by | Resulting state |
| --- | --- | --- | --- |
| Troop — load via TRZ then deploy | `embarkFromTroopZone()` → `disembark()` | `disembark()` loops `_jtacUnits`, calls `startLaseTroopUnit(unitName)` for each | `IDLE` → `LASING` |
| Troop — parachute drop | `parachuteTroops()` | virtual: the landing callback maps `_jtacUnits` slot names (`_u<idx>`) to spawned units by position; animated: the JTAC slots are mapped to unit names at hand-over and the ParaSim signal looks them up by name; both call `startLaseTroopUnit()` | `IDLE` → `LASING` |
| Vehicle — Request JTAC Equipment | `spawnJTACVehicleForTransport()` | `registerJTACVehicle()` + `startLase()` | `IDLE` → `LASING` |
| Vehicle — unpack `isJTAC` crate (GROUND) | `_spawnUnpacked()` → `_dispatchPostSpawn()` | `_dispatchPostSpawn()` sees `desc.isJTAC`, calls `startLase()` + `registerJTACVehicle()` | `IDLE` → `LASING` |
| Drone — unpack crate (`spawnAs = "AIRPLANE"`) | `_spawnUnpacked()` → `_dispatchPostSpawn()` | `_dispatchPostSpawn()` checks `desc.isJTAC` with no air/ground distinction, calls `startLase()` | `ORBITING` |
| Drone — `deployAirJTAC()` | direct menu path → `spawnFromDescriptor("AIRPLANE")` | `deployAirJTAC()` calls `startLase()` directly | `ORBITING` |

`embarkFromTroopZone()` deliberately does not spawn anything — it stores a virtual `CTLDTroopGroup`
in `_inTransit`. This is why a JTAC soldier lases nothing while riding a transport (its DCS unit
does not exist yet). `startLaseTroopUnit()` tolerates a not-yet-alive unit: the first `_autoLaseLoop`
is delayed +1 s and simply re-polls.

## Troop-JTAC transition rules per exit path

| Exit path | State | JTAC action required |
| --- | --- | --- |
| `embarkFromTroopZone()` | → `TRZ_LOADED` | None — no JTAC instances exist yet |
| `disembark()` (first deploy) | → `DEPLOYED` | `startLaseTroopUnit(unitName)` for every key in `_jtacUnits` |
| `parachuteTroops()` | → dropped group | On landing (virtual) or at the ParaSim signal (animated), `startLaseTroopUnit()` per JTAC slot mapped to a unit |
| `embarkFromField()` | → `FIELD_LOADED` | **`deregisterJTAC(unitName)` for every key in `_jtacUnits` BEFORE `group:destroy()`** |
| `disembark()` (re-deploy after field) | → `DEPLOYED` | `startLaseTroopUnit(unitName)` for every key in `_jtacUnits` |
| `returnToTroopZone()` | instance discarded | `deregisterJTAC(unitName)` for every key in `_jtacUnits` |
| disembark into extract zone with `objectiveFlag` | → `DEPLOYED` (no DCS group) | None — no group spawned, no JTAC ever instantiated |
| Abandoned aircraft (`cleanupDeadTransports()`, every second) | destroyed, or → `DEPLOYED` | Destroyed: `deregisterJTAC()` per key in `_jtacUnits`. Kept: as `disembark()` |

The **deregister-before-destroy** ordering in `embarkFromField()` is the key correctness invariant:
`group:destroy()` fires `S_EVENT_DEAD` for each JTAC unit, and without prior deregistration that
event would falsely trigger `killJTAC()` on a JTAC that is actually being recovered, not killed.

## The mission order of a dropped group

What a dropped group does on its own is its template's **mission order** (`dropOrder` on a `loadableGroups` entry,
FEAT-TROOP-DROP-ORDER). `_dropOrderOf(tmpl)` resolves it once per template and caches it in `tmpl._dropOrder`: the
template's `dropOrder`, else the old template task `specificParams.task`, the old names mapped
(`gotoNearestWPZ` → `zoneOnly`, `AttackNearestEnemyOnLos` → `enemyOnly`); absent or unknown gives
`zoneThenEnemyThenWander`, an unknown value with one `WARN`. The resolved order rides on the `CTLDTroopGroup`
(`dropOrder`) from boarding (`embarkFromTroopZone`, `preLoadTransport`), is kept in `_droppedTemplates[groupName]` once
dropped, and is restored by `embarkFromField` (an extracted group keeps its order).

Every drop path routes through `_orderDropped(grpName, point, coalitionId, dropOrder, searchDistance)`: `disembark`
(ground unload, fast-rope, AI transports), both troop parachutes (on landing, or at ParaSimNative's signal), the scripted
spawns (`spawnGroupAt*`, with their own search distance) and the vehicle unload (`dropOrder` nil: the default).

| Mission order | Destination | Nothing fits |
|---|---|---|
| `zoneThenEnemyThenWander` | `getWaypointZoneAt(point)` centre, else `_orderDroppedGroup()` (ADR 0029: `_nearestEnemyPoint()`, else a random point within `maximumMoveDistance`) | no order when both distances are 0 |
| `zoneOnly` | `getNearestWaypointZone(point, coalition)` centre | no order |
| `enemyOnly` | `_nearestEnemyPoint()` within the search distance | no order |

The route is given 2 s later by `_scheduleRoute()`, like every CTLD route. The template task this replaces
(`_assignPostSpawnTask`, with a line-of-sight search over every enemy unit) is gone.

## A dropped group on the march (immobile types)

Every route CTLD gives a dropped group — whatever its [mission order](#the-mission-order-of-a-dropped-group) sends it to
(shared routing or the helicopter unload) — goes through `_giveRoute()`
([ADR 0031](https://github.com/VEAF/CTLD/blob/develop/dev/adr/0031-immobile-units-are-carried-or-stand-in-during-a-march.md)).
Before the route, `_startMarch()` looks for units of an **immobile type** (the constant list: `2B11 mortar`, `JTAC`):

- one followed by its servant (`SVNT-`) is a **carried mortar**: recorded in `_marches[groupName].carried` and destroyed;
  `_carriedCount()` adds it to `_countLogicalUnits()` (extraction, nearest dropped group) and to the orphaned-servant
  check of `onUnitDead()`; an extraction clears the march;
- one with no servant walks under a **stand-in**: `_rebuildMarchGroup(…, false)` recreates the group (same group and
  unit names, units where they stand) with the coalition's rifleman type in its place.

`_watchMarch()` runs every 5 s: a unit within 50 m of the destination (arrived), or no unit moved more than 5 m in
60 s (stopped), ends the march; `_rebuildMarchGroup(…, true)` recreates the group with each unit's own type and each
carried mortar 1 m from its servant (or from the first survivor); no new route is given. Each recreated unit keeps
its heading (a mortar takes its servant's); since the mission API cannot read a unit's skill, it gets the skill CTLD
recorded for the group when it appeared (`_groupSkills`, see below). A group with no unit left
clears its march. Every unit CTLD destroys or replaces is put in `_marchIgnoreDeath` for 5 s, so the deaths DCS reports
are not taken for casualties (a troop JTAC stays registered for the laser, which looks its unit up by name).

## The skill of a troop group

Every troop unit CTLD spawns gets one skill (FEAT-TROOP-SKILL): `_troopSkill()` returns the level set by
`setTroopSkill()` during the mission, else the `troopSkill` setting (`Excellent` when it is not a DCS level). It is
passed to the object registry (`overrides.skill`; scenes keep the registry's `High`), written in each unit of the virtual
troops parachute, and handed per unit to ParaSimNative (`Random` as is). The level a group got when it appeared is
recorded in `_groupSkills[groupName]` and reused for its whole life: the march rebuild recreates its units with it, and
an extraction carries it aboard (`CTLDTroopGroup.skill`), so the group is dropped again with it. `setTroopSkill()`
therefore concerns new groups only; it is not kept across a mission restart.

## Animated troop parachute (ParaSimNative)

`parachuteTroops()` has two ways to land a group ([ADR 0030](https://github.com/VEAF/CTLD/blob/develop/dev/adr/0030-animated-troop-parachute-is-delegated-to-parasimnative.md)).
The **animated troop parachute** needs the [ParaSimNative mod](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative)
(ParaSimNative 0.3 or later) on the server; without it, the **virtual troops parachute** runs as before.

**Where the code lives.** Everything that knows the mod is in the module `CTLDParaSim` (`src/CTLD_paraSim.lua`),
a concrete adapter with three functions: `isReady()` (`true`, or `false` and the reason), `descentRate()` and
`parachuteGroup(aircraftName, group, onGroupLanded)`. The troop manager keeps what is CTLD's: unit names, JTAC, the
hold, the messages, the events and the handling after landing. A change of ParaSim's contract changes only that
module. It is not a CTLD plugin, for the reasons recorded in ADR 0030.

- **Ready?** `CTLDParaSim.isReady()` checks, at drop time, that `ParaSimNative` exists, that its version is 0.3 or
  more, and that `ParaSimNative.ready()` answers `true`. Never at load time: the mod's hook injects it at the end of
  the mission load, possibly after CTLD started. A positive answer is kept for the mission (`CTLDParaSim.reset()`
  forgets it); a negative one is not. The troop manager's `_noteParaSimUnused()` writes why, once per mission, at INFO.
- **Hand-over** (`_parachuteAnimated()`, then `CTLDParaSim.parachuteGroup()`, which calls
  `ParaSimNative.dropGroup(aircraftUnitName, group, opts)`), with `group = { name, countryId, units }`. The name is
  CTLD's unique group name; each unit carries its real type and its final name (`JTAC-` / `SVNT-` prefixes kept); the
  mortar's servant has `besidePrevious = true` (it does not jump and is recreated 1 m from its mortar). The call is
  protected: a refusal (`nil, message`) or an error falls back to the virtual troops parachute before the group
  leaves `_inTransit`.
- **During the descent** each soldier is already a ground unit under its final name. The announcement uses
  `CTLDParaSim.descentRate()`, ParaSim's `DESCENT_RATE` (about 4.3 m/s); `parachuteDescentRateTroops` is the virtual
  parachute's.
- **The signal** (`opts.onGroupLanded(result)`, read by `CTLDParaSim` and handled by `_onAnimatedParachuteLanded()`): ParaSim has recreated
  the group under its name, each unit at its own landing point; the units are new DCS objects, looked up by name.
  CTLD registers the dropped group and its template, starts the JTAC laser, gives the dropped-group order from the
  first landing point, and publishes `OnTroopsParachuteLanded` with the real points. With no group recreated, it
  logs a WARN, and tells the pilot the troops were lost when jumps were refused.
- ParaSim also sends a DCS event (`ParaSimNative.EVENT_GROUP_LANDED`, 8800) with the same fields, for other
  scripts. CTLD does not use it; its event bridge ignores ids it has no handler for.

The contract itself is ParaSim's `docs/INTEGRATION.md` (in the ParaSim repository).

## Vehicle & drone transitions

Ground-vehicle and drone JTACs are group-keyed, so their load/unload/pack transitions call the
group-keyed `CTLDJTACManager` methods directly. Summary of the states they drive:

| Transition | Trigger | State before → after | `jtacs[]` | JTAC action |
| --- | --- | --- | --- | --- |
| Load (menu) | `loadVehicle(method = menu_ctld)` | `LASING`/`IDLE` → `IN_TRANSIT` | freed to `nil` | `setJTACInTransit()` → `setInTransit()` (stop lase, free code retained on entity) |
| Load (DCS native) | vehicle enters transport bbox | `LASING`/`IDLE` → `IN_TRANSIT` | freed to `nil` | `setJTACInTransit()`; DCS unit stays alive, linked inside the aircraft |
| Unload (menu) | `unloadVehicle(method = menu_ctld)` | `IN_TRANSIT` → `IDLE` | recreated | `resumeJTAC()` → `startLase()` |
| Unload (DCS native) | vehicle exits transport bbox | `IN_TRANSIT` → `IDLE` | recreated | `resumeJTAC()` → `startLase()` |
| Parachute vehicle | `parachuteVehicle()` | `LOADED` → `WAITING` | recreated | `resumeJTAC()` in the landing callback |
| Pack | `packVehicle()` | `LASING`/`IDLE` → removed | freed to `nil` | `deregisterJTAC()` — silent, no `OnJTACDead` |
| Destroyed (combat) | `S_EVENT_DEAD` | any → `DEAD` | freed to `nil` | `killJTAC()` publishes `OnJTACDead` |
| Drone destroyed | `S_EVENT_DEAD` | `ORBITING`/`LASING` → `DEAD` | freed to `nil` | `killJTAC()` |

`setJTACInTransit()` calls the entity's `setInTransit()`, which stops the laser and sets state
`IN_TRANSIT`; while in transit `_autoLaseLoop` returns the search interval without probing DCS unit
existence, because the unit is intentionally absent from the map (destroyed on virtual load, or
hidden inside the aircraft on DCS-native load). `deregisterJTAC()` is the **silent** path
(vehicle packed back into crates): it stops lasing, releases target claims, frees the laser code,
removes the registry entry, and does **not** publish `OnJTACDead` — packing is not a combat death.
A JTAC **group** of several vehicles keeps its JTAC while one of them is on the ground, and lases from the first such
unit. A vehicle taken while another stays on the ground leaves its group for good, whether loaded from the F10 menu (re-created in a group of its own when unloaded) or by DCS cargo (when released). So only the last vehicle carried gives the JTAC back. The JTAC is suspended when the last one is carried, removed silently when the last one is packed, and lost —
`killJTAC()`: message and `OnJTACDead` — when the last one is destroyed or lost with its aircraft.
Drones cannot be loaded, so `IN_TRANSIT` never applies to them.

## `S_EVENT_DEAD` synchronisation

Every death of a unit in a deployed troop group is routed from `CTLDDCSEventBridge` to
`CTLDTroopManager:onUnitDead(unitName)`:

1. `_findGroupByAliveUnit(unitName)` locates the owning `CTLDTroopGroup` (searching `_inTransit`
   first, then reconstructing from `_droppedGroups`).
2. `wasJtac` is captured **before** mutation (`grp._jtacUnits[unitName] ~= nil`).
3. `_removeDeadUnit(unitName)` drops the unit from `_aliveUnits` and `_jtacUnits` and recomputes
   `unitTotal`.
4. If `wasJtac`, `CTLDJTACManager:deregisterJTAC(unitName)` is called — the unit-keyed cleanup that
   frees the laser without touching the surviving composite group.

## Transport kill with FIELD_LOADED troops

When a transport carrying `FIELD_LOADED` troops is shot down, the `_jtacUnits` those troops held are
still referenced in `CTLDJTACManager.jtacs` and would become orphan zombies (the DCS units no longer
exist, but the JTAC entries and their laser codes are still allocated). `cleanupDeadTransports()`
handles this: for every stale `_inTransit` entry whose transport `Unit.getByName()` no longer
exists, it iterates each group's `_jtacUnits` and calls `deregisterJTAC()` before clearing the
`_inTransit` slot. `onTransportDead()` triggers this cleanup immediately on the transport's death
event rather than waiting for the next poll tick.

## Legacy terminology (v1 → v2)

The v2 rewrite renamed the troop lifecycle vocabulary to make the load/deploy/recover semantics
explicit. See [Migration v1 → v2](../migration-v1-v2.md) for the wrapper layer.

| v1 name | v2 name |
| --- | --- |
| `loadFromZone()` | `embarkFromTroopZone()` |
| `deploy()` / `unload()` | `disembark()` |
| `extract()` | `embarkFromField()` |
| `returnToBase()` | `returnToTroopZone()` |
| `LOADED` state | `TRZ_LOADED` |
| `EXTRACTED` state | `FIELD_LOADED` |
| `hasJtac` (boolean) | `_jtacUnits` (map) |
| group index-based tracking | `unitName`-based map tracking |

`CTLDTroopGroup.deploy` is kept as an alias of `disembark` for backward compatibility during the
transition.

## Multi-JTAC target deconfliction

When several JTACs are active at once — any mix of infantry, vehicle and drone — `CTLDJTACManager`
stops them from all lasing the same target through a shared claim table:

```lua
self._claimedTargets = {}  -- { [enemyUnitName] = jtacKey }
-- jtacKey = unitName (unit-keyed infantry) or groupName (group-keyed vehicle/drone)
```

**Claim lifecycle:**

| Event | Action |
| --- | --- |
| JTAC locks a new target | `_claimTarget(jtacKey, enemyUnitName)`, which keeps the claim of a JTAC already on it (target chosen in the menu) |
| Lasing stops (any reason) | `_releaseTarget(enemyUnitName, jtacKey)` — from `_stopLaseAndPublish()`; only the holder releases, and another JTAC still lasing the target takes the claim over |
| JTAC deregistered / killed | `_releaseTarget()` + `_releaseAllTargetsFor(jtacKey)` (belt-and-suspenders) |
| `cleanup()` | `_claimedTargets = {}` |

**Target selection** (search phase of `_autoLaseLoop`), gated by `ctld.gs("JTAC_targetDeconfliction")`
(enabled unless explicitly `false`):

1. `CTLDJTACDetector.findAllVisibleEnemies()` returns every LOS-visible enemy within
   `JTAC_maxDistance`, sorted by priority then distance. Priority tiers: `hpriority` (1) >
   `priority` (2) > Air Defence (3) > standard (4). LOS uses `land.isVisible` with a +2 m height
   offset on both endpoints. Aircraft in flight and inactive units are never candidates (#461), and the
   lased target is dropped once it is airborne or farther than `JTAC_maxDistance` (#462).
2. Iterate the candidates, skipping any `candidate.unitName` already in `_claimedTargets`.
3. The first unclaimed candidate is claimed **before** DCS spots are created — preventing a
   concurrent JTAC loop from grabbing the same target within the same scheduler tick — then lasing
   starts.

With deconfliction disabled, the loop simply takes `candidates[1]`.

**Target renewal** (the critical case — target destroyed or LOS lost): `_stopLaseAndPublish()`
releases the claim on the lost target, and execution falls straight through to the search phase in
the same `_autoLaseLoop` tick, so the JTAC immediately picks the next unclaimed candidate from a
fresh `findAllVisibleEnemies()` call. Several JTACs losing their target simultaneously (e.g. one
explosion) therefore each acquire a **different** next target instead of converging on the same one.

`CTLDJTACDetector.findNearestVisibleEnemy()` is now a thin wrapper returning
`findAllVisibleEnemies()[1]`, kept for callsites that only need the single best candidate and do not
require deconfliction.

## What the log says about a JTAC

A pilot who finds no spot on the JTAC's code is answered from the DCS log, where every JTAC line starts with `[JTAC]` at `INFO`:

| Line | When |
| --- | --- |
| `[JTAC] register: 'Reaper 1', code 1511 (imposed), radio 36.0 FM` | the JTAC registers; `imposed` is a code the caller gave, `pool` one drawn from the pool |
| `[JTAC] claim: 'Reaper 1' → 'BMP-2 #1'` | the JTAC picks a target |
| `[JTAC] lase: 'Reaper 1', code 1511 on 'BMP-2 #1' (BMP-2), range 5000 m, JTAC at 3000 m, spot created` | the spot is created: the code it carries, the slant range from the JTAC, the JTAC's altitude, and whether `Spot.createLaser` returned a spot (`NO spot` otherwise) |
| `[JTAC] release claim on 'BMP-2 #1' (was: 'Reaper 1')` | lasing stops, for any reason |

A re-coded JTAC logs `re-coded <old> -> <new>`, and its next `lase` line carries the new code.

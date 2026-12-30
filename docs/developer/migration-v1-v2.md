# Migration v1 → v2

CTLD v2 is a modular rewrite, but the public v1 surface is preserved. Missions that call the
original `ctld.*` global functions from a **DO SCRIPT** trigger keep working unchanged — every v1
entry point survives as a thin wrapper that forwards to the corresponding v2 manager and logs a
deprecation warning. This page explains the wrapper principle, gives the full v1 → v2 mapping, and
shows how to port the one construct that is *not* wrapped: the catch-all callback.

## Wrapper principle

All 22 v1 global functions (`ctld.spawnGroupAtTrigger`, `ctld.JTACAutoLase`, …) live in
`src/legacy/legacy_api.lua`. Each wrapper does two things:

- forwards the call, argument-for-argument, to the equivalent v2 manager method obtained via
  `Manager.getInstance()`;
- logs a deprecation warning at `WARN` level through `ctld.logWarning()`, so it appears in both
  `DCS.log` and `CTLD.log`.

There is no behaviour change — the wrapper is a pure delegate. Legacy missions run as-is; the
warnings are a nudge to migrate, not an error.

```lua
--- @deprecated Use CTLDJTACManager:autoLase()
function ctld.JTACAutoLase(_jtacGroupName, _laserCode, _smoke, _lock, _colour, _radio)
    ctld.logWarning("DEPRECATED: ctld.JTACAutoLase — use CTLDJTACManager:autoLase()")
    CTLDJTACManager.getInstance():autoLase(_jtacGroupName, _laserCode, _smoke, _lock, _colour, _radio)
end
```

The legacy file is loaded last (after all managers, just before `CTLD_bootstrap.lua`) so every
target manager is defined by the time a wrapper can be called.

## Migration table

Replace each v1 `ctld.*` call with the v2 form on the right. Argument order and names below match
the actual wrapper signatures in `src/legacy/legacy_api.lua` — some legacy documentation quoted a
different order.

### Troops / transport — `CTLDTroopManager`

| v1 call | v2 equivalent |
| --- | --- |
| `ctld.spawnGroupAtTrigger(side, number, triggerName, searchRadius)` | `CTLDTroopManager.getInstance():spawnGroupAtTrigger(side, number, triggerName, radius, searchDistance)` |
| `ctld.spawnGroupAtPoint(side, number, point, searchRadius)` | `CTLDTroopManager.getInstance():spawnGroupAtPoint(side, number, point, radius, searchDistance)` |
| `ctld.preLoadTransport(unitName, number, troops)` | `CTLDTroopManager.getInstance():preLoadTransport(unitName, number, troops)` |
| `ctld.loadTransport(unitName, vehicleTypes)` | `CTLDTroopManager.getInstance():loadTransport(unitName, vehicleTypes)` |
| `ctld.unloadTransport(unitName, vehicleTypes)` | `CTLDTroopManager.getInstance():unloadTransport(unitName, vehicleTypes)` |
| `ctld.unloadInProximityToEnemy(unitName, distance)` | `CTLDTroopManager.getInstance():unloadInProximityToEnemy(unitName, distance)` |

In v1 the last argument of `ctld.spawnGroupAtTrigger` / `ctld.spawnGroupAtPoint` was the **enemy search
distance** of the spawned group (a negative value counts as `0`), and the units were placed on a circle of
30 m. The deprecated wrappers keep both meanings. The v2 methods take the placement circle as `radius` and the
search distance as an optional last parameter (omitted: `maximumSearchDistance`; `0` looks for no enemy).

#### Two v1 settings: `maximumMoveDistance` and `minimumDeployDistance`

Neither had a key in CTLD 2.0 to 2.3 (a snapshot that carried them was silently ignored).

**`maximumMoveDistance` (v1, default 2000) is back.** A *dropped group* (troops dropped by a pilot, by
fast-rope, by parachute or by an AI transport, a whole vehicle unloaded from a transport, or a group spawned by
`spawnGroupAtTrigger` / `spawnGroupAtPoint`) acts on its own, as in v1: it goes for the nearest enemy ground
group within `maximumSearchDistance` (now `4000` again), otherwise it walks to a random point within
`maximumMoveDistance` of where it was dropped. A waypoint zone, or a task declared by the troop template, keeps
priority. A vehicle that comes out of an unpacked crate is not concerned. **To get idle groups back (the 2.0 to 2.3
behaviour), set both distances to `0`.** VMCT-style missions that set `maximumMoveDistance` to `100` keep that value.

**`minimumDeployDistance` (v1, default 1000) became a switch, `forbidUnpackInLogisticZone` (default `false`).**
v1 refused any unpack when the helicopter was within that distance of a logistic zone or unit. CTLD 2 keeps its
rule of no block by default; with `forbidUnpackInLogisticZone: true`, an ordinary crate is refused inside a
friendly logistic zone ("You can't unpack that here! Take it to where it's needed!") and a parachuted equipment
crate does not unpack by itself there. FOB and FARP crates keep their own rules. A snapshot that still carries
`minimumDeployDistance` gets a startup notice naming the new setting:

```
[NOTICE] config: minimumDeployDistance is not read by CTLD 2 — set forbidUnpackInLogisticZone: true
to refuse unpacking crates inside a logistic zone
```

### Zones — `CTLDZoneManager`

| v1 call | v2 equivalent |
| --- | --- |
| `ctld.activatePickupZone(zoneName)` | `CTLDZoneManager.getInstance():setTroopZoneActive(zoneName, true)` |
| `ctld.deactivatePickupZone(zoneName)` | `CTLDZoneManager.getInstance():setTroopZoneActive(zoneName, false)` |
| `ctld.changeRemainingGroupsForPickupZone(zoneName, amount)` | `CTLDZoneManager.getInstance():changeRemainingGroups(zoneName, amount)` |
| `ctld.activateWaypointZone(zoneName)` | `CTLDZoneManager.getInstance():activateWaypointZone(zoneName)` |
| `ctld.deactivateWaypointZone(zoneName)` | `CTLDZoneManager.getInstance():deactivateWaypointZone(zoneName)` |
| `ctld.createExtractZone(zone, flagNumber, smoke)` | `CTLDZoneManager.getInstance():createExtractZone(zone, flagNumber, smoke)` |
| `ctld.removeExtractZone(zone, flagNumber)` | `CTLDZoneManager.getInstance():removeExtractZone(zone, flagNumber)` |
| `ctld.countDroppedGroupsInZone(zone, blueFlag, redFlag)` | `CTLDTroopManager.getInstance():startGroupCountWatcher(zone, blueFlag, redFlag)` |
| `ctld.countDroppedUnitsInZone(zone, blueFlag, redFlag)` | `CTLDTroopManager.getInstance():startUnitCountWatcher(zone, blueFlag, redFlag)` |

Two zone operations have no v1 predecessor and are only reachable through the v2 API:

| New in v2 | Purpose |
| --- | --- |
| `CTLDZoneManager.getInstance():activateLogisticZone(name)` | Enable a logistic (crate-spawn) zone |
| `CTLDZoneManager.getInstance():deactivateLogisticZone(name)` | Disable a logistic zone |

> **Note.** `activatePickupZone` / `deactivatePickupZone` and the two dropped-count helpers do not
> map to same-named v2 methods. Pickup activation is now a single toggle,
> `setTroopZoneActive(name, active)`, and the count helpers were moved to `CTLDTroopManager` as
> `startGroupCountWatcher` / `startUnitCountWatcher`.

#### `dropOffZones` is gone — use an `aiZones` entry

**v1.** `dropOffZones` listed `{ zoneName, smokeColour, side }` records and did two things: an **AI
transport** carrying troops or a vehicle auto-unloaded when it landed inside one, and the zone was
**smoked** in its colour on the periodic refresh.

**v2 reads nothing under that key.** A migrated mission whose AI transports stopped unloading is
looking at this. CTLD 2 says so at mission start, once, in the startup report:

```
[NOTICE] config: dropOffZones is not read by CTLD 2 — declare each AI drop-off point
as an aiZones entry with isDropoff: true
```

The replacement is richer: an `aiZones` entry drops **troops, virtual vehicles and physical
vehicles**, and `aiDropMode` chooses how — `G` on the ground only, `P` by parachute only, `GP`
either.

```yaml
# v1
#   dropOffZones:
#     - [dropzone1, green, 2]     # BLUE, smoked green
#     - [dropzone2, red,   1]     # RED,  smoked red

# v2 — same two zones, in mm_facing:
aiZones:
  - dcsZoneName: dropzone1
    coalition: BLUE
    isPickup: false
    isDropoff: true
    aiDropMode: GP
  - dcsZoneName: dropzone2
    coalition: RED
    isPickup: false
    isDropoff: true
    aiDropMode: GP
```

The trigger zones keep their Mission Editor names; only the declaration moves.

!!! info "An AI zone is not smoked — deliberately"
    The v1 colour has no equivalent, and that is a decision, not an oversight: an AI drop-off zone
    exists for AI routing, and no pilot needs to find it on the map. If you do want the spot marked,
    place a second, inert troop zone over it (`TRZ_<name>_<side>_0_nil_0`) — it is smoked in the
    coalition colour from `troopZoneSmokeColor`.

    **Give it a different logical name.** A TRZ is registered under its parsed name (`TRZ_dropzone1_B_0_nil_0`
    registers as `dropzone1`), and an `aiZones` entry whose `dcsZoneName` is already a known troop
    zone is skipped — so naming the marker after the AI zone silently disables the AI zone. Call the
    marker `TRZ_dropmarker1_B_0_nil_0` and both work.

### Crates — `CTLDCrateManager`

| v1 call | v2 equivalent |
| --- | --- |
| `ctld.spawnCrateAtZone(side, weight, zone)` | `CTLDCrateManager.getInstance():spawnCrateAtZone(side, weight, zone)` |
| `ctld.spawnCrateAtPoint(side, weight, point, hdg)` | `CTLDCrateManager.getInstance():spawnCrateAtPoint(side, weight, point, hdg)` |
| `ctld.cratesInZone(zone, flagNumber)` | `CTLDCrateManager.getInstance():startCrateCountWatcher(zone, flagNumber)` |

### Beacons — `CTLDBeaconManager`

| v1 call | v2 equivalent |
| --- | --- |
| `ctld.createRadioBeaconAtZone(zone, coalition, batteryLife, name)` | `CTLDBeaconManager.getInstance():createAtZone(zone, coalition, batteryLife, name)` |

### JTAC — `CTLDJTACManager`

| v1 call | v2 equivalent |
| --- | --- |
| `ctld.JTACAutoLase(group, code, smoke, lock, colour, radio)` | `CTLDJTACManager.getInstance():autoLase(group, code, smoke, lock, colour, radio)` |
| `ctld.JTACStart(group, code, smoke, lock, colour, radio)` | `CTLDJTACManager.getInstance():startLase(group, code, smoke, lock, colour, radio)` |
| `ctld.JTACAutoLaseStop(group)` | `CTLDJTACManager.getInstance():stopAutoLase(group)` |

## Replacing `ctld.addCallback`

`ctld.addCallback` is the one v1 construct that is **not** wrapped. v1 registered a single
catch-all handler that received every event and demultiplexed on a numeric id:

```lua
-- v1
ctld.addCallback(function(event)
    if event.id == ctld.events.S_EVENT_CRATE_SPAWNED then
        -- handle
    end
end)
```

v2 replaces this with targeted subscriptions on the internal event bus. Subscribe by event name
through `EventDispatcher`; only the matching handler fires, and any number of subscribers can
listen for the same event:

```lua
-- v2
EventDispatcher.getInstance():subscribe("OnCrateSpawned", function(evt)
    -- evt.crateName, evt.coalition, evt.spawnedBy, evt.position
end)
```

This removes the `if/elseif` chain, avoids running unrelated handlers, and lets independent features
subscribe to the same event without interfering. See [Events](events.md) for the full event
catalogue and payload shapes.

## Complete migration example

A representative v1 **DO SCRIPT** and its v2 equivalent.

**v1:**

```lua
ctld.spawnGroupAtTrigger(coalition.side.BLUE, 10, "LZ_NORTH", 100)
ctld.JTACAutoLase("ENEMY_ARMOUR", 1688, true)
ctld.addCallback(function(e)
    if e.id == ctld.events.S_EVENT_TROOPS_DEPLOYED then
        trigger.action.outText("Troops landed!", 10)
    end
end)
```

**v2:**

```lua
local tm   = CTLDTroopManager.getInstance()
local jtac = CTLDJTACManager.getInstance()
local ed   = EventDispatcher.getInstance()

tm:spawnGroupAtTrigger(coalition.side.BLUE, 10, "LZ_NORTH", 100)
jtac:autoLase("ENEMY_ARMOUR", 1688, true)
ed:subscribe("OnTroopsUnloaded", function(evt)
    trigger.action.outText("Troops landed!", 10)
end)
```

`OnTroopsDeployed` covers the **parachute** drop only. A drop on the ground, by fast-rope or into an extraction
zone is `OnTroopsUnloaded`. The four v1 troop callbacks map to these events:

| v1 callback `action` | v2 event |
| --- | --- |
| `dropped_troops` | `OnTroopsUnloaded` (and `OnTroopsDeployed` for a parachute drop) |
| `load_troops` | `OnTroopsLoaded` |
| `extract_troops` | `OnTroopsExtracted` |
| `unload_troops_zone` | `OnTroopsReturned` |

## Which aircraft are transports

v2 decides from `capabilitiesByType` alone: an aircraft with an entry is a transport, one without
keeps the CTLD menu but none of its carrying — see
[Configuration](../mission-maker/configuration.md#per-aircraft-capabilities).

CTLD 2 ships entries for the Gazelle variants (`SA342L`, `SA342M`, `SA342Minigun`, `SA342Mistral`)
and the `Yak-52`, matching what v1 declared for them: one soldier, no crates. With that limit, the
embark menu offers only a template of one — `Single JTAC` in the stock catalogue — which is what a
light scout realistically inserts.

!!! warning "The Ka-50 is deliberately absent"
    v1 let a `Ka-50` sling crates and carry `numberOfTroops` soldiers. That was not a decision: it
    had no entry in v1's own tables either, and `ctld.getUnitActions` / `ctld.getTransportLimit`
    fell through to `{crates = true, troops = true}` and the global troop limit
    ([CTLD.lua:11088-11102](https://github.com/VEAF/CTLD/blob/master/migration/source/CTLD.lua#L11088)).

    CTLD 2 does not carry that over. A single-seat attack helicopter is not a transport, and giving
    it an entry with every transport field set to `false` would add exactly one thing — the ability
    to drop a radio beacon — while advertising a transport that is not one. Recon and JTAC status,
    the reasons usually given for listing it, work without any entry.

    If your mission wants a beacon-dropping Ka-50, add the entry yourself: it is configuration, not
    engine behaviour.

## Pack vehicle (new in v2)

v1 had no working pack-vehicle path. v2 adds it on `CTLDVehicleSpawner`, driven from the F10 menu
but also callable directly:

```lua
-- Find CTLD-managed vehicles in WAITING state within pack range of a transport.
-- Returns an array of { unitName = string, descriptor = table }.
local vehicles = CTLDVehicleSpawner.getInstance():findPackableVehicles(transportUnit)

-- Pack one: destroys the vehicle DCS unit, spawns the required crates near the transport,
-- and publishes OnVehiclePacked.
CTLDVehicleSpawner.getInstance():packVehicle(transportName, vehicleName, playerObj)
```

`findPackableVehicles` only returns CTLD-managed vehicles that are in the `WAITING` state, so scene
props (guards, workers, static decoration) never pollute the result. The F10 **Pack Vehicle**
submenu is populated automatically when a transport lands within
`ctld.gs("maximumDistancePackableUnitsSearch")` of a packable vehicle.

## Scenes moved to plugins (2.0.0)

The **Metal FARP** scene is no longer bundled in `CTLD.lua`. It is now an opt-in plugin in the
[`VEAF/CTLD_plugins`](https://github.com/VEAF/CTLD_plugins) repository (it depends on the
`Farp_FG_Petit_Helipad` mod, which does not belong in the core deliverable).

If your mission offered Metal FARP, download its plugin `.lua` from the
[plugin catalogue](https://veaf.github.io/CTLD_plugins/) and load it from a **mission-start trigger,
after** the trigger that loads `CTLD.lua`:

```
Trigger 1 (MISSION START): DO SCRIPT FILE → CTLD.lua
Trigger 2 (MISSION START): DO SCRIPT FILE → metal-farp.lua
```

The scene then self-registers exactly as before and its crate reappears in **Request Equipment**. No
other change is required; the other FARP/FOB/minefield scenes remain built in.

---

See [Architecture](architecture.md) for the manager / singleton idiom these calls rely on, and the
[API reference](api-reference.md) for the full method surface of each manager.

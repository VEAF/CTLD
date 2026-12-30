# Legacy API

If you already have a mission built on **CTLD v1**, its `DO SCRIPT` triggers and helper
scripts keep working under v2. CTLD ships thin compatibility wrappers that reproduce the v1
`ctld.*` global functions and forward each call to the matching v2 manager.

## The compatibility promise

- **22 v1 functions are wrapped.** Each one delegates internally to a v2 manager, so your
  existing calls behave as they did in v1.
- **Every call logs a deprecation warning** to `ctld.log` (and DCS.log). The wrappers are
  supported in v2 but will be **removed in v3** — plan to migrate before then.
- **`ctld.addCallback` is *not* wrapped.** v1 callbacks have no drop-in replacement: calling it only writes a warning
  to the log. Use the v2 event system instead (see [Callbacks](#callbacks) below).

For new missions, prefer the v2 managers directly. The full mapping and migration steps live
in the developer docs — this page only covers what a mission maker with a v1 script needs.

> See the [Migration v1 → v2](../developer/migration-v1-v2.md) guide for the complete
> function-by-function migration path.

## Troops and transport

| v1 function | Delegates to |
|---|---|
| `ctld.spawnGroupAtTrigger(groupSide, number, triggerName, searchRadius)` | `CTLDTroopManager:spawnGroupAtTrigger()` |
| `ctld.spawnGroupAtPoint(groupSide, number, point, searchRadius)` | `CTLDTroopManager:spawnGroupAtPoint()` |
| `ctld.preLoadTransport(unitName, number, troops)` | `CTLDTroopManager:preLoadTransport()` |
| `ctld.loadTransport(unitName, vehicleTypes)` | `CTLDTroopManager:loadTransport()` |
| `ctld.unloadTransport(unitName, vehicleTypes)` | `CTLDTroopManager:unloadTransport()` |
| `ctld.unloadInProximityToEnemy(unitName, distance)` | `CTLDTroopManager:unloadInProximityToEnemy()` |

The number or composition table given to `spawnGroupAtTrigger`, `spawnGroupAtPoint` and `preLoadTransport` is what you get, as in v1: a number is two machine gunners, two anti-tank, then riflemen (v1 default settings, no MANPADS). A troop template with exactly that composition lends its settings (`dropOrder`). `preLoadTransport(unitName, number, false)`, or `preLoadTransport(unitName, { "Hummer" })`, puts vehicles aboard without any zone, added to those already there; unlike v1, leaving the third argument out loads troops.

`ctld.loadTransport(unitName, vehicleTypes)` loads troops (the first template enabled for the side), then vehicles. For each, what stands nearby is taken first, else it is created from the pickup zone the aircraft stands in. `vehicleTypes` is an optional list of DCS types; without it, any loadable vehicle standing nearby first, then the first types of the aircraft's list. Nearby vehicles are those the F10 load menu would offer, Mission Editor ones included. Only the types of `loadableVehiclesRED`/`BLUE`, within `maxWholeVehiclesOnboard`: what cannot be loaded is skipped and logged.

`ctld.unloadTransport(unitName, vehicleTypes)` unloads the troops, then the vehicles: all of them, or one per type listed in `vehicleTypes`. In a pickup zone they go back to the base; elsewhere they are set down, vehicles only when the aircraft is on the ground. `ctld.unloadInProximityToEnemy` (AI only) unloads the troops, or the vehicles when no troops are aboard. Vehicles carried by DCS cargo are left to DCS.

**Example — spawn troops from a `DO SCRIPT`:**

```lua
ctld.spawnGroupAtTrigger(coalition.side.BLUE, 6, "LZ_NORTH", 1000)
```

## Pickup, waypoint and extract zones

| v1 function | Delegates to |
|---|---|
| `ctld.activatePickupZone(zoneName)` | `CTLDZoneManager:setTroopZoneActive(name, true)` |
| `ctld.deactivatePickupZone(zoneName)` | `CTLDZoneManager:setTroopZoneActive(name, false)` |
| `ctld.changeRemainingGroupsForPickupZone(zoneName, amount)` | `CTLDZoneManager:changeRemainingGroups()` |
| `ctld.activateWaypointZone(zoneName)` | `CTLDZoneManager:activateWaypointZone()` |
| `ctld.deactivateWaypointZone(zoneName)` | `CTLDZoneManager:deactivateWaypointZone()` |
| `ctld.createExtractZone(zone, flagNumber, smoke)` | `CTLDZoneManager:createExtractZone()` |
| `ctld.removeExtractZone(zone, flagNumber)` | `CTLDZoneManager:removeExtractZone()` |
| `ctld.countDroppedGroupsInZone(zone, blueFlag, redFlag)` | `CTLDTroopManager:startGroupCountWatcher()` |
| `ctld.countDroppedUnitsInZone(zone, blueFlag, redFlag)` | `CTLDTroopManager:startUnitCountWatcher()` |

Every `zoneName` above is the zone's **exact, full Mission Editor name** — copy it as-is, not a
shortened form.

**Example — activate a pickup zone at mission start:**

```lua
ctld.activatePickupZone("TRZ_ALPHA_B_0_nil_0")
```

See [Zone setup](zones.md) for how these zones are defined in the Mission Editor.

## Crates

| v1 function | Delegates to |
|---|---|
| `ctld.spawnCrateAtZone(side, weight, zone)` | `CTLDCrateManager:spawnCrateAtZone()` |
| `ctld.spawnCrateAtPoint(side, weight, point, hdg)` | `CTLDCrateManager:spawnCrateAtPoint()` |
| `ctld.cratesInZone(zone, flagNumber)` | `CTLDCrateManager:startCrateCountWatcher()` |

**Example — spawn a crate at a trigger zone:**

```lua
ctld.spawnCrateAtZone(coalition.side.BLUE, 800, "FARP_BRAVO")
```

The `weight` argument selects which crate is spawned. See the
[Crate catalogue](crates-catalogue.md) for the available crate definitions.

## Radio beacon

| v1 function | Delegates to |
|---|---|
| `ctld.createRadioBeaconAtZone(zone, coalition, batteryLife, name)` | `CTLDBeaconManager:createAtZone()` |

## JTAC

| v1 function | Delegates to |
|---|---|
| `ctld.JTACAutoLase(jtacGroupName, laserCode, smoke, lock, colour, radio)` | `CTLDJTACManager:autoLase()` |
| `ctld.JTACStart(jtacGroupName, laserCode, smoke, lock, colour, radio)` | `CTLDJTACManager:startLase()` |
| `ctld.JTACAutoLaseStop(jtacGroupName)` | `CTLDJTACManager:stopAutoLase()` |

**Example — auto-lase an enemy armour group, then stop:**

```lua
ctld.JTACAutoLase("ENEMY_ARMOUR_1", 1688, true)
-- ... when the strike is complete:
ctld.JTACAutoLaseStop("ENEMY_ARMOUR_1")
```

## Callbacks

In v1, external scripts registered a callback with `ctld.addCallback(fn)` to react to CTLD
events. **This function is not provided in v2**: calling it registers nothing and writes a warning to the log, so the script goes on. Subscribe
to the v2 event dispatcher instead:

```lua
EventDispatcher.getInstance():subscribe("OnCrateSpawned", function(event)
    -- react to the event
end)
```

Available events include `OnCrateSpawned`, `OnCrateLoaded`, `OnCrateUnloaded`,
`OnCrateUnpacked`, `OnVehiclePacked`, `OnTroopsBoarded`, `OnTroopsDeployed`,
`OnTroopsExtracted`, `OnJTACSpawned`, `OnLaseStart`, `OnLaseStop`, `OnBeaconDropped` and
`OnFOBDeployed`. The [Migration v1 → v2](../developer/migration-v1-v2.md) guide lists the
full event catalogue and the callback-to-event mapping.

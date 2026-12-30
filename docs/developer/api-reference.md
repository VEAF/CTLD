# API reference

The **public** surface of every CTLD manager — the methods mission scripts and external
integrations are expected to call. Internal helpers (prefixed `_`) are not stable API and are
omitted; menu-building and DCS event-handler methods are internal plumbing and are likewise not
listed here.

All managers are **singletons**. Always obtain the instance via `Manager.getInstance()` before
calling an instance method:

```lua
local troops = CTLDTroopManager.getInstance()
troops:spawnGroupAtTrigger("blue", 4, "pickzone1", 100)
```

Configuration is read-only and accessed via `ctld.gs("paramName")` — never `config:getSetting()`.
See [Architecture](architecture.md) for the singleton idiom and [Migration v1 → v2](migration-v1-v2.md)
for the legacy wrapper principle.

## Contents

- [EventDispatcher](#eventdispatcher)
- [CTLDTroopManager](#ctldtroopmanager)
- [CTLDZoneManager](#ctldzonemanager)
- [CTLDCrateManager](#ctldcratemanager)
- [CTLDVehicleSpawner](#ctldvehiclespawner)
- [CTLDFOBManager](#ctldfobmanager)
- [CTLDBeaconManager](#ctldbeaconmanager)
- [CTLDJTACManager](#ctldjtacmanager)
- [CTLDReconManager](#ctldreconmanager)
- [CTLDSceneManager](#ctldscenemanager)
- [CTLDCrateAssemblyManager](#ctldcrateassemblymanager)
- [mineFieldScene](#minefieldscene)
- [Legacy wrappers (ctld.*)](#legacy-wrappers-ctld)

## EventDispatcher

*Internal publish/subscribe bus used by all managers. External scripts may subscribe to any CTLD
event.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → EventDispatcher` | Returns the singleton. |
| `subscribe` | `(eventName, callback)` | Register a handler for the named event. Multiple handlers per event are supported. |
| `unsubscribe` | `(eventName, callback)` | Remove a specific handler. |
| `unsubscribeAll` | `(eventName)` | Remove all handlers for one event. |
| `publish` | `(eventName, payload)` | Fire all handlers for `eventName` with `payload`. Errors in handlers are logged and swallowed. *(Used internally by managers — external callers should not publish CTLD events.)* |

```lua
EventDispatcher.getInstance():subscribe("OnTroopsDeployed", function(evt)
    -- evt.groupName, evt.deployedBy, evt.position, evt.trigger
    trigger.action.outText("Troops at " .. tostring(evt.position), 10)
end)
```

Full event catalogue: [Events](events.md).

## CTLDTroopManager

*Manages infantry boarding, deployment, field extraction, and AI troop scripting.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDTroopManager` | Returns the singleton. |
| `spawnGroupAtTrigger` | `(side, number, triggerName, radius)` | Spawn an extractable infantry group at a trigger zone. `side`: `"blue"` / `"red"` or `coalition.side.BLUE` / `RED` (same for the other spawn functions). Returns the group name. |
| `spawnGroupAtPoint` | `(side, number, point, radius)` | Spawn an extractable group at an arbitrary DCS point `{x,y,z}`. |
| `setTroopSkill` | `(skill) → boolean` | Change the AI skill of the troop groups that appear after the call: `"Average"`, `"Good"`, `"High"`, `"Excellent"` or `"Random"` (DCS draws a level for each soldier). Groups already in the field keep theirs, also when extracted and dropped again. Returns `true` (INFO log line); an unknown value returns `false` with a WARN line and changes nothing. One level for both coalitions; lasts until the mission restarts, which starts again from the `troopSkill` setting. |
| `preLoadTransport` | `(unitName, number, troops)` | Pre-load a transport with no zone: troops (`number` = count or composition), or vehicles created aboard when `troops` is `false` or `number` lists DCS vehicle types. |
| `loadTransport` | `(unitName, vehicleTypes)` | Load a landed transport with troops and vehicles: what stands nearby first, else from its pickup zone. `vehicleTypes` (optional): DCS types to load. |
| `unloadTransport` | `(unitName, vehicleTypes)` | Unload a transport: troops, then vehicles (all, or one per listed type). In a pickup zone they go back to the base. |
| `unloadInProximityToEnemy` | `(unitName, distance)` | Continuous trigger: auto-unload AI troops if an enemy is within `distance` metres. |
| `createLoadableGroup` | `(config)` | Add a new troop template at runtime. `config` has the same fields as `loadableGroups` entries. Returns the template name. |
| `editLoadableGroup` | `(name, config)` | Replace fields in an existing template (merge). |
| `removeLoadableGroup` | `(name)` | Remove a template entirely. |
| `disableLoadableGroup` | `(name)` | Hide a template from F10 menus (still registered). |
| `enableLoadableGroup` | `(name)` | Re-show a disabled template. |
| `startGroupCountWatcher` | `(zoneName, blueFlag, redFlag)` | Continuous trigger: write the count of deployed groups inside `zoneName` into `blueFlag` / `redFlag`. |
| `startUnitCountWatcher` | `(zoneName, blueFlag, redFlag)` | Same, counting individual soldiers. |
| `getInTransit` | `(unitName)` | Return the `CTLDTroopGroup` currently loaded on `unitName`, or `nil`. |
| `hasTroops` | `(unitName)` | Return `true` if `unitName` is currently carrying troops. |
| `getWeight` | `(unitName)` | Return the total weight (kg) of troops loaded on `unitName`. |

## CTLDZoneManager

*Manages all zone types: TRZ pickup/extract, AIZ, WPZ, LGZ logistic zones.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDZoneManager` | Returns the singleton. |
| `setTroopZoneActive` | `(zoneName, active)` | Activate (`true`) or deactivate (`false`) a TRZ pickup zone. Fires `OnLogisticZoneUpdated`. |
| `changeRemainingGroups` | `(zoneName, amount)` | Add or subtract from a TRZ zone's remaining group count. `amount` may be negative. |
| `activateWaypointZone` | `(zoneName)` | Enable a WPZ so newly deployed troops march toward it. |
| `deactivateWaypointZone` | `(zoneName)` | Disable a WPZ. |
| `createExtractZone` | `(zoneName, flagNumber, smoke)` | Register a DCS trigger zone as an extract zone. `smoke`: `0`=Green … `4`=Blue, `-1`=none. Fires `OnTroopZoneUpdated`. |
| `removeExtractZone` | `(zoneName, flagNumber)` | Unregister an extract zone. Fires `OnTroopZoneUpdated`. |
| `createTroopZoneAtObject` | `(objectName, trzName)` | Add a pickup-capable TRZ zone on any named DCS object (trigger zone, unit, static, group, or airbase/FARP). `trzName` is a full `TRZ_<name>_<coal>_<stock>_<flag>_<target>` name. Anchors to `objectName` when it can move; remove with `removeExtractZone`. The same object name matched against this same convention is also recognized automatically if it starts with `TRZ_` — see [TRZ on a dynamic object](subsystems/zones.md#trz-on-a-dynamic-object-static-unit-or-group). Fires `OnTroopZoneUpdated`. |
| `parseTRZ` | `(name) → table \| nil, string` | Parse a `TRZ_…` name into `{zoneName, coalition, pickMaxStock, objectiveFlag, objectiveTarget}`, or `nil` + a reason. |
| `activateLogisticZone` | `(name)` | Re-enable a suspended LGZ. Fires `OnLogisticZoneUpdated`. |
| `deactivateLogisticZone` | `(name)` | Suspend a LGZ — players inside can no longer spawn crates. Fires `OnLogisticZoneUpdated`. |
| `registerFOBAsLogistic` | `(fobName, point, radius, coalitionId)` | Register a FOB as a logistic zone (called automatically by `CTLDFOBManager` on FOB build). Refuses (`WARN`) on a name collision. |
| `unregisterLogistic` | `(name)` | Remove a logistic zone by name (called automatically on FOB destruction). |
| `registerFOBAsTroopZone` | `(fobName, point, radius, coalitionId)` | Register an unlimited-stock troop pickup zone. Called automatically on FOB build (gated by `troopPickupAtFOB`) and, via `registerFARPTroopPickupFromScene`, on FARP build (gated by `troopPickupAtFARP`). Refuses (`WARN`) on a name collision. |
| `unregisterTroopZone` | `(name)` | Remove a troop zone by name (called automatically on FOB/FARP destruction). |
| `registerFARPTroopPickupFromScene` | `(ctx)` | Register a built FARP as a troop pickup zone from a scene's final step (`ctx.scene._spawnedObjs[1]` is the FARP's Heliports-category static). Watches the resulting `Airbase` via `CTLDStaticWatcher` and calls `unregisterTroopZone` once DCS considers it destroyed — no bespoke FARP manager needed. |
| `getTroopZone` | `(zoneName)` | Return the `CTLDTroopZone` for `zoneName`, or `nil`. |
| `getTroopZonesForCoalition` | `(coalition)` | Return all troop zones for a coalition. |
| `getTroopZoneAtPoint` | `(point, coalition)` | Return the troop zone containing `point`, or `nil`. |
| `getTroopZoneForUnit` | `(unitName)` | Return the troop zone the unit currently stands in, or `nil`. |
| `isUnitInZone` | `(unitName, zoneType)` | Return `true` if `unitName` is inside a zone of the given type. |
| `getLogisticZone` | `(name)` | Return the `CTLDLogisticZone` for `name`, or `nil`. |
| `getLogisticZonesForCoalition` | `(coalition)` | Return all logistic zones for a coalition. |
| `getLogisticZoneAtPoint` | `(point, coalition)` | Return the logistic zone containing `point`, or `nil`. |

## CTLDCrateManager

*Manages the full crate lifecycle: spawn, hover-load, drop, unpack, assembly, Pack Equipt.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDCrateManager` | Returns the singleton. |
| `spawnCrateAtZone` | `(side, weight, zone)` | Spawn a crate at a named trigger zone. `side`: `"blue"` / `"red"`. `weight` must match a `spawnableCrates` entry. |
| `spawnCrateAtPoint` | `(side, weight, point, hdg)` | Spawn a crate at an arbitrary DCS point. `hdg` (optional): heading in radians. |
| `getCrateByName` | `(crateName)` | Return the `CTLDCrate` instance for a DCS static name, or `nil`. |
| `getCratesInRange` | `(position, radius)` | Return all `CTLDCrate` instances within `radius` metres of `position`. |
| `getLoadedCrateWeight` | `(unitName)` | Return the total weight (kg) of crates loaded on `unitName`. |
| `startCrateCountWatcher` | `(zoneName, flagNumber)` | Continuous trigger: update `flagNumber` with the count of CTLD crates inside `zoneName` every 5 s. |
| `findDescriptorByWeight` | `(weight)` | Return the crate descriptor for a given weight key, or `nil`. |
| `findDescriptorByUnitType` | `(typeName)` | Return the first descriptor whose `unit` field matches `typeName`. |
| `findDescriptorByTypeName` | `(typeName)` | Return the descriptor whose spawned DCS `type` matches `typeName`, or `nil`. |
| `getJTACDescriptors` | `(coalitionId)` | Return all single-crate descriptors with `isJTAC = true` for the given coalition. |

## CTLDVehicleSpawner

*Manages whole-vehicle transport: request, load, unload, parachute, pack.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDVehicleSpawner` | Returns the singleton. |
| `findPackableVehicles` | `(transport)` | Return the list of `CTLDVehicle` objects in the WAITING state near `transport`. |
| `packVehicle` | `(transportUnitName, packableUnitName, playerObj)` | Create the crates near the transport, then destroy the waiting vehicle; a DCS refusal keeps the vehicle. Fires `OnVehiclePacked`. |
| `findLoadableVehicles` | `(transport)` | Return vehicle types eligible for boarding onto `transport` at its current position. |
| `findLoadedVehicles` | `(transport)` | Return the `CTLDVehicle` objects currently loaded on `transport`. |
| `getLoadedVehicleWeight` | `(transportUnitName)` | Return the total weight (kg) of vehicles loaded on the transport. |
| `scanMMVehicles` | `()` | Re-scan coalition ground groups for mission-editor-placed vehicles (called at init; safe to re-call). |

## CTLDFOBManager

*Manages FOB construction and lifecycle (creation, logistic zone, destruction threshold).*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDFOBManager` | Returns the singleton. |
| `getFOBsForCoalition` | `(coalitionId)` | Return an array of active FOB data tables for the given coalition. |
| `isInFOBTroopZone` | `(point, coalitionId)` | Return `true` if `point` falls inside any active FOB troop-pickup radius. |
| `checkSpatialGuards` | `(position, coalitionId)` | Return `true` if `position` passes all distance guards for a new FOB (minimum distance from existing zones). |

## CTLDBeaconManager

*Manages radio beacons: VHF/UHF/FM broadcast, battery timer.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDBeaconManager` | Returns the singleton. |
| `createAtPoint` | `(point, coalitionId, countryId, opts) → CTLDBeacon\|nil, reason` | Spawn a beacon at an arbitrary point, with **no transport and no player**. `opts`: `{ name, batteryMinutes (-1 = never expires), isFOB, frequencies }`. The returned beacon's `vhf` / `uhf` / `fm` fields (Hz) are the caller's answer — `beacon:freqText()` formats them. Announces nothing and publishes no event; `enabledRadioBeaconDrop` does not apply (it gates the pilot's menu action). Returns `nil` plus a reason string when the frequency request is refused or the spawn fails. |
| `removeBeacon` | `(name) → boolean` | Remove a beacon by display name or internal key. Silent, like `createAtPoint`. |
| `createAtZone` | `(zoneName, coalitionStr, batteryLife, name)` | Spawn a beacon at a named trigger zone. `coalitionStr`: `"blue"` / `"red"` or `coalition.side.BLUE` / `RED`. `batteryLife`: minutes. `name` (optional): label shown in the F10 list. Announces to the coalition and publishes `OnBeaconDropped`. |
| `getBeaconsForCoalition` | `(coalitionId)` | Return an array of active beacon data tables for a coalition. |
| `getBeacon` | `(beaconName)` | Return the beacon data table by internal name, or `nil`. |

```lua
-- A scripted FARP places its own beacon and shows pilots the three frequencies.
local mgr    = CTLDBeaconManager.getInstance()
local beacon = mgr:createAtPoint({ x = 12000, y = 0, z = -4500 },
                                 coalition.side.BLUE, country.id.USA,
                                 { name = "FARP Alpha NDB", batteryMinutes = -1 })
trigger.action.outTextForCoalition(coalition.side.BLUE,
    "FARP Alpha NDB: " .. beacon:freqText(), 20)

-- …and removes it when the FARP dies.
mgr:removeBeacon("FARP Alpha NDB")
```

### Requesting specific frequencies { #beacon-requested-frequencies }

`createAtPoint` draws each of the three frequencies at random from the pool. When the mission
**briefs** a frequency — an FM channel given to a helicopter crew, a NDB printed on a kneeboard —
pass `opts.frequencies` instead. Any subset of the three bands may be named; the bands left out keep
drawing at random.

```lua
local beacon, reason = mgr:createAtPoint(point, coalition.side.BLUE, country.id.USA, {
    name        = "FARP Alpha NDB",
    frequencies = { vhfKHz = 250, fmMHz = 40.5 },   -- UHF stays random
})
if not beacon then
    ctld.utils.log("WARN", "no beacon: %s", reason)
end
```

**The unit is in the key name** — `vhfKHz`, `uhfMHz`, `fmMHz`. That is the unit a mission maker reads
a beacon frequency in (and the one `freqText()` prints), while the module stores Hz. Each band's
range is narrow enough that a value given in the wrong unit cannot land inside another band, so it is
refused rather than accepted as something else:

| Key | Unit | Range | Step |
| --- | --- | --- | --- |
| `vhfKHz` | kHz | 200 – 1250 | 10 kHz below 850, 50 kHz above |
| `uhfMHz` | MHz | 220 – 398.5 | 0.5 MHz |
| `fmMHz` | MHz | 30 – 75.9 | 0.1 MHz |

A request that cannot be granted **refuses the whole call**: `createAtPoint` returns `nil` and a
reason, spawns nothing and consumes no frequency. It never substitutes another frequency — a beacon
answering on something other than the briefed frequency is invisible to the mission maker and
inaudible to the pilot who tuned the briefed one. Four refusals:

| Refused | Example | Why |
| --- | --- | --- |
| Unknown key | `{ vhf = 250 }` | The unit is missing from the key. Accepting it would hand back a random frequency for a typo — the failure this option exists to remove. |
| Outside the band | `{ vhfKHz = 250000 }` | What a unit mistake looks like (Hz where kHz was asked for, and so on). |
| Not in the pool | `{ vhfKHz = 205 }`, `{ vhfKHz = 440 }` | Off the band's step, or one of the real-world NDB frequencies the VHF pool withholds because a map beacon already occupies it. |
| Already used | a frequency a live beacon holds | The collision the pool exists to prevent. |

## CTLDJTACManager

*Manages JTAC auto-lase, spot corrections, orbit, smoke, 9-line, multi-JTAC deconfliction.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDJTACManager` | Returns the singleton. |
| `autoLase` | `(groupName, laserCode, smoke, lock, colour, radio, orbitParams)` | Activate auto-lase for a pre-placed ME JTAC group. All params after `groupName` are optional. `laserCode`: 1111–1788; an imposed code is reserved (never handed out automatically; a JTAC holding it automatically is re-coded). `smoke`: `true` / `false`. `lock`: `"vehicle"` / `"troop"` / `"all"`. `colour`: 0–4. `radio`: `{freq, mod, name}` SRS table, kept as given (nil = FM frequency derived from the code). |
| `startLase` | `(groupName, laserCode, smoke, lock, colour, radio, orbitParams)` | Same as `autoLase` (v2 preferred name). |
| `stopAutoLase` | `(groupName)` | Stop auto-lase and deregister the JTAC. |
| `getJTACByName` | `(groupName)` | Return the `CTLDJTAC` instance for a group name, or `nil`. |
| `killJTAC` | `(groupName, killer)` | Force-destroy a JTAC unit and clean up all state. |
| `resumeJTAC` | `(groupName)` | Resume a JTAC after its vehicle was unloaded (in transit → idle) and restart its lasing. It does not leave standby: only the F10 "Standby Mode" toggle does. |
| `requestSmoke` | `(groupName)` | Fire smoke on the JTAC's current target (if lasing). |
| `registerMMJTAC` | `(group)` | Manually register an ME group as a JTAC (called automatically at init). |

## CTLDReconManager

*Manages the RECON scan layer: LOS detection, F10 map markers, auto-refresh.*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDReconManager` | Returns the singleton. |
| `scan` | `(playerUnit, player)` | Trigger an immediate scan for `playerUnit`. Adds detected enemies to the player's RECON layer. |
| `stopScan` | `(playerUnit, player)` | Stop auto-refresh for `player` and clear their RECON markers. |
| `enableAutoRefresh` | `(playerUnit, player)` | Start periodic re-scan for `player` (interval: `reconRefreshInterval`). |
| `disableAutoRefresh` | `(playerUnit, player)` | Stop periodic re-scan. |
| `toggleLayer` | `(player, playerUnit, layerId)` | Show or hide a named RECON layer on the F10 map. |
| `getActiveScan` | `(player)` | Return the current scan state table for `player`, or `nil`. |
| `getPlayerLayers` | `(player)` | Return the map layer table for `player`. |

## CTLDSceneManager

*Executes time-sequenced deployments of DCS statics and groups (FARPs, FOB, minefield…).*

| Method | Signature | Description |
| --- | --- | --- |
| `getInstance` | `() → CTLDSceneManager` | Returns the singleton. |
| `registerSceneModel` | `(model)` | Register a scene model table. `model.name` must be unique. Call this from your mission script after CTLD loads. |
| `playScene` | `(unit, modelName, params, onComplete)` | Execute a scene relative to `unit`'s current position and heading. `params` (optional): extra data passed to step `func` callbacks via `ctx.scene._params`. `onComplete` (optional): callback `function()` fired after the last step. |
| `playSceneAtPos` | `(modelName, pos, coalitionId, countryId, params)` | Execute a scene at an arbitrary DCS point. |
| `getModel` | `(name)` | Return the registered model table for `name`, or `nil`. |
| `getScene` | `(name)` | Return the active `CTLDScene` instance for `name`, or `nil`. |
| `isSceneEnabled` | `(name)` | Return `true` if the scene model `name` is registered and not disabled. |
| `findNearbyRepackableScenes` | `(pos, radius)` | Return an array of active `CTLDScene` objects within `radius` metres of `pos` that expose an `onRepack` hook. |
| `captureRepackData` | `(scene)` | Call the model's `onRepack` hook and return `repackData` (may carry `.warehouseSnapshot`). Changes nothing. |
| `destroyScene` | `(scene)` | Destroy all spawned objects of the scene and remove it from the active set. |
| `packScene` | `(scene)` | `captureRepackData` then `destroyScene`. Returns `repackData`. The FARP pack command creates its crates between the two (ADR 0028). |

**Scene model fields:**

```lua
local myScene = {
    name          = "My FARP",         -- unique name, also used as crate `unit` field
    fobCompatible = false,             -- set true to allow as a FOB scene
    onRepack      = function(scene, repackData) ... end,  -- optional: enables Pack Equipt
    steps = {
        -- Polar step: fixed offset from the helicopter
        { objectsDescDbKey = "FARP_Tent",
          polar = { distance = 80, angle = 10 },
          relativeHeadingInDegrees = 90,
          relativeAltitudeInMeters = 0,
          delayAfterPreviousStep   = 2 },

        -- Func-only step: no spawn, just a callback
        { delayAfterPreviousStep = 0,
          func = function(ctx) trigger.action.outText("Done", 5) end },
    }
}
CTLDSceneManager.getInstance():registerSceneModel(myScene)
```

## CTLDCrateAssemblyManager

*Manages multi-part AA system assembly, rearm, and repair from crate descriptors.*

| Method / Field | Signature | Description |
| --- | --- | --- |
| `TEMPLATES` | table | The AA systems in use. It is built at `ctld.initialize()` from the catalogue key `aaSystemTemplates`, so an override made before is lost without a message: add or change a system in that key (or with ctld-tools), see [AA systems](subsystems/aa.md). |
| `getInstance` | `() → CTLDCrateAssemblyManager` | Returns the singleton. |
| `getTemplateByName` | `(name)` | Return the template table for `name`, or `nil`. |
| `getTemplateForUnit` | `(unitName, repairFor, weight)` | Return the template that contains `unitName` as a component, or that `repairFor` / the crate `weight` designates, and whether it is a repair; `nil` if none. |
| `spawnSystemAt` | `(templateName, point, coa, countryId, axis)` | Spawn a complete AA system without crates (scripted pre-placed systems). `point` is the position of a transport, not of the site: the centre is at least 100 m ahead of it along `axis` (radians from map north; north when omitted). Returns `true`, or `false` (unknown or inactive template, system limit, spawn refused). |
| `countComplete` | `(coalitionId)` | Return the number of complete AA systems currently active for a coalition. |
| `getAllowedCount` | `(coalitionId)` | Return the configured AA system limit for a coalition (`AASystemLimitBLUE` / `AASystemLimitRED`). |

## mineFieldScene

*Module (not a singleton) — call functions directly. Lays and clears landmine grids.*

| Function | Signature | Description |
| --- | --- | --- |
| `setLandMine` | `(unitObj, distFromUnit, nbCols, nbPerCol, colSpacing, rowSpacing) → bool, result` | Deploy a quincunx landmine grid in front of `unitObj`. All distances in metres. Returns `true, {mines}` on success, `false, errorString` on failure. |
| `setLandMineAuto` | `(unitObj, distFromUnit, widthM, lengthM, nbMines) → bool, result` | Parametric variant: compute the grid layout automatically from the area dimensions and mine count, then delegate to `setLandMine`. |
| `clearSet` | `(idx)` | Destroy all mines in set `idx` (index into `mineFieldScene._sets`) and erase its F10 marker. |

```lua
-- Deploy ~40 mines in a 50 m wide x 80 m long field starting 30 m ahead
local ok, result = mineFieldScene.setLandMineAuto(
    Unit.getByName("my_helo"), 30, 50, 80, 40)
if not ok then env.error("Minefield error: " .. result) end

-- Clear the first set later
mineFieldScene.clearSet(1)
```

## Legacy wrappers (ctld.*)

The 22 v1 global functions are preserved in `src/legacy/legacy_api.lua` as thin wrappers, so
existing missions continue to work unchanged. Each wrapper logs a deprecation warning and forwards
to the corresponding v2 manager. See [Migration v1 → v2](migration-v1-v2.md) for the full guide.

| v1 call | v2 equivalent |
| --- | --- |
| `ctld.spawnGroupAtTrigger(side, n, zone, r)` | `CTLDTroopManager.getInstance():spawnGroupAtTrigger(side, n, zone, r)` |
| `ctld.spawnGroupAtPoint(side, n, pt, r)` | `CTLDTroopManager.getInstance():spawnGroupAtPoint(side, n, pt, r)` |
| `ctld.preLoadTransport(unit, n, troops)` | `CTLDTroopManager.getInstance():preLoadTransport(unit, n, troops)` |
| `ctld.loadTransport(unit, vehicleTypes)` | `CTLDTroopManager.getInstance():loadTransport(unit, vehicleTypes)` |
| `ctld.unloadTransport(unit, vehicleTypes)` | `CTLDTroopManager.getInstance():unloadTransport(unit, vehicleTypes)` |
| `ctld.unloadInProximityToEnemy(unit, dist)` | `CTLDTroopManager.getInstance():unloadInProximityToEnemy(unit, dist)` |
| `ctld.activatePickupZone(zone)` | `CTLDZoneManager.getInstance():setTroopZoneActive(zone, true)` |
| `ctld.deactivatePickupZone(zone)` | `CTLDZoneManager.getInstance():setTroopZoneActive(zone, false)` |
| `ctld.changeRemainingGroupsForPickupZone(z, n)` | `CTLDZoneManager.getInstance():changeRemainingGroups(z, n)` |
| `ctld.activateWaypointZone(zone)` | `CTLDZoneManager.getInstance():activateWaypointZone(zone)` |
| `ctld.deactivateWaypointZone(zone)` | `CTLDZoneManager.getInstance():deactivateWaypointZone(zone)` |
| `ctld.createExtractZone(zone, flag, smoke)` | `CTLDZoneManager.getInstance():createExtractZone(zone, flag, smoke)` |
| `ctld.removeExtractZone(zone, flag)` | `CTLDZoneManager.getInstance():removeExtractZone(zone, flag)` |
| `ctld.countDroppedGroupsInZone(zone, bf, rf)` | `CTLDTroopManager.getInstance():startGroupCountWatcher(zone, bf, rf)` |
| `ctld.countDroppedUnitsInZone(zone, bf, rf)` | `CTLDTroopManager.getInstance():startUnitCountWatcher(zone, bf, rf)` |
| `ctld.cratesInZone(zone, flag)` | `CTLDCrateManager.getInstance():startCrateCountWatcher(zone, flag)` |
| `ctld.spawnCrateAtZone(side, w, zone)` | `CTLDCrateManager.getInstance():spawnCrateAtZone(side, w, zone)` |
| `ctld.spawnCrateAtPoint(side, w, pt, hdg)` | `CTLDCrateManager.getInstance():spawnCrateAtPoint(side, w, pt, hdg)` |
| `ctld.createRadioBeaconAtZone(zone, side, life, name)` | `CTLDBeaconManager.getInstance():createAtZone(zone, side, life, name)` |
| `ctld.JTACAutoLase(group, code, smoke, lock, col, radio)` | `CTLDJTACManager.getInstance():autoLase(group, code, smoke, lock, col, radio)` |
| `ctld.JTACStart(group, code, smoke, lock, col, radio)` | `CTLDJTACManager.getInstance():startLase(group, code, smoke, lock, col, radio)` |
| `ctld.JTACAutoLaseStop(group)` | `CTLDJTACManager.getInstance():stopAutoLase(group)` |

> `ctld.addCallback()` is **not** wrapped. Use `EventDispatcher.getInstance():subscribe(eventName, handler)`
> instead — see [Events](events.md).

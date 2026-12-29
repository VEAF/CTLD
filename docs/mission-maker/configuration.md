# Configuration

CTLD ships with sensible defaults for every parameter. You never edit the source files:
all customisation lives in a single file, **`CTLD_userConfig.lua`**, which your mission
loads with a `DO SCRIPT FILE` trigger.

That file carries a **complete configuration snapshot** — the whole of CTLD's configuration, not a
list of changes — and it **fully replaces** the built-in defaults. So you always start from the
current defaults and adjust from there, which is exactly what `ctld-tools` does for you.

!!! tip "Recommended: use the `ctld-tools` app"
    Rather than hand-writing the snapshot, the recommended flow is the **`ctld-tools`** app:
    double-click it, edit CTLD's complete configuration in your browser through forms, and inject it
    into your mission. It starts from the current defaults, validates your changes against the real
    catalogue and the DCS type list, and catches mistakes before DCS. `ctld-tools.exe` is attached to
    each GitHub Release (no Python needed) — see
    [Configuring CTLD with `ctld-tools`](ctld-tools.md). Hand-writing the snapshot stays fully
    supported for power users, and this page documents every setting it contains.

This page covers the **global settings** and the **per-aircraft capabilities**
(`capabilitiesByType`). Zone lists, crate definitions, FOB scenes, the minefield and
translations each have their own page — see [Where the rest is configured](#where-the-rest-is-configured).

## How configuration works

At startup CTLD parses **one** configuration document: `ctld.configUser` if your mission provides
one, otherwise the defaults embedded in `CTLD.lua`. The two are never merged. A `ctld.configUser`
that fails to parse is a hard error rather than a silent fallback — one more reason to produce it
with `ctld-tools`, which validates before export.

Throughout the running mission, every parameter is read through a single accessor:

```lua
ctld.gs("parameterName")   -- the only authorised read form
```

### Load order in the Mission Editor

`CTLD.lua` auto-starts with factory defaults when loaded — no config file required. If you
want to customise, add `CTLD_userConfig.lua` as the **first** trigger, before `CTLD.lua`:

| Order | Action | File | Required? |
|---|---|---|---|
| 1 | DO SCRIPT FILE | `CTLD_userConfig.lua` | Optional — only if customising |
| 2 | DO SCRIPT FILE | `CTLD.lua` | Always |

`CTLD_userConfig.lua` sets `ctld.configUser` in the global environment; `CTLD.lua` parses it
during init and auto-starts CTLD. `ctld-tools`' **Inject into mission…** writes exactly this
trigger, in this position, for you. (If you need to run extra setup between loading and
starting, set `ctld.dontInitialize = true` before `CTLD.lua` loads and call
`ctld.initialize()` yourself.)

### What the snapshot looks like

The snapshot is **YAML inside a Lua long string**, in the same format as CTLD's own
`src/CTLD_config.yaml`: a `configVersion` tag, then the `mm_facing` and `advanced` sections holding
every setting and every catalogue table. `mm_facing` groups what a Mission Maker normally touches,
`advanced` the rest; the engine merges the two, so the split is only there for readability. If you
hand-write a snapshot, copy the layout from `src/CTLD_config.yaml` (or export one from `ctld-tools`)
rather than inventing the placement.

```lua
-- CTLD_userConfig.lua — a COMPLETE configuration snapshot, not a list of overrides.
ctld = ctld or {}
ctld.configUser = [[
configVersion: "2.0.0"
mm_facing:
  numberOfTroops: 8
  maximumDistanceLogistic: 300
  slingLoad: true
  spawnableCrates:
    # ... every crate section ...
  # ... every other mm_facing setting and table ...
advanced:
  maximumDistancePackableUnitsSearch: 350
  # ... every advanced setting ...
]]
```

`configVersion` records the configuration version your snapshot was authored against. When you
upgrade CTLD, `ctld-tools` reads it and tells you what changed — settings added, settings no longer
used, defaults that moved — without ever merging anything behind your back.

!!! warning "What omission means"
    The two kinds of value behave differently, on purpose:

    - a **setting** (a single value — a boolean, a number, a string) you leave out falls back to
      CTLD's default, because the engine needs a value to compute with. Every setting resolved this
      way is named once in the startup report on screen, so a hand-written snapshot that drifted
      still runs and still tells you.
    - a **list** (a crate section, a troop group, a zone entry, a pilot name) you leave out is
      genuinely absent. That is how you remove one — and it is why nothing is merged.
      The one exception is a list CTLD added after your `configVersion` (the Fat Cow crates and
      loadouts arrived in `2.3.0`): you cannot have removed what did not exist yet, so CTLD uses its
      default list and names it in the same startup report. Opening the snapshot in `ctld-tools` adds it
      for good.

    `ctld-tools`' validation reports a missing setting as an error and refuses to inject, so a
    snapshot produced by the tool is always complete.

!!! note "Use a higher bracket level if needed"
    The snapshot sits between `[[` and `]]`. If your own text ever contains `]]`, switch to
    `[==[ ... ]==]`.

## Global settings

### System

| Parameter | Default | Description |
|---|---|---|
| `debug` | `false` | Verbose logging to `CTLD.log` (requires a non-sanitized DCS install) |
| `i18n_lang` | `"en"` | CTLD interface language: `en`, `fr`, `es` or `ko` |
| `ctldLogPath` | `""` | Override the log file path; empty = default DCS Saved Games folder |
| `debugScreenLog` | `false` | Also echo log messages to the DCS screen via `outText` |
| `debugScreenLogDuration` | `10` | How long (seconds) a log line stays on screen when `debugScreenLog` is on |
| `location_DMS` | `false` | Show coordinates as Degrees-Minutes-Seconds instead of Degrees-Decimal-Minutes |
| `disableAllSmoke` | `false` | Globally disable all smoke at pickup and drop-off zones |
| `smokeRefreshInterval` | `300` | How often (seconds) CTLD lights again the smoke of the troop zones that have one, and of the logistic zones when `logisticZoneSmokeColor` gives their coalition a colour (nothing with `disableAllSmoke`) |
| `groundAglThreshold` | `5.0` | Height (m) above the ground under which an aircraft DCS reports airborne, but nearly stopped (under 0.5 m/s), is treated as on the ground. Covers high-chassis aircraft at rest such as the CH-47 |
| `modTypes` | `{}` | Non-stock (mod) DCS type names your custom config uses (crates, troop roles, vehicles). Read by the ctld-tools validation so it does not flag them — see [Validating your config](asset-validation.md) |

### Crates & slingload

| Parameter | Default | Description |
|---|---|---|
| `enableCrates` | `true` | Master switch for crate spawning and unpacking |
| `enableAllCrates` | `true` | Show the "All crates" shortcut entries in the Request Equipment menus. Set `false` to keep only individual crate entries |
| `hiddenCrateSections` | `[]` | Crate catalogue sections left out of the pilots' Request Equipment menu, e.g. `[SAM mid range, SAM long range]`. Ticked in ctld-tools with **Hide on F10 menu** on each section. The crates of a hidden section stay valid everywhere else (unpacking, AA systems, scripts). A name that matches no section is ignored, with one line in `dcs.log` — see [Hiding a section](crates-catalogue.md#hiding-a-section) |
| `slingLoad` | `false` | Use DCS sling-load physics instead of the virtual hover system |
| `enableHoverSlingload` | `true` | Allow crate loading by hovering above it. If `false`, crates load only via the F10 menu (`loadCrateFromMenu`) |
| `hoverTime` | `10` | How long (seconds) a pilot must hold a hover above a crate, within `maxDistanceFromCrate` and between `minimumHoverHeight` and `maximumHoverHeight`, to hook it. Hover pickup only (`enableHoverSlingload`) |
| `maxDistanceFromCrate` | `5.5` | Horizontal distance (m) under which a hovering aircraft counts as above a crate for the hover pickup. Hover pickup only (`enableHoverSlingload`) |
| `loadCrateFromMenu` | `true` | Allow crate loading via the F10 menu (useful for fixed-wing that cannot hover) |
| `enableSmokeDrop` | `true` | Enable the "Drop Smoke" F10 entry |
| `smokeAutoResume` | `false` | Initial state of each player's smoke auto-resume, which the player can toggle in the F10 menu: when on, the smokes the player drops through CTLD are lit again every `smokeAutoResumeInterval` seconds |
| `smokeAutoResumeInterval` | `270` | With smoke auto-resume on, how long (seconds) after it was lit a smoke is lit again (a DCS smoke lasts about 5 minutes) |
| `crateSpacing` | `5` | Distance (m) between the crates of one request when they are placed around the aircraft (types with no crate spawn plan), and between the objects a scene lays in a row |
| `spawnableCratesModels` | `{...}` | The DCS static object used for crates, per way of carrying them: dynamic (aircraft using the DCS native cargo system, `slingLoad` off), sling (`slingLoad` on), load (otherwise); each gives its DCS type, shape and size (m, used to space crates set in a row) |
| `forbidUnpackInLogisticZone` | `false` | When `true`, an ordinary crate (a vehicle, an AA system) cannot be unpacked inside a friendly logistic zone (the pilot is told "You can't unpack that here!"), and a parachuted equipment crate that lands there is not unpacked by itself (the pilot who dropped it is told). FOB and FARP crates keep their own rules. Replaces the v1 `minimumDeployDistance` |
| `keepCargoOnGroundAbandon` | `false` | When `true`, the cargo of an aircraft whose slot is left on the ground is put down where it was instead of being destroyed. See [Cargo of an abandoned aircraft](crates-catalogue.md#abandoned-aircraft) |

### Distances (metres)

| Parameter | Default | Description |
|---|---|---|
| `maximumDistanceLogistic` | `200` | Max distance from a logistics zone to load or spawn a crate |
| `maxExtractDistance` | `125` | Max distance from the vehicle to troops for extraction |
| `maximumSearchDistance` | `4000` | Max distance within which a dropped group (troops, or a vehicle unloaded from a transport) looks for the nearest enemy to go for. `0` looks for none |
| `maximumMoveDistance` | `2000` | With no enemy in range, a dropped group walks to a random point within this distance of where it was dropped. With both this and `maximumSearchDistance` at `0`, a dropped group stays where it was dropped |
| `maximumDistancePackableUnitsSearch` | `200` | Max distance to search for packable vehicles |
| `spawnDistanceInCircle` | `10` | Radius (m) of the circle in which unloaded troops are set down, its centre that far beyond the aircraft's clearance distance. Also widens the circle of a scene's group laid out in a circle |
| `dynamicZoneRadius` | `200` | Radius (m) of every logistic zone declared by an `LGZ_` trigger zone; the trigger zone's own radius is not used |

#### A dropped group on the march

Some unit types never follow a route in DCS: the `2B11 mortar` cannot move, and a unit of the DCS `JTAC` type does not
follow one either. When CTLD sends a dropped group on a march — whatever its template's
[mission order](#the-mission-order-of-a-troop-template) sends it to — it takes them along ([ADR 0031](https://github.com/VEAF/CTLD/blob/develop/dev/adr/0031-immobile-units-are-carried-or-stand-in-during-a-march.md)):

- **the mortar is carried by its servant**: it leaves the field when the group sets off, still counts as a troop (a
  pilot who extracts the group on its way takes it aboard), and comes back beside its servant where the group arrives
  or stops (beside another soldier if the servant was killed);
- **a JTAC of the DCS `JTAC` type** (only in a template that sets it through `componentTypes`; CTLD's own JTAC is a
  rifleman and walks) walks as a rifleman under the same unit name, and gets its type back at the end of the march.

The march ends when a unit of the group is within 50 m of its destination, or when the group has not moved for 60 s (a
fight, a JTAC lasing a target, an obstacle); the group is then rebuilt where it stands. Limits:

- a route given by another script (not by CTLD) still leaves the mortar behind;
- a group stopped by a fight does not resume its march afterwards;
- a group with a DCS `JTAC` unit is recreated at departure and at arrival: a script holding one of its DCS objects
  must look it up again by name.

### Troops

| Parameter | Default | Description |
|---|---|---|
| `numberOfTroops` | `10` | Default / max troop group size per transport (overridden per aircraft by `maxTroopsOnboard`) |
| `troopSkill` | `Excellent` | AI skill of every troop unit CTLD spawns — unloaded, fast-roped, parachuted (virtual or animated), redeployed after an extraction, or spawned by a script: `Average`, `Good`, `High`, `Excellent`, or `Random` (DCS draws a level for each soldier). An unknown value gives `Excellent`. Vehicles, AA systems, JTAC drones and the Fat Cow keep their own levels. A mission script can change it during the mission for the groups to come with `CTLDTroopManager.getInstance():setTroopSkill("Good")` (groups already in the field keep theirs; a mission restart starts again from this setting — see the developer API reference). **Changed in this version:** troops used to get `High` (parachuted troops a random level per soldier); the default `Excellent` is CTLD v1's level |
| `enableFastRopeInsertion` | `true` | Allow fast-rope deployment |
| `fastRopeMaximumHeight` | `18.28` | Max height (m) for fast-rope insertion (≈ 60 ft) |
| `allowRandomAiTeamPickups` | `false` | Allow AI transports to randomly pick a troop template at pickup zones. When `false`, the AI always picks the first available template for its coalition |
| `nbLimitSpawnedTroops` | `{0, 0}` | Cumulative troop cap per coalition `{RED, BLUE}` — `0` = unlimited (Lua table) |
| `extractableGroups` | `[]` | Names of pre-placed Mission Editor groups that can be extracted at the F10 menu (list of strings) |
| `loadableGroups` | `{...}` | The troop templates pilots can load at a pickup zone, one entry per template: its name and its composition (riflemen, machine guns, anti-tank, AA, mortars, JTAC…) |

Instead of (or in addition to) listing a group in `extractableGroups`, you can simply name it
`EXTR_<name>` in the Mission Editor — no config entry needed. Both ways register the same group
only once if you happen to use both. A group must exist when the mission starts; one spawned or
activated later is not picked up.

#### The mission order of a troop template

Each troop template (an entry of `loadableGroups`) can say what its group does on its own once dropped, whatever the
way it reaches the ground: unloaded or fast-roped by a pilot, parachuted (virtual or animated), dropped by an AI
transport, or spawned by a script. A group a pilot extracts and drops again keeps its template's order.

| `dropOrder` | What the group does | With nothing that fits |
|---|---|---|
| `zoneThenEnemyThenWander` (default) | Marches to the centre of the [waypoint zone](zones.md#waypoint-zones-wpz) it lands in; outside any zone, to the nearest enemy ground group within `maximumSearchDistance`; with none in range, walks to a random point within `maximumMoveDistance` of where it was dropped | Stays where it was dropped when both distances are `0` |
| `zoneOnly` | Marches to the centre of the nearest waypoint zone of its side, even when it lands outside every zone; it ignores enemies on its way | Stays where it was dropped (no waypoint zone) |
| `enemyOnly` | Marches to the nearest enemy ground group within `maximumSearchDistance`, even when it lands in a waypoint zone | Stays where it was dropped (no enemy in range): no random walk |

The point CTLD checks against the waypoint zones depends on how the group reaches the ground: for a parachuted group,
it is where its first soldier lands (see [what a dropped group does by default](zones.md#what-a-dropped-group-does-by-default)).

A template without `dropOrder` gets the default, CTLD's behaviour before this setting existed. In ctld-tools, the
troop groups table has a **Mission order after landing** column: its list shows readable labels, and each value has a tooltip saying
what the group does. In a hand-written configuration:

```yaml
loadableGroups:
- name: Assault Squad
  inf: 6
  mg: 2
  dropOrder: enemyOnly
```

An unknown value is reported by ctld-tools, and CTLD logs a warning and applies the default. The names of the older
template task, `gotoNearestWPZ` and `AttackNearestEnemyOnLos`, are still read, as `zoneOnly` and `enemyOnly`.

### Infantry weight simulation

CTLD estimates each troop group's weight to check whether it fits inside a transport (see
`capabilitiesByType[type].maxTroopsOnboard` and vehicle weights). Every soldier weighs a
randomised 90–120 % of `SOLDIER_WEIGHT`, plus kit and role-specific gear.

| Parameter | Default | Description |
|---|---|---|
| `SOLDIER_WEIGHT` | `80` | Base body weight per soldier (kg) |
| `KIT_WEIGHT` | `20` | Helmet + backpack per soldier (kg) |
| `RIFLE_WEIGHT` | `5` | Standard rifleman kit (kg) |
| `MANPAD_WEIGHT` | `18` | AA soldier MANPAD tube (kg) |
| `RPG_WEIGHT` | `7.6` | AT soldier RPG + rocket (kg) |
| `MG_WEIGHT` | `10` | Machine-gunner weapon + 200-round belt (kg) |
| `MORTAR_WEIGHT` | `26` | Mortar crew tube + shells (kg) |
| `JTAC_WEIGHT` | `15` | JTAC laser + radio + binoculars (kg) |
| `CIV_WEIGHT` | `2` | Light personal items for the civilian role (kg) |

### FOB

| Parameter | Default | Description |
|---|---|---|
| `enabledFOBBuilding` | `true` | Allow FOB construction from crates |
| `troopPickupAtFOB` | `true` | Allow troop pickup at built FOBs |
| `troopPickupAtFARP` | `true` | Allow troop pickup at built FARPs |
| `fobMinDistanceFromZones` | `500` | Minimum distance (m) from any logistic zone at which a FOB may be deployed |
| `fobLogisticZoneRadius` | `150` | Radius (m) of the logistic zone created around a deployed FOB |
| `fobTroopPickupRadius` | `150` | Radius (m) within which troops may board at a FOB |
| `farpTroopPickupRadius` | `150` | Radius (m) within which troops may board at a FARP |
| `fobDestructionThreshold` | `0.5` | Fraction of scene objects destroyed before a FOB is considered lost (0.0–1.0) |
| `enableFARPRepack` | `true` | Allow players to pack a deployed FARP scene back into crates for redeployment |
| `fatCowEnabled` | `true` | Fat Cow: a CH-47 that opens a FARP stocked with what it carries — see [Fat Cow](fat-cow.md) for this and the other `fatCow*` settings |

!!! note
    The number of crates required to build a FOB is **not** a global setting — it comes from
    the FOB scene model (`cratesRequired`, default 3), collected within 750 m. See
    [Scenes & FOB](scenes-fob.md).

### Vehicles & packing

| Parameter | Default | Description |
|---|---|---|
| `enablePackingVehicles` | `true` | Allow vehicles to be packed back into crates |
| `spawnedUnitsPlayerCanDrive` | `true` | When `true`, the ground units a gesture creates (dropped or parachuted troops, JTAC team, vehicle transported, unloaded or unpacked from a crate, AA system) can be driven by a Combined Arms player or a game master, as in CTLD v1. `false` creates them non-drivable. A FARP's own support vehicles and guards stay non-drivable either way |
| `groundVehicleWeights` | `{...}` | Weight (kg) per vehicle DCS type, checked against each aircraft's `maxVehicleWeight` for whole-vehicle transport (Lua table) |
| `capabilitiesByType` | `{...}` | Unified per-aircraft capability table — see [Per-aircraft capabilities](#per-aircraft-capabilities) below |

### Parachute

| Parameter | Default | Description |
|---|---|---|
| `enableParachuteDrop` | `true` | Master switch for parachute dropping (crates, troops, vehicles). When `false`, every "Parachute" F10 entry is hidden for every aircraft, regardless of that aircraft's own `canParachuteDrop` capability |
| `parachuteDescentRateTroops` | `5` | Descent rate (m/s) of the **virtual troops parachute** only. The animated troop parachute descends at the rate DCS fixes (about 4.3 m/s); it needs the [ParaSimNative mod](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative) on the server (see below) |

#### Animated troop parachute (ParaSim mod)

To let pilots **see** their troops jump and descend under canopy, install the **ParaSim** mod
([download it here](https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative)) on the machine that runs the mission: the
dedicated server, or the single-player PC.

- **Version and installation.** ParaSimNative **0.3 or later**, on the server only: clients install nothing. There
  is no CTLD setting: when the mod is there and working, CTLD uses it for every troop parachute.
- **What changes.** The soldiers jump one after the other from the aircraft, under their final unit names, and the
  group is recreated under its own name where they landed, with its real unit types (a mortar's servant beside its
  mortar). CTLD then does what it did before: the group is a dropped group, its JTAC lases, it gets its order
  (its template's [mission order](#the-mission-order-of-a-troop-template)).
- **The fallback.** Without the mod, with a version older than 0.3, or when the mod reports that it is not ready
  (for example after a DCS update), CTLD keeps its virtual troops parachute, unchanged. The CTLD log says why, once
  per mission: `animated troop parachute not used (…): virtual troops parachute`.
- **During the descent** the soldiers are already ground units, under their final names. Your own scripts that
  count ground units (zones, victory conditions) see them before the group exists.
- **Limits.** Only the troop parachute is concerned: crates and vehicles keep their own. A mortar and a JTAC do not
  follow a route in DCS, so they stay where they landed when their group moves out (a known limit, recorded in the
  project roadmap).

### Beacons

| Parameter | Default | Description |
|---|---|---|
| `enabledRadioBeaconDrop` | `true` | Allow beacon deployment |
| `deployedBeaconBattery` | `30` | Beacon battery life (minutes) |
| `beaconRefreshInterval` | `60` | How often (seconds) CTLD restarts the radio transmissions of every deployed beacon and checks it: a beacon whose battery is empty or one of whose units is destroyed is removed |
| `radioSound` | `"beacon.ogg"` | Beacon sound file — the tool puts it in the `.miz`; if you install by hand, add it yourself or beacons stay silent. `CTLD_beacon_custom.ogg` means [a sound you chose](ctld-tools.md#beacon-sounds) |
| `radioSoundFC3` | `"beaconsilent.ogg"` | Silent beacon file for FC3 aircraft, same rule (custom: `CTLD_beaconsilent_custom.ogg`) |

### AA systems

| Parameter | Default | Description |
|---|---|---|
| `AASystemLimitBLUE` | `20` | Max active AA systems for BLUE |
| `AASystemLimitRED` | `20` | Max active AA systems for RED |
| `AASystemCrateStacking` | `false` | Allow multiple crate sets to add extra launchers (N×crates → N×launchers) |

### JTAC

| Parameter | Default | Description |
|---|---|---|
| `JTAC_LIMIT_BLUE` | `10` | Max JTAC objects BLUE may spawn (fixed quota — not refilled when a JTAC is killed) |
| `JTAC_LIMIT_RED` | `10` | Max JTAC objects RED may spawn (same) |
| `JTAC_dropEnabled` | `true` | Allow JTAC crate spawn from F10 |
| `JTAC_maxDistance` | `10000` | JTAC line-of-sight range (metres) |
| `JTAC_lock` | `"all"` | Target filter: `"vehicle"` \| `"troop"` \| `"all"` |
| `JTAC_targetDeconfliction` | `true` | When `true`, a JTAC skips a target another JTAC is already lasing, so two JTACs do not mark the same target. When `false`, each takes the nearest target |
| `JTAC_location` | `true` | When `true`, a JTAC's new-target message gives the target's position: latitude/longitude (format set by `location_DMS`), MGRS and altitude |
| `JTAC_laseIntervalSeconds` | `15` | While a JTAC lases, how often (seconds) it checks its target again (destroyed, out of sight) and moves its laser onto it |
| `JTAC_searchIntervalSeconds` | `10` | How often (seconds) a JTAC without a target searches again; also its pace while in standby or carried in an aircraft |
| `JTAC_jtacStatusF10` | `true` | Shows the JTAC Status section in the F10 menu: a status command and one submenu per active JTAC of the player's coalition |
| `JTAC_allowStandbyMode` | `true` | Allow toggling lasing on/off |
| `JTAC_laseSpotCorrections` | `true` | Lead moving targets, accounting for wind and target speed |
| `JTAC_allow9Line` | `true` | Allow 9-line requests |
| `JTAC_allowSmokeRequest` | `true` | Allow smoke-on-target requests |
| `JTAC_smokeOn_RED` | `false` | Enable smoke marking for RED JTACs |
| `JTAC_smokeOn_BLUE` | `false` | Enable smoke marking for BLUE JTACs |
| `JTAC_smokeColour_RED` | `4` | RED JTAC smoke colour — 0=Green 1=Red 2=White 3=Orange 4=Blue |
| `JTAC_smokeColour_BLUE` | `1` | BLUE JTAC smoke colour — 0=Green 1=Red 2=White 3=Orange 4=Blue |
| `JTAC_smokeMarginOfError` | `50` | Max random placement error radius (m) for smoke |
| `JTAC_smokeOffset_x` | `0.0` | Fixed East/West offset (m) added before the random error |
| `JTAC_smokeOffset_y` | `2.0` | Fixed vertical offset (m) — keeps smoke visible above terrain |
| `JTAC_smokeOffset_z` | `0.0` | Fixed North/South offset (m) added before the random error |
| `JTAC_droneRadiusNoLase` | `2000` | Orbit radius (m) while a drone JTAC is searching and not lasing |
| `JTAC_droneRadiusOnLase` | `1000` | Orbit radius (m) once a drone JTAC is lasing a target — tighter, so it stays close to what it designates |
| `JTAC_droneAltitude` | `3000` | Orbit altitude AGL (m) for drone JTACs, used for the spawn altitude too |
| `JTAC_droneSpeed` | `150` | Orbit airspeed (km/h) for drone JTACs, used for the spawn speed too |
| `enableAutoOrbitingFlyingJtacOnTarget` | `true` | When `true`, a flying JTAC (drone) circles its target once it lases it, at `JTAC_droneRadiusOnLase`. When `false`, it keeps its initial route |
| `jtacLaserCodeMin` | `1111` | Lowest laser code CTLD hands out automatically |
| `jtacLaserCodeMax` | `1688` | Highest laser code CTLD hands out automatically (handed out first) |

#### Laser codes and JTAC radio

CTLD hands out laser codes automatically from `jtacLaserCodeMin`..`jtacLaserCodeMax`, leaving out any code with a `0` or a `9` (the digits after the first run 1–8 in DCS — to be confirmed in game: is `1199` refused?).
With the defaults, that is 384 codes.

A code **imposed** by a script (`CTLDJTACManager:autoLase(group, 1688, ...)`, `ctld.JTACAutoLase`) is reserved for good: CTLD never hands it out automatically, even after the JTAC dies.
If a JTAC already holds that code automatically — a pre-placed group CTLD coded at startup, say — it gets a new code and announces it to its coalition on the radio it was using.
Two JTACs imposed on the same code keep it, with a warning in the log.

A JTAC announces itself on the **radio** passed to `autoLase` (`{ freq, mod, name }`, used as given; `name` defaults to the group name).
Without one, it uses the FM frequency derived from its laser code.

#### Pre-placed JTAC groups (auto-detection)

CTLD detects JTAC groups placed in the Mission Editor at startup. A group is recognised as a
JTAC when its **group name contains `jtac`** (case-insensitive) — for example `jtac_blue_1`,
`JTAC_Red_Forward`, `blue_jtac_drone`.

!!! warning "Naming rule (mandatory)"
    Any JTAC group placed in the Mission Editor **must** include `jtac` in its group name.
    CTLD uses the group name — not the unit type — to identify pre-placed JTACs. A group
    containing a Hummer or SKP-11 will **not** be detected unless its name contains `jtac`.
    Late-activation JTAC groups are supported and registered automatically when they activate.

### RECON

| Parameter | Default | Description |
|---|---|---|
| `reconF10Menu` | `true` | Enable the RECON F10 submenu |
| `reconEnabled` | `false` | Master switch — must be `true` for scan commands to work |
| `reconSearchRadius` | `5000` | Line-of-sight scan radius (metres) |
| `reconMinAltitude` | `50` | Minimum AGL altitude (m) required to perform a scan |
| `reconRefreshInterval` | `10` | Auto-refresh interval (seconds) |
| `reconIconScale` | `1.0` | Icon size multiplier (1.0 = default, 2.0 = double) |

### Minefield

| Parameter | Default | Description |
|---|---|---|
| `showMinefieldOnF10Map` | `true` | Draw a bounding quad on the F10 map when a minefield is deployed |
| `demineRadius` | `150` | Max distance (m) from the player to the minefield centre for the "Clear Mine Field" entry to appear |

See [Minefield](minefield.md) for deployment.

## Per-aircraft capabilities

`capabilitiesByType` is the single table that defines every per-aircraft capability. **An aircraft
listed here is a transport; one that is not keeps only the parts of CTLD that carry nothing.** Each
key is the **exact DCS type name** of the aircraft (mods included, e.g. `"Hercules"`, `"76MD"`,
`"UH-60L"`).

| With an entry | Without one |
| --- | --- |
| crates, troops, beacons, smoke | — |
| `CTLD` menu, **Check Cargo**, **RECON**, **JTAC** status | the same, unchanged |

So a pilot flying an aircraft you forgot to list still gets a CTLD menu — it just does no
transporting. That is the symptom to look for when someone reports "the menu is there but empty".

In `ctld-tools`, this is the **Aircraft** family: pick a type from the DCS list and fill the form.
In a hand-written snapshot it lives under `mm_facing`:

```yaml
mm_facing:
  capabilitiesByType:
    UH-1H:
      cratesEnabled: true              # can load/unpack crates
      troopsEnabled: true              # can load/deploy infantry
      canParachuteDrop: true           # enables Parachute F10 entries
      canSlingload: true               # enables hover-pickup + Slingload menus
      canTransportWholeVehicle: true   # whole-vehicle transport
      useNativeDcsCargoSystem: true    # use the DCS native cargo system for crates
      convertNativeLoadToCTLD: true    # convert DCS-native cargo loads to CTLD-managed
      maxTroopsOnboard: 8              # max soldiers (overrides numberOfTroops)
      maxCratesOnboard: 1              # max crates carried at once
      maxWholeVehiclesOnboard: 1       # max whole vehicles carried at once
      maxVehicleWeight: 1360           # max whole-vehicle weight (kg) this aircraft can lift
      loadableVehiclesRED:
      - BRDM-2
      - BTR_D
      loadableVehiclesBLUE:
      - M1045 HMMWV TOW
      - M1043 HMMWV Armament
      - Hummer
    C-130J-30:
      cratesEnabled: true
      troopsEnabled: true
      canParachuteDrop: true
      canSlingload: false
      canTransportWholeVehicle: true
      useNativeDcsCargoSystem: true
      convertNativeLoadToCTLD: false
      maxTroopsOnboard: 80
      maxCratesOnboard: 22
      maxWholeVehiclesOnboard: 2
      maxVehicleWeight: 20000
      loadableVehiclesRED:
      - BRDM-2
      - BTR_D
      loadableVehiclesBLUE:
      - M1045 HMMWV TOW
      - M1043 HMMWV Armament
      - Hummer
    # ... one entry per aircraft type
```

**Field reference:**

| Field | Type | Description |
| --- | --- | --- |
| `cratesEnabled` | bool | Can load / spawn / unpack crates |
| `troopsEnabled` | bool | Can load / deploy infantry groups |
| `canParachuteDrop` | bool | Enables the "Parachute" F10 entries |
| `canSlingload` | bool | Enables hover-pickup and "Release/Cut Slingload" menus |
| `canTransportWholeVehicle` | bool | Can load and re-deploy whole vehicles |
| `useNativeDcsCargoSystem` | bool | When `true`, CTLD spawns crates as DCS cargo objects (native cargo integration). When `false`, crates are spawned directly as static objects |
| `convertNativeLoadToCTLD` | bool | When `true`, a crate loaded through the DCS cargo UI is converted to a CTLD-managed crate once DCS has released it, which needs the cargo-bay doors open on the ground: with the doors closed the crate stays a normal DCS crate and the pilot is told to open them, then use F10 > CTLD > Crate Commands > Fit parachute. Set `true` for helicopters where the DCS cargo UI is exposed but CTLD parachute is needed (`UH-1H`, `CH-47Fbl1`); leave `false` for aircraft that rely on DCS native cargo for ground ops (`C-130J-30`, `Hercules`) |
| `maxTroopsOnboard` | number | Max soldiers this aircraft can carry (overrides `numberOfTroops`) |
| `maxCratesOnboard` | number | Max crates loaded at once (fallback: 1 for unlisted types) |
| `maxWholeVehiclesOnboard` | number | Max whole vehicles carried at once (0 = disabled) |
| `maxVehicleWeight` | number | Max whole-vehicle weight (kg) this aircraft can lift; heavier vehicles are skipped by AI auto-pickup. Omit or set `nil` for unlimited |
| `loadableVehiclesRED` | string[] | DCS type names of RED-coalition vehicles this aircraft can transport whole |
| `loadableVehiclesBLUE` | string[] | DCS type names of BLUE-coalition vehicles this aircraft can transport whole |

!!! note
    When `canTransportWholeVehicle = true` and `loadableVehiclesRED/BLUE` lists a vehicle
    type, that type appears in the **Request Equipment** F10 menu. Selecting it spawns the
    vehicle as a waiting unit near the transport (instead of a crate); the pilot then loads
    it from the cockpit. See the [Pilot guide](../pilot/index.md) for the in-cockpit flow.

Aircraft **not** listed in `capabilitiesByType` receive no CTLD menus. Because the snapshot is
complete, the table you ship *is* the table CTLD uses: include every aircraft you want CTLD-capable.
To change one field on one aircraft — say `maxTroopsOnboard` on the `Mi-8MT` — start from the default
table and edit that field in place; do not write a table holding only your aircraft, or every other
type loses its menus. `ctld-tools` does this for you: it always starts from the full default table
and marks the fields you changed.

## Access control

Two parameters decide which player units get CTLD F10 menus.

| Parameter | Default | Description |
|---|---|---|
| `addPlayerAircraftByType` | `true` | How CTLD selects player units that receive menus |
| `transportPilotNames` | `{...}` | Whitelist of DCS **unit names** — active when `addPlayerAircraftByType = false`, and always used for AI transports |

**`addPlayerAircraftByType = true`** (default) — any player whose aircraft type is listed in
`capabilitiesByType` automatically gets CTLD menus on entering a slot. Recommended for open
multiplayer servers.

**`addPlayerAircraftByType = false`** — only unit names explicitly listed in
`transportPilotNames` get the **transport** menus. Use this to restrict transport work to a
fixed set of named slots (e.g. a dedicated transport squadron). CTLD-capable aircraft **not** in
the list join the mission normally and carry no troops, crates or vehicles — whatever their
type.

They do keep the CTLD functions that have nothing to do with transport: **recon**, **smoke**,
**List Beacons**, **JTAC Status** and **List active FOBs**. Any pilot can use those, a fighter
included, and cutting them was never the point of this setting. Each still has its own global
switch (`reconF10Menu`, `enableSmokeDrop`, `enabledRadioBeaconDrop`, `JTAC_jtacStatusF10`) if
you want it gone for everyone.

!!! warning "Changed in 2.0.0-rc11"
    Before rc11, a pilot off the list had **no** CTLD menu at all. If your mission relied on
    that to hide CTLD entirely, turn the four switches above off.

```yaml
mm_facing:
  addPlayerAircraftByType: false
  transportPilotNames:
  - transport_slot_1
  - transport_slot_2
  - transport_slot_3
```

!!! note "AI transports"
    AI transports always use `transportPilotNames`, regardless of `addPlayerAircraftByType`.
    Add AI unit names there to enable auto-pickup / drop-off behaviour.

## Where the rest is configured

Configuration that is not global lives on dedicated pages:

| Topic | Page |
|---|---|
| Troop / logistics / extract / waypoint zones (`troopZones`, `aiZones`, `wpZones`, `logisticUnits`…) | [Zone setup](zones.md) |
| FOB building and scene deployment | [Scenes & FOB](scenes-fob.md) |
| `spawnableCrates`, crate descriptors and AA templates | [Crate catalogue](crates-catalogue.md) |
| Minefield deployment | [Minefield](minefield.md) |
| Localisation and translation overrides | [Translations](translations.md) |
| v1 `ctld.*` compatibility for existing scripts | [Legacy API](legacy-api.md) |

To operate CTLD from the cockpit (the F10 menu), see the [Pilot guide](../pilot/index.md).

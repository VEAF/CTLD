# AA system assembly

`CTLDCrateAssemblyManager` (`src/CTLD_aasystem.lua`) turns several crates unpacked in
proximity into a complete air-defence system. It is a singleton obtained via
`CTLDCrateAssemblyManager.getInstance()` and covers three operations on the supported
systems — **HAWK, Patriot, NASAMS, BUK, KUB, S-300**:

- **assembly** — spawn a full system once all required part crates are packed together;
- **rearm** — add launchers to an existing complete system;
- **repair** — respawn a damaged system in place.

The manager keeps one field, `_completeSystems` (`groupName → { details, template }`),
tracking every system it has spawned so it can later count, rearm, or repair them.

## Templates

The templates live in the catalogue, `aaSystemTemplates` (catalogue 2.9.0): one entry per system, keyed by its
display name, described for mission makers on [AA systems](../../mission-maker/aa-systems.md). At config load,
`CTLDCrateAssemblyManager.buildTemplates(map)` turns them into `CTLDCrateAssemblyManager.TEMPLATES`, sorted by name:

```lua
{
    name = "HAWK AA System", side = 2, count = 5,   -- count = number of parts
    overCrating = "reinforce", minSpacing = 10, depthStep = 30, clearance = 50, active = true,
    parts = {
        { DCSTypename = "Hawk ln", desc = "HAWK Launcher", crateWeight = 1004.01, launcher = true,
          traverse = 360, units = { { angle = 0, distance = 50, heading = 0 }, ... } },
        ...
    },
}
```

`units` uses the polar convention of scene steps: `angle` 0 along the main defence axis, 90 to its right, `distance`
from the site centre, `heading` relative to the axis. `buildTemplates` logs a warning when two templates share a
crate weight. An older configuration without `aaSystemTemplates` keeps the shipped templates, and its numeric
`aaLaunchers` resizes their launchers through `resizeLaunchers(map, n)` (CTLD 2 spacing).

An inactive template (`active = false`) is gone from the mission: `inactiveWeights()` keeps its crates out of
Request Equipment, `tryUnpackOrRepair` answers that it is not available, the AI zone pick skips it and
`spawnSystemAt` refuses it.

## AA crates in `spawnableCrates`

The deployable AA crates are **ordinary catalogue entries** in `src/CTLD_config.yaml`, under the
sections `SAM mid range` and `SAM long range`. They are not generated at runtime: the former
`CTLDCrateAssemblyManager.injectAACrates(spawnableCrates)` step was removed and its output expanded
once into the YAML (golden-compared to the old injection), so the crates now flow through the normal
`CTLDCrateManager._processSpawnableCrates()` passes like any other crate.

Each section therefore contains, explicitly:

1. one crate entry per part that carries a `weight` (`NoCrate` parts with a weight still get a menu
   entry but are not counted in the set);
2. an **All crates** `mixedSet` entry listing the non-`NoCrate` part weights;
3. the repair crate entry, tagged with the internal flag `_repairFor = <template name>` (this is not
   a DCS type name).

`CTLDCrateAssemblyManager.TEMPLATES` holds the **assembly rules** the runtime needs — parts, count,
launcher, layout — built from `aaSystemTemplates`; each part names its crate by `crateWeight`. A section may hold both AA entries and
ordinary crate entries; what changed is only that nothing injects the AA ones behind your back.

## Assembly, rearm, and repair

The M7 menu controller calls the single entry point before falling through to a standard
unpack:

```lua
local aam     = CTLDCrateAssemblyManager.getInstance()
local handled = aam:tryUnpackOrRepair(heli, crate, allCrates, radius)
-- if handled == false, the caller performs the standard unpack.
```

`tryUnpackOrRepair` resolves the template from the nearest crate's descriptor
(`getTemplateForUnit(unit, _repairFor)`). If the crate belongs to no template it returns
`false`. Otherwise it dispatches:

- `_repairFor` set → `_repair()`;
- otherwise → `_assemble()`.

**`_assemble`** first tries the rearm path when the nearest crate is the template's launcher
(`_getLauncherUnit`) and a complete system of that template exists within `_REARM_DIST`
(300 m). Otherwise it collects every on-ground crate whose type belongs to the template and
lies within the assembly radius (`radius`, default `_ASSEMBLY_DIST` = 500 m) of the reference
origin, checks completeness per part (`found >= required`), and — if the coalition system
limit allows — destroys the consumed crates and spawns the group. Missing parts produce a
per-group `Cannot build …` message listing each shortfall.

When `AASystemCrateStacking` is enabled, each part is built `max(1, floor(found / required))` times (complete
crate sets); `NoCrate` parts follow one set. Where the extra sets go is `layout(template, sets)`, below.

**`_rearm`** captures the live positions, types, and headings of the existing complete
system, destroys it, respawns it fully rearmed at the same layout, then destroys the launcher
crate.

**`_repair`** uses the persisted `details` (positions/types/headings captured at spawn) to
respawn a damaged system in place, then destroys the repair crate. If no damaged system of
the template is within `_REARM_DIST`, it reports `Cannot repair …`.

## Spawn geometry

The site is built **ahead of the unpacking transport, turned by its heading** (the main defence axis): the centre is
`centreDistance(template, sets)` metres ahead (`max(100, farthest unit + clearance)`), and
`computeSite(template, centre, axis, sets)` turns every unit of `layout(template, sets)` by the axis.

`layout` returns one `{ type, angle, distance, heading }` per unit. One set is the drawing. Extra sets follow the
part's `overCrating`, else the template's: `reinforce` intercalates the extra units between the drawn ones (CTLD 2
stacking), `opposite` turns the part by `360 * j / sets`, `depth` moves each extra unit `depthStep` metres further
out. The drawn units never move; each extra unit then steps away from the centre, metre by metre, until it is
`minSpacing` from every unit already placed. `_spawnGroup()` builds the `Group.Category.GROUND` group via
`ctld.utils.dynAdd`.

## System limits

`countComplete(coalitionId)` counts live systems in `_completeSystems` that still contain at
least `template.count` unique alive part types. `getAllowedCount(coalitionId)` returns the
per-coalition cap from config:

| Config key | Purpose | Default |
| --- | --- | --- |
| `AASystemLimitBLUE` | max complete systems for BLUE | 20 |
| `AASystemLimitRED` | max complete systems for RED | 20 |
| `AASystemCrateStacking` | extra complete crate sets build a bigger site (`layout`) | `false` |

Assembly is refused with an out-of-parts message when `active + 1 > allowed`.

## AI zone delivery (`isAASystem`)

AI transports can deliver a whole system without crate assembly. A dropoff resolves the
delivered type through `CTLDZoneManager` (`getTypeAt`), which tags AA templates with
`isAASystem = true` when `getTemplateByName(typeName)` matches; a mission maker requests it
through a zone's `vehicleStock`:

```lua
vehicleStock = { ["HAWK AA System"] = 1 }
```

In `CTLDCoreManager:onAILand`, when the picked entry carries `isAASystem`, the dropoff branch
calls:

```lua
CTLDCrateAssemblyManager.getInstance():spawnSystemAt(vEntry.type, pt, coa, u:getCountry(), axis)
```

`spawnSystemAt(templateName, point, coa, countryId, axis)` resolves the template by display name,
enforces the same coalition limit, builds the site ahead of `point` turned by `axis` (the transport's heading),
spawns the group,
records it in `_completeSystems`, and publishes `OnAASystemDeployed`.

## Events

The manager publishes to the [event bus](../events.md) through
`EventDispatcher.getInstance():publish(...)`:

| Event | When |
| --- | --- |
| `OnAASystemDeployed` | a full system is assembled (crate assembly or AI delivery) |
| `OnAASystemRearmed` | launchers are added to an existing complete system |
| `OnAASystemRepaired` | a damaged system is respawned in place |

Each payload carries `systemName`, `groupName`, `coalition`, `timestamp`, and (except AI
deployment) the `heli` unit; deployment payloads also include `position`.

## Related

- [Crates](crates.md) — crate spawn/load/unload and the M7 unpack menu that drives assembly
- [Architecture](../architecture.md) — manager/singleton idiom and the init sequence
- [Events](../events.md) — the event bus and full catalogue

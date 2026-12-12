# Validating your config during development

CTLD does **not** check DCS type names at mission start — it spawns no hidden probe objects (that
wasted resources and fired spurious birth/death events your mission logic could see). A typo or a
missing mod surfaces at **development time**, in `ctld-tools`, before the mission is even started.

## What ctld-tools checks

The validation panel of [ctld-tools](ctld-tools.md) checks every DCS type your configuration names
against the stock DCS types and the mod types you declared:

| Where | When the type is unknown |
| --- | --- |
| a crate's `unit` (`spawnableCrates`) | **error** — blocks the install |
| `logisticUnitTypes`, `troopZoneShipTypes` | **error** |
| a troop template's custom unit types (`loadableGroups[].componentTypes`) | **error** |
| an AI zone's `vehicleTypes` | **error** |
| an aircraft's `loadableVehiclesRED` / `loadableVehiclesBLUE` | **error** |
| a key of an AI zone's `vehicleStock` | **warning** — it may be the name of a scene, which the tool cannot know |

It is a pure lookup: **no objects are spawned, no events are fired**. Fix any reported typo before
installing. The AA systems and the objects of CTLD's own scenes are fixed in CTLD itself, not in
your configuration.

### Declaring mod types

If your config legitimately uses a mod's DCS type, list the exact type name(s) in the `modTypes`
setting (in `ctld-tools`, an editable list of DCS type names), so the validation does not flag them:

```yaml
advanced:
  modTypes:
  - Your_Mod_Type
  - Another_Mod_Type
```

Every *other* type is still checked, so a real typo is still caught. (Scenes declare their own mod
types in `modTypes` on the scene model — see [Scenes & FOB](scenes-fob.md).)

## Mods the mission does not require { #mods-the-mission-does-not-require }

The Mission Editor works out the mods a mission requires (`requiredModules`) from the objects **placed** in it. An
object a script creates — a crate you unpack, a plugin's FARP — adds nothing, so the mission never says it needs
the mod, and a player without it does not see the object.

When ctld-tools knows a mission, it warns about each mod type in use that the mission neither places nor lists:

| Which types | What clears the warning |
| --- | --- |
| a type of your configuration that you declared in `modTypes` | an object of that type placed in the mission |
| the `modTypes` of a script the mission loads (`DO SCRIPT`, `DO SCRIPT FILE`), such as a CTLD plugin | an object of **one** of the script's types |

**What to do:** in the Mission Editor, place one object of the type anywhere (out of sight is fine), save the
mission, and come back to ctld-tools: it reads the mission again. A `requiredModules` entry named exactly like the
type also counts. ctld-tools never writes that list — the Mission Editor would erase the entry at its next save.

The warning shows in the validation panel once a mission is open or chosen for zones, and under the result of an
install into a `.miz`. It never blocks the install.

!!! note "What the check cannot see"
    A script your own development trigger loads from disk is not read. A script that needs two different mods is
    covered as soon as one of its types is. Whether DCS turns away a player lacking a listed free mod has not been
    tested.

!!! note "Your responsibility"
    The validation confirms a type *name* is known; it cannot confirm that every client actually has
    the mod installed. Ensuring required mods are present on all clients remains up to you — test the
    mission in DCS.

!!! info "The asset-check companion is gone"
    Earlier releases shipped `CTLD_asset_check.lua`, a script loaded in the mission to run the same
    check inside DCS. ctld-tools now covers it before DCS starts, so the companion was removed. If
    your mission still loads it, remove that trigger.

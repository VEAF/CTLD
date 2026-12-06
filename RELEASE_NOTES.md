# CTLD 2.2.0

## Installation

1. Download **`ctld-tools.exe`** below — it is the only file you need.
2. Run it: the tool opens in your browser, locally, with nothing to install.
3. Open your `.miz`, adjust what you want, then **Install into mission**: the tool writes CTLD, the beacon sounds and your configuration into it.

**Windows blocks it on the first run?** The tool is not code-signed, so SmartScreen stops it: click **More info** → **Run anyway**.
If the file came through a browser you may also need right-click → **Properties** → tick **Unblock** → **OK**.

Prefer doing it by hand? The files are attached to this release too — see the [documentation](https://veaf.github.io/CTLD/2.2.0/mission-maker/).

---

CTLD 2.2.0 brings the troops to life: they jump under a real parachute, a mortar and a JTAC now follow their group, and you choose how good the troops are.
A mission configuration written for 2.1.x keeps working: open it in this release's `ctld-tools.exe` and it completes itself.

## What changes in game

- **Troops parachute for real — with the ParaSim mod.** When a pilot parachutes troops, the soldiers jump from the aircraft and descend under canopy, then the group is rebuilt on the ground where they landed, with its mortar beside its servant. **This needs the [ParaSim mod](https://github.com/FullGas1/ParaSim/releases) (version 0.3.0 or later) installed on the server: without it you do not get the animated paratroopers.** CTLD then falls back, exactly as before, to its virtual troops parachute and logs why, once per mission.
- **A dropped group marches with its mortar and its JTAC.** A mortar cannot move in DCS and a JTAC of the DCS `JTAC` type does not follow a route: a dropped group sent on a march used to leave them behind. The mortar is now carried by its servant and set up again where the group arrives or stops; the JTAC walks as a rifleman and gets its type back at the end, its laser still working.
- **Troops are Excellent by default**, as in CTLD v1. They were `High`, and parachuted troops got a random level per soldier. Every troop group keeps its level for its whole life, also when a pilot extracts it and drops it again.
- **A FARP still being laid out can no longer be packed.** A redeployed FARP gets its fuel and weapons back only at the last step of its layout; packing it earlier lost its stock. The pilot now reads "The FARP is still being laid out: try again in N s.".
- **Crates in DCS-native carry are no longer lost in silence.** On the VMCT server, crates loaded through the C-130J-30 loadmaster tablet and unloaded on the ground stayed loaded in CTLD and could not be unpacked. CTLD now follows them, finds them again or says so in the log.
- **A JTAC stopped then started again by script lases again.** The stop now really deregisters it, as in v1.

## For mission makers

- **New setting `troopSkill`** (`Average`, `Good`, `High`, `Excellent`, `Random`; default `Excellent`), and a script call `CTLDTroopManager.getInstance():setTroopSkill("Good")` to change it during the mission for the groups to come.
- **ctld-tools** is much safer to install with:
  - it warns before writing when the mission already loads CTLD by another trigger (your own loader), which would load the engine twice, and offers "Configuration only";
  - it checks every DCS type your configuration names (crates, troop templates, AI zone vehicles, aircraft loadable vehicles, …) before DCS starts;
  - every setting now has a description in English and French.
- **Catalogue 2.7.0**: use this release's `ctld-tools.exe` to complete a configuration written for an older CTLD.
- **Removed**: the beacon map layer — it was reachable from no menu — with its five settings (`beaconLayerEnabled`, `beaconIconRadius`, `beaconIconColor`, `beaconTextSize`, `beaconAutoRefreshLayer`) and its `OnBeaconLayerToggled` event; a configuration that still sets them loads as before. The optional `CTLD_asset_check.lua` is no longer attached to releases: `ctld-tools` makes the same check before DCS starts, so remove its trigger from a mission that still loads it.

See the [documentation](https://veaf.github.io/CTLD/2.2.0/) for pilots and Mission Makers, and `CHANGELOG.md` for the full list.

---

CTLD is the work of FullGas and Zip, of the VEAF.
Thanks to the VEAF pilots who fly CTLD on the Open Trainings and report what goes wrong, and to the testers of the VMCT server, whose reports of lost native-carry crates and of a JTAC that stopped lasing led to two of the fixes above.

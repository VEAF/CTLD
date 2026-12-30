# CTLD 2.5.0-rc1

## Installation

1. Download **`ctld-tools.exe`** below — it is the only file you need.
2. Run it: the tool opens in your browser, locally, with nothing to install.
3. Open your `.miz`, adjust what you want, then **Install into mission**: the tool writes CTLD, the beacon sounds and your configuration into it.

**Windows blocks it on the first run?** The tool is not code-signed, so SmartScreen stops it: click **More info** → **Run anyway**.
If the file came through a browser you may also need right-click → **Properties** → tick **Unblock** → **OK**.

Prefer doing it by hand? The files are attached to this release too — see the [documentation](https://veaf.github.io/CTLD/2.5.0-rc1/mission-maker/).

---

**Reliability release: every reported issue fixed, v1 script functions load, unload and spawn troops, vehicles and crates again.**

This is a release candidate: 2.4.0 remains the last stable version.

## Before you upgrade

- **Pickup zones declared in `troopZones` count groups again**, as in v1. A limit of `0` is an empty zone; use `-1` for unlimited, also for a zone added in ctld-tools and left at `0`.
- **AA templates in ctld-tools are in one list:** **Load my templates** and **Save my templates** replace the "My library" window.
- **The stock flag of a `troopZones` entry (sixth field) is now written**, and stock flags are set at mission start. ctld-tools used to call that field "Map icon ID": check any number typed there.
- **A vehicle taken from a group of several leaves that group** and gets a new group name `CTLD_VEH_<n>`; check scripts and triggers that use group names.
- **A vehicle carried by DCS cargo is destroyed with its aircraft.**
- **`nbLimitSpawnedTroops` now counts the troops aboard.**
- **v1 script functions spawn the number or composition you ask for**, no longer the closest troop template.
- **`ctld.loadTransport` and `ctld.preLoadTransport` load vehicles again.** `loadTransport` first takes back the troops and loadable vehicles standing nearby, Mission Editor vehicles included, and loads nothing in flight. `preLoadTransport` loads vehicles when its third argument is `false`, or its second argument is a list of vehicle types; without a third argument it loads troops, where v1 loaded vehicles. `loadTransport` creating vehicles in a pickup zone that counts groups takes one from its stock, as troops do. Troops that `loadTransport` creates are the first troop template enabled for your side, not as many soldiers as the aircraft holds.
- **`ctld.unloadTransport` and `ctld.unloadInProximityToEnemy` unload vehicles again**, so a script or trigger that calls them now unloads vehicles too, with the aircraft on the ground (`unloadInProximityToEnemy`, AI only, when no troops are aboard). In a pickup zone, `unloadTransport` gives them back to the base. Vehicles carried by DCS cargo are left to DCS.
- **A flight that releases its AI Fat Cow gets no new one** until another flight has taken it over, or it is gone.
- **An AA template file of your library folder that differs from CTLD's template of the same name**, edited by hand or saved by an earlier ctld-tools, now counts as yours, and new configurations use it instead of CTLD's.
- **If you offset the `aaAxis` of an AI drop-off zone** to make up for the compass error, remove the offset.

## Fixed in game

- Vehicles: taking, parachuting, packing or losing one vehicle no longer removes the rest of its group or its JTAC.
- JTAC: no more lasing of aircraft in flight or of targets out of range; troops and carried units keep their laser; a target chosen in the menu no longer takes another JTAC's.
- Vehicles, AA systems and scenes delivered by AI transports are announced only when made; delivered vehicles can be packed and loaded again.
- FOB: the minimum distance counts a FOB under construction; refusals say why; no double announcement.
- Messages: mine field, FARP and beacon messages go only to those concerned; several are now translated.
- Two pilots in one group each get their own CTLD menu.
- The JTAC "Target Selection" entries no longer change under your click: they show the enemy type, without a count.
- `ctld.cratesInZone` counts cargo placed in the Mission Editor again; script spawn functions honour `coalition.side.RED`.
- The AA defence axis matches the pilot's compass.
- A name containing an apostrophe or quotes is read by the mission as you typed it.
- `ctld.loadTransport` and `ctld.unloadTransport` accept a list of vehicle types.
- A v1 script calling `ctld.addCallback` no longer stops there: the log says that callbacks are not provided.

## Fixed in ctld-tools

- Pickup zone fields are named correctly, and new zones start unlimited.

`CHANGELOG.md` has the full list.

---

CTLD is the work of FullGas and Zip, of the VEAF.
Thanks to **@davidp57** for reporting issues #400 to #417.

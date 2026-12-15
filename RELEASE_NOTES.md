# CTLD 2.2.2

## Installation

1. Download **`ctld-tools.exe`** below — it is the only file you need.
2. Run it: the tool opens in your browser, locally, with nothing to install.
3. Open your `.miz`, adjust what you want, then **Install into mission**: the tool writes CTLD, the beacon sounds and your configuration into it.

**Windows blocks it on the first run?** The tool is not code-signed, so SmartScreen stops it: click **More info** → **Run anyway**.
If the file came through a browser you may also need right-click → **Properties** → tick **Unblock** → **OK**.

Prefer doing it by hand? The files are attached to this release too — see the [documentation](https://veaf.github.io/CTLD/2.2.2/mission-maker/).

---

CTLD 2.2.2 fixes the troop menu, the way a scene's objects face, and the names of parachuted troops.
Nothing changes in your configuration: install this release over 2.2.1.

## What changes in game

- **The troop menu follows the troop zones under a helicopter already on the ground.** The pilot who built a FOB and stayed landed in it had no « Load from » entry until they took off and landed again. And when a mission gave an airfield's troop zone to the other side, a helicopter already on the ground kept the old menu. The menu is now rebuilt as soon as a troop zone appears, goes, is turned off or on. A FARP's troop zone gets the same refresh.
- **The objects of a scene face the way their layout says.** The tents, crates and other objects of a FARP, a FOB, a countryside FARP, FARP Alpha, a mine field and a Fat Cow's dressing were turned by up to about 90°, by an amount that changed with the map and the place. Their positions were already right.
- **Parachuted troops are named like landed troops:** the group `TroopGrp_<template>-<id>`, each unit `<ROLE>-<id>`. A tool that recognises CTLD troops by name, such as a server's stats collector, now sees them too.

## For Mission Makers

- **A script or tool that matched the old names of parachuted troops** (`2x - Standard Groups-<id>`) must be adapted to the new ones.
- **ctld-tools warns when the mission does not require a mod it uses.** A mod object created by a script is invisible to players without the mod, and the Mission Editor lists the mod as required only when one of its objects is placed. ctld-tools now says so, and tells you to place one such object in the Mission Editor. It never blocks.
- **The animated parachute's mod (ParaSimNative)** now has its own page; every link of the documentation leads to it, with its installation steps and its latest download.

See the [documentation](https://veaf.github.io/CTLD/2.2.2/) for pilots and Mission Makers, and `CHANGELOG.md` for the full list.

---

CTLD is the work of FullGas and Zip, of the VEAF.
Thanks to the players of the VEAF Campagne server, whose reports of troops that could not be boarded at a FOB led to the troop menu fix, and to the authors of issues #363 and #369.

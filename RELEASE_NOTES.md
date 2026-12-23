# CTLD 2.3.0

## Installation

1. Download **`ctld-tools.exe`** below — it is the only file you need.
2. Run it: the tool opens in your browser, locally, with nothing to install.
3. Open your `.miz`, adjust what you want, then **Install into mission**: the tool writes CTLD, the beacon sounds and your configuration into it.

**Windows blocks it on the first run?** The tool is not code-signed, so SmartScreen stops it: click **More info** → **Run anyway**.
If the file came through a browser you may also need right-click → **Properties** → tick **Unblock** → **OK**.

Prefer doing it by hand? The files are attached to this release too — see the [documentation](https://veaf.github.io/CTLD/2.3.0/mission-maker/).

---

CTLD 2.3.0 gives Mission Makers more control over the crate menu and over the mission order of troops after landing, and fixes a server freeze.
Nothing breaks in your configuration: install this release over 2.2.2.

## What changes in game

- **"Parachute All" no longer freezes the server.** With two or more troop groups aboard, pressing it below the minimum parachute altitude made the mission's scripts retry forever: the mission stopped and the server stopped responding. The pilot now sees the altitude message once, every group stays aboard, and they can climb and press it again.
- **No more empty crate submenus.** A crate section with nothing to offer the pilot (empty, only the other side's crates, or only JTAC crates while JTAC drops are off) is no longer shown in Request Equipment.

## For Mission Makers

- **Hide crate sections from the Request Equipment menu.** The new setting `hiddenCrateSections` lists the sections pilots do not see; in ctld-tools, tick **Hide on F10 menu** on a section. Hidden crates still work everywhere else: unpacking, AA systems, scripts, preloaded crates.
- **Mission order after landing.** Each troop template now has a mission order its group follows once on the ground (the **Mission order after landing** column in ctld-tools): the waypoint zone it lands in, else the nearest enemy, else a short walk (the default, as before), the nearest waypoint zone only, or the nearest enemy only. It applies to every drop: unloaded, fast-roped, parachuted, by an AI transport or by script.
- **The hidden template task is replaced by this mission order.** Old values are still read: `gotoNearestWPZ` acts as nearest zone only, `AttackNearestEnemyOnLos` as nearest enemy only (it no longer needs a line of sight). A template without either behaves as before.
- **ctld-tools:** each crate section can be emptied in one click (after a confirmation); every Mission data panel and crate section folds to its title; adding an aircraft type now offers only planes and helicopters; the DCS type list is up to date with DCS 2.9.33.
- **The waypoint zones page** now says these zones act on parachuted troops, AI transports and scripted spawns too, not only on unloaded troops.

See the [documentation](https://veaf.github.io/CTLD/2.3.0/) for pilots and Mission Makers, and `CHANGELOG.md` for the full list.

---

CTLD is the work of FullGas and Zip, of the VEAF.
Thanks to thecuriosityrover123 for the crate menu request (issue #380), and to veaf-Sharko for the precise report of the "Parachute All" freeze (issue #385).

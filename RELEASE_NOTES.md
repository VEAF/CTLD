# CTLD 2.4.0-rc1

This is a release candidate: try it on a copy of your mission, and report anything odd in the issues.

## Installation

1. Download **`ctld-tools.exe`** below — it is the only file you need.
2. Run it: the tool opens in your browser, locally, with nothing to install.
3. Open your `.miz`, adjust what you want, then **Install into mission**: the tool writes CTLD, the beacon sounds and your configuration into it.

**Windows blocks it on the first run?** The tool is not code-signed, so SmartScreen stops it: click **More info** → **Run anyway**.
If the file came through a browser you may also need right-click → **Properties** → tick **Unblock** → **OK**.

Prefer doing it by hand? The files are attached to this release too — see the [documentation](https://veaf.github.io/CTLD/2.4.0-rc1/mission-maker/).

---

CTLD 2.4.0 rebuilds the way AA systems are laid out and fixes many defects in play and in ctld-tools.

## Before you upgrade

- **AA systems now follow the aircraft heading**, which is their main defence axis, and are laid out ahead of the aircraft.
- **`aaLaunchers` is gone:** the number of launchers comes from each AA template. An older configuration is converted when it is opened in ctld-tools or loaded by CTLD.
- **With extra crate sets**, unpacking an AA system only uses the crates of the sets it builds: a leftover crate of an incomplete set stays on the ground.

## AA systems

- Every AA system is laid out from a template you can edit: top view, coverage cones, free placement, your own templates and a personal library.
- Extra crate sets can reinforce a sector, cover the opposite one or add depth.
- A template can be switched off, and given a clearance between the aircraft and the site.
- AI drop-off zones can set the axis the delivered system faces.

## Fixed in game

- A crate parachuted by DCS is followed until it really lands (#395).
- The cargo of a crashed or abandoned aircraft is destroyed; a new setting can leave it on the ground instead (#390).
- Crates and vehicles of the other side can no longer be taken, and troops no longer unload into the enemy's hands.
- Parachuted AA system crates wait to be assembled, and a parachuted vehicle keeps its country.
- "Extract from field" takes the group you choose; troops of groups placed in the Mission Editor can be disembarked, and losses are kept.
- A JTAC resumes its route after lasing, and the targets of a lost JTAC are lased again.
- A comment at the end of a configuration line is no longer read as part of the value.

## Fixed in ctld-tools

- Installing no longer rewrites your own scripts, and keeps a `<name>.miz.bak` copy of the mission.
- Reloading the page keeps your unsaved configuration, and closing it asks first.
- Moving the AA template library never replaces a file.
- An emptied number field keeps its previous value.

`CHANGELOG.md` has the full list.

---

CTLD is the work of FullGas and Zip, of the VEAF.
Thanks to The-Skull for reporting that AA systems ignored the aircraft heading (issue #391), and to veaf-Sharko for the precise reports on the cargo of an abandoned aircraft (issue #390) and on the crate parachuted by DCS (issue #395).

# CTLD 2.2.1

## Installation

1. Download **`ctld-tools.exe`** below — it is the only file you need.
2. Run it: the tool opens in your browser, locally, with nothing to install.
3. Open your `.miz`, adjust what you want, then **Install into mission**: the tool writes CTLD, the beacon sounds and your configuration into it.

**Windows blocks it on the first run?** The tool is not code-signed, so SmartScreen stops it: click **More info** → **Run anyway**.
If the file came through a browser you may also need right-click → **Properties** → tick **Unblock** → **OK**.

Prefer doing it by hand? The files are attached to this release too — see the [documentation](https://veaf.github.io/CTLD/2.2.1/mission-maker/).

---

CTLD 2.2.1 fixes the Fat Cow's FARP and the JTAC menus.
Nothing changes in your configuration: install this release over 2.2.0.

## What changes in game

- **An enemy soldier near a Fat Cow's FARP no longer stops its ground crew.** One enemy ground unit within 1.5 km — even a downed pilot waiting for a CSAR — made DCS treat the FARP as contested, and the ground crew stopped answering. The FARP now keeps its side and serves.
- **A JTAC's target can be chosen from the F10 menu again**, as in CTLD v1. Each JTAC's menu gets **Target Selection**: one entry per enemy type the JTAC sees, plus `Reset TGT Selection` and `Refresh Target List`. The JTAC lases the chosen unit as soon as it sees it, and goes back to its own choice once that unit is destroyed.
- **`Request 9-Line` shows a sheet** to the group that asked: the JTAC's frequency, the target type, the laser code and the target position. On a server running SRS, the JTAC also reads it on its radio, without the coordinates.
- **`JTAC Status` shows each JTAC's frequency again.**

## For pilots

- **The ground crew does not answer?** The Fat Cow pilot page now says to check the cockpit first: intercom on in the UH-1H, radio selector on **GRND CREW** in the Ka-50. This is true on any FARP.

See the [documentation](https://veaf.github.io/CTLD/2.2.1/) for pilots and Mission Makers, and `CHANGELOG.md` for the full list.

---

CTLD is the work of FullGas and Zip, of the VEAF.
Thanks to the players of the VEAF Campagne server, whose reports of a silent Fat Cow ground crew and of a JTAC drone that could not be steered led to these fixes.

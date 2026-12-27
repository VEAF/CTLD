# 13 — Defence axis of an AI drop-off zone, magnetic heading in the message

Status: done · AFK + live check · Blocked by: 02 · Stories: added 2026-12-27 (maintainer)

## What to build

- An AI drop-off zone (`aiZones` entry) takes an optional `aaAxis`, magnetic degrees 0-360: an AA system an AI
  delivers there faces that axis instead of the transport's heading at landing. Invalid value: ignored, startup
  warning, ctld-tools warning.
- ctld-tools: the field "Defence axis (° magnetic)" on a drop-off zone in the AI zones editor; the AIZ_ naming
  convention reads a fifth field on a drop-off zone as that axis (`AIZ_front_B_D_G_270`). The engine never reads the
  name: a zone with a free name gets the same result with the field set in ctld-tools.
- The deployment message gives the main defence axis in magnetic degrees, the pilot's compass. The declination
  comes from the `magvar` module of DCS through `net.dostring_in("gui", ...)`, which works on a stock (sanitized)
  install; when it fails the message says "(map north)" and a zone axis is taken from map north (log line).
- Out of scope, in the roadmap: the axis set by script from a waypoint action.

No catalogue version change: the shipped `aiZones` list is empty, so no catalogue entry gains a field.

## Acceptance criteria

- [x] busted first: declination read and its failures, message magnetic / map north, deliveryAxis (zone axis, no
      zone axis, no declination), aaAxis loaded from the configuration whatever the zone name, invalid values ignored.
- [x] vitest / pytest first: the fifth field of the convention (drop-off only, whole number 0-360), the scan fills
      the new entry's axis, ctld-tools warning for an invalid axis.
- [x] luacheck, ruff check and ruff format --check clean.
- [x] Checked in the browser preview: after loading a mission, the zone named by the convention appears with its
      axis pre-filled; the free-named zone and the other zone show the axis of the configuration.
- [x] Live DCS: `tests/dcs/noPlayer/scenario_aa_ai_zone_axis.lua` (both zones, convention name and free name), and a
      real AI delivery (MT-14), results in ticket 10.

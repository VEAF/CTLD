# 01 — Describe the 21 simple settings, in ctld-tools and in the guide

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — DOC-SETTING-DESCRIPTIONS](../PRD.md). Stories 1, 2, 4 to 7, 9 and 10.

## What to build

- A `description: {en, fr}` in the settings schema for the 21 simple settings without one (`JTAC_jtacStatusF10`, `JTAC_laseIntervalSeconds`, `JTAC_location`, `JTAC_searchIntervalSeconds`, `JTAC_targetDeconfliction`, `beaconAutoRefreshLayer`, `beaconIconRadius`, `beaconLayerEnabled`, `beaconRefreshInterval`, `beaconTextSize`, `crateSpacing`, `debugScreenLogDuration`, `dynamicZoneRadius`, `enableAutoOrbitingFlyingJtacOnTarget`, `groundAglThreshold`, `hoverTime`, `maxDistanceFromCrate`, `smokeAutoResume`, `smokeAutoResumeInterval`, `smokeRefreshInterval`, `spawnDistanceInCircle`), each written from the code that reads it.
- A row in the mission maker's settings table (EN + FR) for each of them that is missing there, in its section, with its default.
- Any setting found dead or misnamed: described as it is, recorded in `dev/roadmap.md`.

## Acceptance criteria

- [x] The 21 settings described in English and French, each traced to the code that reads it.
- [x] The guide's table (EN + FR) lists them.
- [x] Gaps found recorded in the roadmap (or none found, said in this ticket).
- [x] The ctld-tools suite, `ruff check` and `ruff format --check` green.

## Result

Each description traced to its reader: `CTLD_jtac.lua` (status section, lase/search loop, deconfliction, drone orbit), `CTLD_utils.lua` (target position string, screen log, ground test, spawn positions), `CTLD_beacon.lua` (refresh loop, map layer), `CTLD_crate.lua` (hover pickup, smoke auto-resume, radial crate placement), `CTLD_zone.lua` (LGZ_ radius, zone smoke refresh), `CTLD_troop.lua` / `CTLD_sceneManager.lua` (unload circle, scene rows and circles). None of the 21 was in the guide's table: all added in their sections (system, crates, distances, beacons, JTAC), EN + FR, with their defaults.

**Gap found** (recorded in `dev/roadmap.md`, "Balises — le calque de la carte n'est proposé par aucun menu"): `CTLDBeaconManager:toggleLayer` has no caller, so `beaconLayerEnabled`, `beaconIconRadius`, `beaconTextSize` and `beaconAutoRefreshLayer` act only through a mission script; their descriptions say so. pytest 430 passed, ruff clean.

## Blocked by

None — can start immediately.

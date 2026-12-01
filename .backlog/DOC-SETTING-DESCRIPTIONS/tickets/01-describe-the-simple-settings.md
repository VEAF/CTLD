# 01 — Describe the 21 simple settings, in ctld-tools and in the guide

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — DOC-SETTING-DESCRIPTIONS](../PRD.md). Stories 1, 2, 4 to 7, 9 and 10.

## What to build

- A `description: {en, fr}` in the settings schema for the 21 simple settings without one (`JTAC_jtacStatusF10`, `JTAC_laseIntervalSeconds`, `JTAC_location`, `JTAC_searchIntervalSeconds`, `JTAC_targetDeconfliction`, `beaconAutoRefreshLayer`, `beaconIconRadius`, `beaconLayerEnabled`, `beaconRefreshInterval`, `beaconTextSize`, `crateSpacing`, `debugScreenLogDuration`, `dynamicZoneRadius`, `enableAutoOrbitingFlyingJtacOnTarget`, `groundAglThreshold`, `hoverTime`, `maxDistanceFromCrate`, `smokeAutoResume`, `smokeAutoResumeInterval`, `smokeRefreshInterval`, `spawnDistanceInCircle`), each written from the code that reads it.
- A row in the mission maker's settings table (EN + FR) for each of them that is missing there, in its section, with its default.
- Any setting found dead or misnamed: described as it is, recorded in `dev/roadmap.md`.

## Acceptance criteria

- [ ] The 21 settings described in English and French, each traced to the code that reads it.
- [ ] The guide's table (EN + FR) lists them.
- [ ] Gaps found recorded in the roadmap (or none found, said in this ticket).
- [ ] The ctld-tools suite, `ruff check` and `ruff format --check` green.

## Blocked by

None — can start immediately.

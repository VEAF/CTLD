# DOC-SETTING-DESCRIPTIONS

**Status:** merged (PR #352). Compacted from `DOC-SETTING-DESCRIPTIONS/` on 2026-12-06; the ticket files live on in git history.

31 catalogue settings had no description in ctld-tools and most were missing from the guide's settings table. All described in EN + FR from the code that reads them; a guard test fails on any setting without a description.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-describe-the-simple-settings` | ✅ done (PR #352) | 01 — Describe the 21 simple settings, in ctld-tools and in the guide |
| `02-describe-the-lists-and-guard` | ✅ done (PR #352) | 02 — Describe the 10 lists, and a guard so that no setting lacks a description |

## PRD

## DOC-SETTING-DESCRIPTIONS — every setting described in ctld-tools and in the mission maker's guide

**Status:** ✅ merged (PR #352) — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: formalizes the `dev/roadmap.md` entry "ctld-tools — descriptions manquantes pour une trentaine de réglages".

### Problem Statement

ctld-tools shows each setting with a help text taken from the settings schema. 31 settings of the catalogue have none (recounted 2026-12-01): 21 simple settings (`JTAC_jtacStatusF10`, `JTAC_laseIntervalSeconds`, `JTAC_location`, `JTAC_searchIntervalSeconds`, `JTAC_targetDeconfliction`, `beaconAutoRefreshLayer`, `beaconIconRadius`, `beaconLayerEnabled`, `beaconRefreshInterval`, `beaconTextSize`, `crateSpacing`, `debugScreenLogDuration`, `dynamicZoneRadius`, `enableAutoOrbitingFlyingJtacOnTarget`, `groundAglThreshold`, `hoverTime`, `maxDistanceFromCrate`, `smokeAutoResume`, `smokeAutoResumeInterval`, `smokeRefreshInterval`, `spawnDistanceInCircle`) and 10 lists (`capabilitiesByType`, `extractableGroups`, `groundVehicleWeights`, `loadableGroups`, `logisticUnits`, `spawnableCrates`, `spawnableCratesModels`, `transportPilotNames`, `troopZones`, `wpZones`). A mission maker sees only their label. Most of them are also missing from the settings table of the mission maker's guide. Nothing prevents a new setting from arriving without a description: the schema coverage test checks the fields of the tables only.

### Solution

Every setting of the catalogue gets a description in English and French in the settings schema, written from the code that reads it; the settings missing from the guide's table get a row there; and a test fails when a setting of the catalogue has no description, so the gap cannot come back. A setting found not to do what its name says, or not to be read at all, is described as it is and recorded in the roadmap, not changed.

### User Stories

1. As a mission maker, I want every setting in ctld-tools to explain what it does, so that I can tune it without reading the code.
2. As a mission maker, I want the description in my interface language (English or French), so that I understand it.
3. As a mission maker, I want a list setting (crates, troop templates, zones, aircraft types…) to say what it holds, so that I know what an entry is.
4. As a mission maker, I want a description to say what the setting changes for the pilot or the mission, with its unit, so that I can pick a value.
5. As a mission maker, I want a description to tell the truth about what the engine does today, so that I am not misled by a setting's name.
6. As a mission maker, I want the settings table of the guide to list these settings too, so that the guide and the tool agree.
7. As a mission maker reading the French guide, I want the same rows in French, so that both guides are complete.
8. As a CTLD developer, I want a test to fail when a setting of the catalogue has no English or French description, so that a new setting cannot ship without one.
9. As a CTLD developer, I want each description written from the code that reads the setting, so that no description is invented.
10. As the project owner, I want any setting found dead or misnamed recorded in the roadmap, so that it can be fixed in its own lot.

### Implementation Decisions

- **Descriptions**: the 31 settings get a `description: {en, fr}` in the settings schema, next to their existing label. Each is written from the code that reads the setting (where it is read, what it changes, its unit), in the project's vocabulary. A list's description says what the list holds and what one entry is; the per-field help of six lists (`tableFields`) is unchanged.
- **Gaps found**: a setting that is not read, or does not do what its name says, is described as it is today; the gap is recorded in `dev/roadmap.md` with what the code shows. No engine change in this lot.
- **Families**: unchanged. These settings have no `group`; ctld-tools places them by their name's prefix or under "Other", which stays.
- **Guide**: each setting missing from the settings table of the mission maker's guide (EN + FR) gets a row in the section it belongs to (crates, troops, JTAC, beacons, zones, debug…), with its default and the same description. The duplication between the schema and the guide stays (the roadmap entry "générer les tableaux de config de la doc depuis le schéma" covers it).
- **Guard**: a ctld-tools test fails for every setting of the catalogue (`mm_facing` and `advanced`) whose schema entry lacks an English or a French description, naming the setting. No exception list.
- **No CHANGELOG entry**: only the schema read by ctld-tools, the guide and a test change; the engine does not.

### Testing Decisions

- **The guard test** is the proof: written first, red on the 31 settings (it names them), green once all are described. Prior art: the existing schema coverage test of the table fields.
- **ctld-tools suite** green, with `ruff check` and `ruff format --check`; the schema still loads (the YAML stays valid).
- **No live test**: the engine does not change.

### Out of Scope

- Fixing a dead or misnamed setting found on the way.
- Adding families (`group`) to these settings.
- Generating the guide's tables from the schema.
- Rewording existing descriptions.

### Further Notes

- Lot ID `DOC-SETTING-DESCRIPTIONS`, branch `feature/DOC-SETTING-DESCRIPTIONS`.
- The user asked on 2026-12-01 to chain the PRD, the tickets and their implementation without a quiz, up to the end of the lot.

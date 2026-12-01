# 02 — Describe the 10 lists, and a guard so that no setting lacks a description

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — DOC-SETTING-DESCRIPTIONS](../PRD.md). Stories 1 to 3, 6 to 10.

## What to build

- A guard test in the ctld-tools suite: it fails for every setting of the catalogue (`mm_facing` and `advanced`) whose schema entry lacks an English or a French description, naming the setting. Written first.
- A `description: {en, fr}` for the 10 lists without one (`capabilitiesByType`, `extractableGroups`, `groundVehicleWeights`, `loadableGroups`, `logisticUnits`, `spawnableCrates`, `spawnableCratesModels`, `transportPilotNames`, `troopZones`, `wpZones`): what the list holds and what one entry is, from the code that reads it.
- A row in the guide's settings table (EN + FR) for each list missing there.
- The roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [x] The guard test red first (naming the settings still undescribed), then green.
- [x] The 10 lists described in English and French; the guide's table lists them.
- [x] The ctld-tools suite, `ruff check` and `ruff format --check` green; roadmap updated.

## Result

The guard (`test_every_catalogue_setting_has_an_en_and_fr_description`, in the schema coverage test) was red on exactly the 10 lists, then green. Descriptions from their readers: `CTLD_player.lua` (a type without a `capabilitiesByType` entry is not a transport), `CTLD_core.lua` (extractable groups registered at start, late activation skipped), `CTLD_zone.lua` (legacy `troopZones` / `wpZones` loaded after the trigger-zone discovery, never overwriting; `logisticUnits` anchored zones of radius `maximumDistanceLogistic`, WARN on an unknown name), `CTLD_crate.lua` (crate model per carrying mode, its `size` for rows). Guide: four lists already had a row (`capabilitiesByType`, `extractableGroups`, `groundVehicleWeights`, `transportPilotNames`), left as they are; rows added for `loadableGroups` and `spawnableCratesModels`; `spawnableCrates`, `troopZones` and `wpZones` are covered by the "Where the rest is configured" table, where `logisticUnits` is now named too. No new gap found among the lists.

## Blocked by

- [01 — Describe the 21 simple settings](01-describe-the-simple-settings.md)

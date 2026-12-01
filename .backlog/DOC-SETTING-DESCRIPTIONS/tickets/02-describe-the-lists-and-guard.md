# 02 — Describe the 10 lists, and a guard so that no setting lacks a description

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — DOC-SETTING-DESCRIPTIONS](../PRD.md). Stories 1 to 3, 6 to 10.

## What to build

- A guard test in the ctld-tools suite: it fails for every setting of the catalogue (`mm_facing` and `advanced`) whose schema entry lacks an English or a French description, naming the setting. Written first.
- A `description: {en, fr}` for the 10 lists without one (`capabilitiesByType`, `extractableGroups`, `groundVehicleWeights`, `loadableGroups`, `logisticUnits`, `spawnableCrates`, `spawnableCratesModels`, `transportPilotNames`, `troopZones`, `wpZones`): what the list holds and what one entry is, from the code that reads it.
- A row in the guide's settings table (EN + FR) for each list missing there.
- The roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [ ] The guard test red first (naming the settings still undescribed), then green.
- [ ] The 10 lists described in English and French; the guide's table lists them.
- [ ] The ctld-tools suite, `ruff check` and `ruff format --check` green; roadmap updated.

## Blocked by

- [01 — Describe the 21 simple settings](01-describe-the-simple-settings.md)

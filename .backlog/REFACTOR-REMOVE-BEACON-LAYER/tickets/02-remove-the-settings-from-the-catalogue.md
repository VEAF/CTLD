# 02 — Remove its five settings from the catalogue (2.7.0)

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-BEACON-LAYER](../PRD.md). Stories 1 to 3, 8 and 9.

## What to build

- `beaconLayerEnabled`, `beaconIconRadius`, `beaconIconColor`, `beaconTextSize`, `beaconAutoRefreshLayer` leave the catalogue, the ctld-tools schema and the settings table of the mission maker's guide (EN + FR).
- Catalogue version 2.7.0 with its shape file; the defaults oracle and the ctld-tools version tests updated.
- The roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [ ] ctld-tools suite green (catalogue shape, oracle, version tests, description guard); `ruff check` and `ruff format --check` clean.
- [ ] busted green; a configuration that still carries the removed keys loads (a spec shows it).
- [ ] Guide (EN + FR) and roadmap updated.

## Blocked by

- [01 — Remove the beacon map layer from the engine](01-remove-the-layer-from-the-engine.md)

# 02 — Remove its five settings from the catalogue (2.7.0)

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-BEACON-LAYER](../PRD.md). Stories 1 to 3, 8 and 9.

## What to build

- `beaconLayerEnabled`, `beaconIconRadius`, `beaconIconColor`, `beaconTextSize`, `beaconAutoRefreshLayer` leave the catalogue, the ctld-tools schema and the settings table of the mission maker's guide (EN + FR).
- Catalogue version 2.7.0 with its shape file; the defaults oracle and the ctld-tools version tests updated.
- The roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [x] ctld-tools suite green (catalogue shape, oracle, version tests, description guard); `ruff check` and `ruff format --check` clean.
- [x] busted green; a configuration that still carries the removed keys loads (a spec shows it).
- [x] Guide (EN + FR) and roadmap updated.

## Result

Catalogue 2.7.0: the five keys out of `CTLD_config.yaml` and the schema; shape `2.7.0.json` (keys of 2.6.0 minus the five), oracle regenerated in the same layout, ctld-tools version tests moved to 2.7.0. Tests that used `beaconTextSize` as a representative integer key now use `aaLaunchers` / `beaconRefreshInterval`. The web app's colour editor, which served `beaconIconColor` only, is removed with its five strings (EN/FR parity kept); the generic positional editor stays. The `beaconRefreshInterval` label no longer says "layer" (it restarts transmissions). A new spec loads a 2.6.0 snapshot still setting `beaconLayerEnabled` and `beaconTextSize`: it loads, nothing else defaulted. busted 2167/0 in both orders, luacheck 0/0, pytest 431, vitest 209, `npm run check` clean, ruff clean. Guide rows removed (4 per language; `beaconIconColor` had none), roadmap pointer, CHANGELOG completed.

## Blocked by

- [01 — Remove the beacon map layer from the engine](01-remove-the-layer-from-the-engine.md)

# 01 — ctld-tools validates every DCS type a mission's configuration names

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-ASSET-CHECK-COMPANION](../PRD.md). Stories 1 and 6 (the coverage the companion gave).

## What to build

- ctld-tools' validation, with the same known set as today (datamine ∪ `modTypes`):
  - an unknown type in `loadableGroups[].componentTypes`, `aiZones[].vehicleTypes` or `capabilitiesByType[].loadableVehiclesRED/BLUE` is an **error**, naming the setting and the entry;
  - a key of `aiZones[].vehicleStock` (other than `All`) that is neither a known type nor an AA system name of the catalogue (the `_repairFor` values of its repair crates) is a **warning**, saying it must be a scene name if it is not a typo.
- Messages in English and French.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: each of the three error cases (unknown → error naming setting and entry; known and `modTypes` → nothing); the `vehicleStock` warning (unknown → warning; AA system name and `All` → nothing); the shipped catalogue validates clean.
- [x] The ctld-tools suite, `ruff check` and `ruff format --check` green; the web app's English/French parity test green if web strings are involved.

## Result

8 new tests (5 red first: no finding produced), then green. `validate.py` gains `_iter_config_types` / `_validate_config_types` (error `validate.config_type.unknown`) and `_validate_vehicle_stock_keys` (warning `validate.aizone.vehicle_stock_unknown`; AA system names taken from the catalogue's `_repairFor` values), both on the same known set (datamine ∪ `modTypes`). Troop template types are read as `[red, blue]` or `{1: red, 2: blue}`. One existing test used the key `Hummer`, absent from its minimal type set; it now uses a type of that set, its intent unchanged. Messages EN + FR (locale key parity test green). pytest 439, ruff clean, vitest 209. CHANGELOG *Added*.

## Blocked by

None — can start immediately.

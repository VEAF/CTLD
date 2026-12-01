# 01 — ctld-tools validates every DCS type a mission's configuration names

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-ASSET-CHECK-COMPANION](../PRD.md). Stories 1 and 6 (the coverage the companion gave).

## What to build

- ctld-tools' validation, with the same known set as today (datamine ∪ `modTypes`):
  - an unknown type in `loadableGroups[].componentTypes`, `aiZones[].vehicleTypes` or `capabilitiesByType[].loadableVehiclesRED/BLUE` is an **error**, naming the setting and the entry;
  - a key of `aiZones[].vehicleStock` (other than `All`) that is neither a known type nor an AA system name of the catalogue (the `_repairFor` values of its repair crates) is a **warning**, saying it must be a scene name if it is not a typo.
- Messages in English and French.

## Acceptance criteria

- [ ] Tests written first, failing for the right reason, then green: each of the three error cases (unknown → error naming setting and entry; known and `modTypes` → nothing); the `vehicleStock` warning (unknown → warning; AA system name and `All` → nothing); the shipped catalogue validates clean.
- [ ] The ctld-tools suite, `ruff check` and `ruff format --check` green; the web app's English/French parity test green if web strings are involved.

## Blocked by

None — can start immediately.

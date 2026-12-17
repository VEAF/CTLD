# 04 — Refresh the datamine and offer only aircraft in the aircraft list

Status: done · AFK · Blocked by: none · Stories: 19–24

## What to build

- The pinned `Quaggles/dcs-lua-datamine` reference moves from `dc7d15e` (DCS 2.9.26, 2026-05-01) to the latest commit
  at implementation time (`583a4df`, DCS 2.9.33.31054, 2026-12-09, or later). Both generated type lists are
  regenerated: ctld-tools' bundled list (with categories) and the CI lint's Lua list. A type the shipped catalogue uses
  that DCS renamed or removed is fixed in the catalogue here.
- ctld-tools' "add an aircraft type" list offers only the datamine categories Planes and Helicopters. Every other
  DCS-type field (crate unit, loadable vehicles, AI zone stocks…) keeps the full list, and validation keeps the full set
  (plus declared mod types). A mod aircraft is still typed by hand.

## Acceptance criteria

- [x] Tests first: the aircraft list holds only planes and helicopters while the crate type field keeps every type
  (web); the types endpoint exposes what the filter needs (pytest).
- [x] The regenerated lists still know every type the shipped catalogue uses (existing validation and type lint pass).
- [x] CHANGELOG `[Unreleased]` **Changed**: aircraft list filtered; DCS type data refreshed to the new DCS version.
- [x] Web build refreshed; `npm test`, type check, lint; ctld-tools pytest, `ruff check` + `ruff format --check`;
  `busted tests/ci/` (type lint) clean.

## Deviations

- This machine's git (2.16) has no `sparse-checkout`, so `gen_dcs_types.py` could not clone. The generator's own
  collect, render and write code was run unchanged on an empty-file mirror of `_G/db/Units` listed through the GitHub
  API at the pinned commit (the generator reads file names only). Run on the old pin, the same method gives exactly the
  committed 1143-type file. The generator itself is unchanged apart from its pin.
- No backend change: `/api/dcs-types` already gives each type's `spawnAs` (AIRPLANE, HELICOPTER or GROUND), which the
  web app filters on. A pytest now guards that this matches the Planes and Helicopters datamine categories.

## Result (2026-12-17)

- Pin `583a4df` (2026-12-09, DCS 2.9.33.31054): 1175 types (+32: 4 planes, 2 heliports, 26 vehicles and objects); none
  removed, none recategorised, so the shipped catalogue needed no change.
- Web: 234 tests passed (new ones red first); svelte-check 0 errors. ctld-tools: 498 passed; ruff clean.
  busted (type lint included): 2221 passing.

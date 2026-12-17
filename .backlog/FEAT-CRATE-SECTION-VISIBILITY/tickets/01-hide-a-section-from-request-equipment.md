# 01 — Hide a crate section from the F10 Request Equipment menu

Status: done · AFK · Blocked by: none · Stories: 1–8, 25–27

## What to build

A new catalogue setting, `hiddenCrateSections`, lists the **crate sections** kept out of the pilot's Request
Equipment menu. It is present in the default catalogue as an empty list; absent or empty hides nothing.

The Request Equipment menu builder skips a hidden section. In the same change it skips a section with nothing the
player can request: no crate at all, only the other coalition's crates, or only JTAC crates while JTAC drops are off
(today an empty submenu appears). Nothing else changes: a hidden section's crates are still found by weight, unpacked,
used by AA systems, scripts and preloaded crates; the Request JTAC Equipment menu keeps following `JTAC_dropEnabled`.

A name that matches no section is ignored: one line in dcs.log, nothing shown in the game. A CI check guarantees that
every name in the shipped catalogue's list is a section of its crate catalogue.

## Acceptance criteria

- [x] busted first, red for the right reason, on the F10 entries CTLD builds for a player (prior art: the existing
  Request Equipment menu specs):
  - [x] a hidden section has no submenu, the other sections are unchanged;
  - [x] an empty section, a section with only the other coalition's crates, a JTAC-only section with JTAC drops off:
    no submenu;
  - [x] an unknown hidden name: ignored, logged once;
  - [x] no setting: the same sections as today (minus empty submenus);
  - [x] a hidden section's crate is still found by its weight.
- [x] Catalogue: `hiddenCrateSections: []` in the default catalogue; `configVersion` 2.7.0 → 2.8.0;
  `tests/ci/data/catalogue_shapes/2.8.0.json` (ctld-tools `shape`); schema entry (group, description EN + FR).
- [x] CI guard: every name in the shipped catalogue's `hiddenCrateSections` is a section of its `spawnableCrates`.
- [x] CHANGELOG `[Unreleased]`: **Added** (`hiddenCrateSections`), **Changed** (empty Request Equipment submenus no
  longer shown).
- [x] Rebuild (`merge_CTLD.ps1`), `busted tests/ci/` (both file orders), luacheck clean on the changed files; ctld-tools
  pytest, `ruff check` + `ruff format --check` clean.

## Result (2026-12-17)

- busted: 2221 passing, in forward and reverse file order; the new spec (7 tests) was red first for the right reasons
  (hidden and empty sections shown, unknown name not logged).
- ctld-tools: 496 passed; ruff check and ruff format --check clean. The CI guard lives in `test_catalogue_truth.py`.
- luacheck `src/CTLD_crate.lua`: 0 warnings. Build OK, no BOM.

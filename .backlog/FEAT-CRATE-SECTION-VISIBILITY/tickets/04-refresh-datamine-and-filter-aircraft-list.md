# 04 — Refresh the datamine and offer only aircraft in the aircraft list

Status: ready · AFK · Blocked by: none · Stories: 19–24

## What to build

- The pinned `Quaggles/dcs-lua-datamine` reference moves from `dc7d15e` (DCS 2.9.26, 2026-05-01) to the latest commit
  at implementation time (`583a4df`, DCS 2.9.33.31054, 2026-12-09, or later). Both generated type lists are
  regenerated: ctld-tools' bundled list (with categories) and the CI lint's Lua list. A type the shipped catalogue uses
  that DCS renamed or removed is fixed in the catalogue here.
- ctld-tools' "add an aircraft type" list offers only the datamine categories Planes and Helicopters. Every other
  DCS-type field (crate unit, loadable vehicles, AI zone stocks…) keeps the full list, and validation keeps the full set
  (plus declared mod types). A mod aircraft is still typed by hand.

## Acceptance criteria

- [ ] Tests first: the aircraft list holds only planes and helicopters while the crate type field keeps every type
  (web); the types endpoint exposes what the filter needs (pytest).
- [ ] The regenerated lists still know every type the shipped catalogue uses (existing validation and type lint pass).
- [ ] CHANGELOG `[Unreleased]` **Changed**: aircraft list filtered; DCS type data refreshed to the new DCS version.
- [ ] Web build refreshed; `npm test`, type check, lint; ctld-tools pytest, `ruff check` + `ruff format --check`;
  `busted tests/ci/` (type lint) clean.

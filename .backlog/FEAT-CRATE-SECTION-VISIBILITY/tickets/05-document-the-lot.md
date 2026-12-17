# 05 — Document the lot

Status: ready · AFK · Blocked by: 01, 02, 03, 04 · Stories: 22, 27, 28

## What to build

EN + FR for every published page:

- mission maker — crate catalogue page: hiding a section from the F10 menu, emptying a section, empty sections not
  shown; configuration page: `hiddenCrateSections` in the settings table; ctld-tools page: folding, the aircraft list
  limited to planes and helicopters, how to add a mod aircraft (declare it as a mod type, then type its exact type id);
- pilot — crates page: the Request Equipment menu shows only the sections available to the pilot;
- developer — crates subsystem page: the menu builder's skip rules and the CI guard; `tools/dcs-data/README.md`: the new
  pin;
- README: the donation link becomes `https://buymeacoffee.com/veaf_zip`;
- `dev/roadmap.md`: a runtime function to hide or show a crate section during a mission.

## Acceptance criteria

- [ ] Pages above updated, EN and FR say the same thing, no FR/EN mixing within a sentence.
- [ ] `mkdocs build --strict` clean.
- [ ] CHANGELOG `[Unreleased]` **Fixed**: the README donation link.

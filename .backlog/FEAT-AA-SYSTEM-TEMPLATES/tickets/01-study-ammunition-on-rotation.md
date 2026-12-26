# 01 — Study: keep the ammunition level when a site is respawned

Status: moved to the roadmap (2026-12-26) · Stories: 18

Taken out of this lot with ticket 05: see "AA system — re-orient a deployed site" in `dev/roadmap.md`.

## What to build

- In a live mission, read each unit's ammunition of a deployed AA site (for example `Unit.getAmmo`) after some
  missiles were fired.
- Check whether a respawned unit can be given that level (spawn data, a command, or another engine call), so that a
  rotation leaves the site with the same resources.
- Record the result, measured or not found, in this ticket; then ask the maintainer what to do if it is impossible
  (for example refuse the rotation while the site is not full, or accept the gap).

## Acceptance criteria

- [ ] Reading measured in game on at least the Patriot and the HAWK.
- [ ] Imposing a level: measured working, or measured impossible with what was tried.
- [ ] The maintainer's decision recorded here before ticket 05 handles ammunition.

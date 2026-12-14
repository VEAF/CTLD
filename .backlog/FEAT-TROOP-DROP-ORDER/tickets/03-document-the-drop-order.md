# 03 — Document the drop order and the waypoint zones on every drop

Status: ready · AFK · Blocked by: 01 · Stories: 14–16

## What to build

The documentation, EN + FR, matches the game:

- mission-maker zones page, waypoint zones: they act on every drop (ground unload, fast-rope, **parachute**, AI
  transport, scripted spawn) of a template whose drop order is the default; `zoneOnly` sends a group to the nearest
  waypoint zone wherever it lands; `enemyOnly` ignores them; link to the drop order;
- mission-maker configuration page: `dropOrder` on a troop template, its three values, the default, what happens when
  nothing fits, and where to set it in ctld-tools;
- developer troops page: the drop order, its aliases, where it is read on each drop path and how it is carried aboard.

## Acceptance criteria

- [ ] The three pages above updated, EN and FR, with no FR/EN mixing within a sentence.
- [ ] The zones page no longer says waypoint zones act only on a ground drop or a fast-rope.
- [ ] `mkdocs build --strict` (or the CI docs build) passes.
- [ ] CHANGELOG `[Unreleased]`: **Fixed** entry — the zones page now mentions the parachute.

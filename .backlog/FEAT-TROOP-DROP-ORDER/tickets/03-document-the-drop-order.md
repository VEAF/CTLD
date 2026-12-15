# 03 — Document the drop order and the waypoint zones on every drop

Status: done · AFK · Blocked by: 01 · Stories: 14–16

## What to build

The documentation, EN + FR, matches the game:

- mission-maker zones page, waypoint zones: they act on every drop (ground unload, fast-rope, **parachute**, AI
  transport, scripted spawn) of a template whose drop order is the default; `zoneOnly` sends a group to the nearest
  waypoint zone wherever it lands; `enemyOnly` ignores them; link to the drop order;
- mission-maker configuration page: `dropOrder` on a troop template, its three values, the default, what happens when
  nothing fits, and where to set it in ctld-tools;
- developer troops page: the drop order, its aliases, where it is read on each drop path and how it is carried aboard.

## Acceptance criteria

- [x] The three pages above updated, EN and FR, with no FR/EN mixing within a sentence.
- [x] The zones page no longer says waypoint zones act only on a ground drop or a fast-rope.
- [x] `mkdocs build --strict` (or the CI docs build) passes.
- [x] CHANGELOG `[Unreleased]`: **Fixed** entry — the zones page now mentions the parachute.

## Also updated

- Mission-maker configuration page: "A dropped group on the march" and the animated parachute section pointed at the
  old template task; they now point at the drop order.
- Developer zones and crates pages (EN + FR): the mentions of the old template task (`Feature I`, "which is live").
- `docs/assets/troops_transport_flows.svg` (shown on the pilot troop transport pages): its "Feature I" note, in French
  in an English diagram, is now an English drop order note.

- At the user's request after the live check (2026-12-15): the zones page (EN + FR) says which point is checked
  against the waypoint zones on each kind of drop — for a parachuted group, where its first soldier lands (the group's
  position; the behaviour is kept) — and gives the default sequence with its settings and fallbacks in a new
  subsection, "What a dropped group does by default"; the configuration page links to it. The doc comment of
  `spawnGroupAtPoint` no longer mentions the template task.

## Result (2026-12-15)

- `mkdocs build --strict` (docs/requirements.txt, Python 3.14, temporary venv): exit 0, no warning but mkdocs-material's
  end-of-life notice. The new anchors exist in both languages: `#the-drop-order-of-a-troop-template` (mission-maker
  configuration) and `#the-drop-order-of-a-dropped-group` (developer troops); the FR zones page links to the first.

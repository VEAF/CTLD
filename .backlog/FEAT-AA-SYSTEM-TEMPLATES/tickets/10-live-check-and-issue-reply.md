# 10 — Live check in DCS and reply on issue #391

Status: in progress · HITL · Blocked by: 01-09 · Stories: all

## What to build

- Live scenarios: Patriot and HAWK unpacked at two headings, an extra radar set (cover the circle), re-orientation
  entries, an AI delivery; tier per scenario; run through the HTTP runner.
- The maintainer's own flight check.
- A reply on VEAF/CTLD#391 drafted for the maintainer's approval before posting.

## Acceptance criteria

- [x] Scenarios pass in live DCS; results recorded here.
- [x] The maintainer's go recorded.
- [ ] Reply approved and posted.

## Live results (2026-12-27, DCS 2.9, single player, a copy of Test_CTLDNEXT_01.miz)

- `tests/dcs/noPlayer/scenario_aa_templates_layout.lua` (auto): PASS 77/77 on the rebuilt engine. An earlier run
  failed 1/77 (two Patriot units on the same spot with two crate sets): extra units now keep the minimum spacing from
  every element, fixed in the engine and in ctld-tools.
- `tests/dcs/noPlayer/scenario_aa_templates_unpack.lua` (auto-check): Patriot and HAWK unpacked from crates at two
  headings each, PASS 68/68.
- `tests/dcs/pilotPassive/scenario_mt14_ai_aa_system.lua` (auto-slow): AI delivery of a HAWK, PASS (steps 1-4).
- Maintainer's go: the six layouts validated in game (ticket 08). The real flight test is done after the merge by a
  friend of the maintainer, not before.
- The re-orientation entries were moved to the roadmap with tickets 01 and 05.
- Ticket 13 (zone defence axis): `tests/dcs/noPlayer/scenario_aa_ai_zone_axis.lua` PASS 14/14 (a convention-named zone
  and a free-named zone); MT-14 with the zone axis 270: the delivered site's first launcher at 270.0 magnetic.
- After the leftover-crate fix, on the rebuilt engine: layout PASS 77/77, unpack PASS 68/68, zone axis PASS 14/14.

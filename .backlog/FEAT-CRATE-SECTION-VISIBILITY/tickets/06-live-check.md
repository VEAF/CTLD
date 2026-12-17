# 06 — Live check in DCS and in ctld-tools

Status: done (issue reply after the merge) · HITL · Blocked by: 01, 02, 04 · Stories: 6, 19, 20, 29

## What to build

- An automatic scenario (`tests/dcs/`, from the template, run through the HTTP runner, never the MCP tool): hide one
  crate section, empty another, rebuild the Request Equipment menu of a transport standing in a logistics zone, read
  the F10 menu tree (hidden and empty sections absent, the others present), then restore the configuration and the
  menu. Nothing is spawned near the user's aircraft.
- The user's visual check of the F10 Request Equipment menu from their own helicopter.
- The user's check in ctld-tools: the "add an aircraft type" list offers only planes and helicopters, and a crate's DCS
  type field still offers the full list.
- After the merge: a reply to issue VEAF/CTLD#380 (EN) drafted, posted only once the user approves its text.

## Acceptance criteria

- [x] Scenario PASS, cleanup verified; result recorded here.
- [x] The user's F10 and ctld-tools checks recorded here.
- [ ] Issue reply drafted for approval.

## Result (2026-12-17)

- `tests/dcs/noPlayer/scenario_crate_section_visibility.lua` (tier auto), through the HTTP runner on
  Test_CTLDNEXT_01.miz: **PASS 6/6**. It reads the section submenus the real builder adds for a BLUE UH-1H at the
  centre of LGZ_log1_B: default, one section hidden, its crates still found by weight, one section emptied, Drone
  absent with JTAC drops off, an unknown hidden name ignored and logged once. Settings, catalogue tables and the
  menu manager restored; nothing spawned.
- The user's F10 check from slot uh2 in LGZ_log1_B, with "SAM long range" hidden for that session: the section is
  gone, the seven others are listed, none empty.
- The user's ctld-tools check: the "add an aircraft type" list holds aircraft only; fold arrows on the Mission data
  panels and the crate sections; the "Hide on F10 menu" box and the red cross; emptying SAM mid range asked for
  confirmation (21 crates) and left the section empty with its add button. The crate type field keeps the full list
  (covered by a web test).
- Their remark: the other Mission data lists have no "empty" cross. Out of this lot (crate sections only): noted in
  `dev/roadmap.md`.

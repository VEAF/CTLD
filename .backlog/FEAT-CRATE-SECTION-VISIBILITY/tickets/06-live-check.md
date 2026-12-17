# 06 — Live check in DCS and in ctld-tools

Status: ready · HITL · Blocked by: 01, 02, 04 · Stories: 6, 19, 20, 29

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

- [ ] Scenario PASS, cleanup verified; result recorded here.
- [ ] The user's F10 and ctld-tools checks recorded here.
- [ ] Issue reply drafted for approval.

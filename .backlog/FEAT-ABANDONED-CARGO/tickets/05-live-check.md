# 05 - Live check in DCS

Status: done | HITL | Blocked by: 01, 02, 03

## What to build

Single player, maintainer flying, test mission copy: crates, a vehicle and troops abandoned on the ground with
the option on then off, and once in flight. Then ask the issue reporter to check multiplayer and multi-crew.

## Acceptance criteria

- [x] Kept items found beside the aircraft and loadable; lost items gone, none at the map origin.
- [ ] Pull request states what was not checked (dedicated server, multi-crew).

## Result (2026-12-27, DCS 2.9.34, single player, UH-1H and C-130J-30)

- Option on, on the ground: crates (F10 and DCS cargo), a DCS-loaded vehicle and troops put down beside the aircraft;
  in an extraction zone the troops counted towards its objective.
- Option on, in flight: crate and troops destroyed.
- Option off, on the ground: DCS-loaded vehicle and crate destroyed.
- Found and changed: kept vehicles and troops marched off; they now stay put (troops re-checked: speed 0).
- Not checked in game: reloading a kept item, a vehicle put down after the no-march change, F10-loaded vehicle,
  crash, slingload, dedicated server, multi-crew.

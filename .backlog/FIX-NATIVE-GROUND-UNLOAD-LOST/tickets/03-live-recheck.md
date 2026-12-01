# 03 — Live recheck with 5 crates

**Status:** ✅ done (PR #339) · **Type:** HITL (the user flies the C-130J-30, mission reloaded on the new build)

## Parent

[PRD — FIX-NATIVE-GROUND-UNLOAD-LOST](../PRD.md), issue [#332](https://github.com/VEAF/CTLD/issues/332). Stories 1 to 3, 6, 7, 10 and 20.

## What to build

The fixes checked in a running mission, as in ticket 01 but with 5 crates: the same spawn through the Request Equipment code path with damage checks, the user's tablet load, flight, ground unload, then a reload of some crates and a slot exit, with the observer running.

The result is recorded in this ticket with the log lines. After the merge, issue #332 is answered with what was measured and what changed, and closed.

## Acceptance criteria

- [x] Each unloaded crate is released ("DCS native UNLOAD", the pilot's message) and offered in Unpack.
- [x] Every crate left aboard at the slot exit gets a log line naming it.
- [x] Nothing the scenario created is left in the mission afterwards.
- [x] Issue #332 is answered and closed with a comment (once the PR is merged): 2026-12-01.

## Result (2026-12-01, `Test_CTLDNEXT_01.miz` reloaded on the new build, single player, the user flying `c130-1`): PASS

- **Spawn:** 5 Humvee TOW crates, Request Equipment positions, `DONE 5 crate(s), no damage`.
- **Load, flight, ground unload:** 5 `DCS native LOAD`; `TAKEOFF` 23:52:41, `LAND` 23:58:00; 5 `DCS native UNLOAD —
  inFlight=false` from 23:58:54 to 23:59:01. The 5 crates `landed` and on the ground for CTLD; the user unpacked them
  into a Humvee TOW from the F10 menu, then packed it back into 5 crates.
- **Slot exit:** 2 of the packed crates reloaded through the tablet (`TOW_18`, `TOW_21`), then `leave unit=c130-1` at
  00:02:06 and `DCS native UNLOAD (transport lost)` for both at 00:02:11.
- **The new paths:** `rebound by name` 0 times, `left the on-board list` warning 0 times, `held=NO` 0 times: as in
  ticket 01, DCS kept every crate's object in single player, so the new lines stay silent here; they are covered by the
  busted specs and are meant for the server case.
- **Cleanup:** the 5 remaining crates removed, the observer stopped.

## Blocked by

- [02 — Never lose a native crate in silence](02-never-lose-a-native-crate-in-silence.md)

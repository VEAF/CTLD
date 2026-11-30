# 03 — Live recheck with 5 crates

**Status:** ⬜ ready · **Type:** HITL (the user flies the C-130J-30, mission reloaded on the new build)

## Parent

[PRD — FIX-NATIVE-GROUND-UNLOAD-LOST](../PRD.md), issue [#332](https://github.com/VEAF/CTLD/issues/332). Stories 1 to 3, 6, 7, 10 and 20.

## What to build

The fixes checked in a running mission, as in ticket 01 but with 5 crates: the same spawn through the Request Equipment code path with damage checks, the user's tablet load, flight, ground unload, then a reload of some crates and a slot exit, with the observer running.

The result is recorded in this ticket with the log lines. After the merge, issue #332 is answered with what was measured and what changed, and closed.

## Acceptance criteria

- [ ] Each unloaded crate is released ("DCS native UNLOAD", the pilot's message) and offered in Unpack.
- [ ] Every crate left aboard at the slot exit gets a log line naming it.
- [ ] Nothing the scenario created is left in the mission afterwards.
- [ ] Issue #332 is answered and closed with a comment (once the PR is merged).

## Blocked by

- [02 — Never lose a native crate in silence](02-never-lose-a-native-crate-in-silence.md)

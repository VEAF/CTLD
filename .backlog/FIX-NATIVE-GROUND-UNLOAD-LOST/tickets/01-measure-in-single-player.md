# 01 — Measure a tablet ground unload and a slot exit in single player

**Status:** ⬜ ready · **Type:** HITL (the user flies the C-130J-30)

## Parent

[PRD — FIX-NATIVE-GROUND-UNLOAD-LOST](../PRD.md), issue [#332](https://github.com/VEAF/CTLD/issues/332). Stories 16 to 18.

## What to build

A measurement of what DCS and CTLD do when CTLD crates go through the C-130J-30 loadmaster tablet, flown by the user alone, in single player, in the shared test mission at Batumi. No CTLD code changes.

- **The observer** (the existing native carry observer, extended) logs every second: the aircraft's on-board list; for each crate, its CTLD state, whether the DCS object CTLD holds exists, whether an object of the same name exists and where, and the crate's offset in the aircraft's frame, read from the list entry.
- **The crates:** 18 crates of 1000 kg from the catalogue (checked in the catalogue first), spawned by the same code as the F10 Request Equipment menu, never at positions chosen by the script. The aircraft is parked, engines off, on a clear spot, the user in external view. Batches of 5 with a pause; after each batch, no crate destroyed and the aircraft undamaged, else stop at once.
- **The flight:** the user loads the crates through the tablet, takes off, lands elsewhere, unloads them on the ground through the tablet, reloads 3 crates, then leaves the slot with the aircraft on the ground. No scripted destruction, no gravity extraction.
- **The findings**, recorded in this ticket with the log lines: for each phase, what the list, the objects and CTLD did; in particular whether a crate left the list while the object CTLD held was gone, whether an object of the same name came back, whether DCS kept unloaded crates on the list, and what the crates' offsets did between load and unload. If CTLD followed everything, it is recorded as **not reproduced in single player**.

## Acceptance criteria

- [ ] The spawn of 18 crates went through the Request Equipment code path, in batches, with no damage (or was stopped at the first damage, recorded).
- [ ] The observer's lines cover the load, the flight, the ground unload and the slot exit.
- [ ] The findings answer: crate objects kept or re-created; crates kept on the list after unload or not; offsets at load and after unload; what CTLD logged.
- [ ] Whether the conditional ground-only position check (ticket 04) is needed is decided from these findings.
- [ ] Nothing the scenario created is left in the mission afterwards.

## Blocked by

None — can start immediately.

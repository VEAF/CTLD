# 01 — Measure a tablet ground unload and a slot exit in single player

**Status:** ✅ done (PR #339) · **Type:** HITL (the user flies the C-130J-30)

## Parent

[PRD — FIX-NATIVE-GROUND-UNLOAD-LOST](../PRD.md), issue [#332](https://github.com/VEAF/CTLD/issues/332). Stories 16 to 18.

## What to build

A measurement of what DCS and CTLD do when CTLD crates go through the C-130J-30 loadmaster tablet, flown by the user alone, in single player, in the shared test mission at Batumi. No CTLD code changes.

- **The observer** (the existing native carry observer, extended) logs every second: the aircraft's on-board list; for each crate, its CTLD state, whether the DCS object CTLD holds exists, whether an object of the same name exists and where, and the crate's offset in the aircraft's frame, read from the list entry.
- **The crates:** 18 crates of 1000 kg from the catalogue (checked in the catalogue first), spawned by the same code as the F10 Request Equipment menu, never at positions chosen by the script. The aircraft is parked, engines off, on a clear spot, the user in external view. Batches of 5 with a pause; after each batch, no crate destroyed and the aircraft undamaged, else stop at once.
- **The flight:** the user loads the crates through the tablet, takes off, lands elsewhere, unloads them on the ground through the tablet, reloads 3 crates, then leaves the slot with the aircraft on the ground. No scripted destruction, no gravity extraction.
- **The findings**, recorded in this ticket with the log lines: for each phase, what the list, the objects and CTLD did; in particular whether a crate left the list while the object CTLD held was gone, whether an object of the same name came back, whether DCS kept unloaded crates on the list, and what the crates' offsets did between load and unload. If CTLD followed everything, it is recorded as **not reproduced in single player**.

## Acceptance criteria

- [x] The spawn of 18 crates went through the Request Equipment code path, in batches, with no damage (or was stopped at the first damage, recorded).
- [x] The observer's lines cover the load, the flight, the ground unload and the slot exit.
- [x] The findings answer: crate objects kept or re-created; crates kept on the list after unload or not; offsets at load and after unload; what CTLD logged.
- [x] Whether the conditional ground-only position check (ticket 04) is needed is decided from these findings.
- [x] Nothing the scenario created is left in the mission afterwards.

## Result (2026-11-30 / 12-01, `Test_CTLDNEXT_01.miz`, single player, the user flying `c130-1`): not reproduced

Tools: `tests/dcs/dev/diag/diag_spawn_test_crates_c130.lua` (new) and `diag_native_carry_observer.lua` (extended),
injected with the HTTP probe.

- **Spawn.** 18 crates of 1000 kg (5 Humvee TOW, 4 Abrams, 3 LAV-25, 3 Humvee MG, 3 MRAP) at the positions of one
  Request Equipment set of 18 for this aircraft (`rear` plan, 11.3 m, one row behind the ramp), in four batches:
  `DONE 18 crate(s), no damage` (aircraft life 100 throughout).
- **Load.** The tablet took 15 crates, then the hold was full (two columns forward, one column aft, up to the ramp;
  33,070 lb). 15 `DCS native LOAD` lines, one per crate. DCS places loaded crates in pairs, 1.5 m apart, from 9 m
  forward of the aircraft's origin, at floor level (`@(9.0,-3.0,±)`, then 7.5, 6.0…).
- **Ground unload without a flight** (the controls were blocked, unrelated): 15 of 15 `DCS native UNLOAD —
  inFlight=false`, each within a second of the tablet's `unload_unit` request; the list emptied with them.
- **Slot exit with 3 crates aboard** (LAV-25 34, Humvee MG 37 and 40): `CTLDPlayerManager: leave unit=c130-1` at
  22:48:41, then `DCS native UNLOAD (transport lost)` for the 3 crates at 22:48:48; they are back on the ground in
  CTLD, with their own objects.
- **Flight** (5 crates: 3 Abrams, 2 Humvee TOW): `TAKEOFF` 23:29:28, `LAND` 23:35:38. Throughout the flight the 5 crates
  stayed on the list at the same place in the hold (offsets unchanged to the half metre). Ground unload after the
  flight: 5 of 5 `DCS native UNLOAD`, 1 to 4 s after each request (the first one after 199 "Dropped" retries by
  DCS, as in October).
- **Crate objects.** In every phase the object CTLD holds existed and was the object of that name (`held=yes`,
  `byName=same`): `held=NO` 0 times, `byName=OTHER` 0 times. DCS never re-created or removed a crate's object, and never
  kept a crate on the list after it left.

**Conclusion.** The server's failure does not reproduce in single player, flight included. The remaining differences
are the dedicated server with a client-piloted aircraft, and a crash (replaced here by a slot exit). The fixes of
ticket 02 ship as planned: on the server they will name every crate CTLD would otherwise lose in silence, and rebind
it when DCS re-created its object. **Ticket 04 is not needed**: no crate stayed listed after leaving; the idea goes to
the roadmap with these figures. Cleanup: the 18 test crates removed, the observer stopped.

## Blocked by

None — can start immediately.

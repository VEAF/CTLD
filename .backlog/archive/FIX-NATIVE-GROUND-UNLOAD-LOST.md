# FIX-NATIVE-GROUND-UNLOAD-LOST

**Status:** merged (PR #339). Compacted from `FIX-NATIVE-GROUND-UNLOAD-LOST/` on 2026-12-06; the ticket files live on in git history.

Issue #332 (VMCT): crates unloaded on the ground through the C-130J-30 loadmaster tablet stayed loaded in CTLD and could not be unpacked; 28 of 32 tablet-loaded crates never produced another log line. Measure first in single player, then a crate whose carrier is gone, or whose name left the on-board list, is always resolved with a log line, rebound by name when DCS re-created it.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-measure-in-single-player` | ✅ done (PR #339) (PR #339) | 01 — Measure a tablet ground unload and a slot exit in single player |
| `02-never-lose-a-native-crate-in-silence` | ✅ done (PR #339) (PR #339) | 02 — Never lose a native crate in silence: carrier gone, and name gone from the list |
| `03-live-recheck` | ✅ done (PR #339) (PR #339) | 03 — Live recheck with 5 crates |

## PRD

## FIX-NATIVE-GROUND-UNLOAD-LOST — crates unloaded on the ground through the C-130J-30 loadmaster tablet never come back to CTLD

**Status:** ✅ done (PR #339) — decisions taken in the grill of 2026-11-30 (below).

GitHub issue [#332](https://github.com/VEAF/CTLD/issues/332), reported by veaf-Sharko for VMCT (VMCT 6.37.0, CTLD 2.0.0-rc17; same native release pass on `develop` 2.1.0).

### Problem Statement

On the VMCT dedicated server, a pilot flying a C-130J-30 loaded CTLD crates through the loadmaster tablet, landed elsewhere and unloaded them on the ground through the tablet. The crates showed up half outside the aircraft, absent from the F10 map and still listed on the tablet. None of them could be unpacked: CTLD never saw them leave the aircraft and kept them loaded, and Unpack never lists a loaded crate. On one flight, 21 crates (Abrams, Avenger, FOB and FARP crates) were lost to the mission that way. Over two days on the same slot, 28 of the 32 crates loaded through the tablet never produced another CTLD log line after their load line. When the aircraft crashed with crates aboard, only some of them got the "transport lost" line (3 of 5 on 2026-11-20, none on 2026-11-21). The in-flight release of one crate through the tablet worked the same day.

Why the log says nothing: CTLD's native release pass only looks at a loaded crate whose DCS object it holds still exists. The reset when the carrier disappears sits behind the same condition. A crate whose DCS object no longer exists, for whatever reason, is therefore never released, never reset, and never named again in the log; the sweep of destroyed crates only covers crates on the ground.

What is not known: why the server behaved differently from our own live test of 2026-10-01, in single player, where the same aircraft loaded and unloaded CTLD crates through the tablet and CTLD followed every unload (one crate about 5 s late, because the pass waits for the crate's object to exist again; the risk that DCS re-creates an object under a new identity was flagged then). The server case differs by a dedicated server with a client-piloted aircraft, many crates (22) and crashes.

### Solution

First, measure. The user flies the C-130J-30 alone, in single player, through a tablet load and ground unload of 18 crates and a slot exit with crates aboard, while an observer records what DCS and CTLD do every second.

Then, whatever the measurement shows, CTLD never loses a crate in silence any more:

- **When the carrier is gone** (destroyed, crashed, or its pilot left the slot), every crate it held leaves the loaded state with a log line: put back on the ground if its object exists, rebound to an object of the same name if DCS re-created it, or removed from tracking if nothing of that name exists.
- **When a crate has left its carrier's on-board list** but the object CTLD holds is gone, CTLD looks for an object of the same name: if there is one, the crate is rebound to it and released as an ordinary ground unload (the pilot's message, the unload event, offered in Unpack); if there is none, CTLD keeps looking and, after 10 s, says so once with a warning.

A third case, DCS keeping the crates on the on-board list after they were unloaded, cannot be seen from the list. A per-crate check of the crate's place in the aircraft, on the ground only, is considered, and decided only once the measurement shows whether that case happens.

Finally, a live recheck with the fixes, and the issue answered.

### User Stories

1. As a C-130J-30 pilot who unloads CTLD crates on the ground through the loadmaster tablet, I want each crate to come back to CTLD, so that I can unpack it.
2. As that pilot, I want the usual "Crate unloaded (DCS native)" message for each crate, so that I know CTLD followed the unload.
3. As that pilot, I want the unloaded crates offered in Unpack Crate, so that I can build the vehicle, the FOB or the FARP I flew in.
4. As a pilot unloading many crates in a row, I want every one of them followed, so that none is lost in a long unload.
5. As a pilot whose crate DCS has re-created under a new object, I want CTLD to find it again by its name, so that the crate stays usable.
6. As a pilot whose aircraft is destroyed with crates aboard, I want every crate it held to leave CTLD's loaded state, so that CTLD does not keep crates no aircraft carries.
7. As a pilot who leaves the slot with crates aboard, I want the same, so that leaving does not strand crates in CTLD.
8. As a mission maker, I want a crate whose carrier is gone and whose object still exists to be put back on the ground where it lies, so that it can be picked up again.
9. As a mission maker, I want a crate whose carrier is gone and whose object no longer exists to be removed from tracking, so that it does not count for a crate that is not in the world.
10. As a server operator, I want one log line naming each crate in every one of these cases, so that no crate disappears from the log in silence.
11. As a server operator, I want a single warning per crate when a crate has left its carrier's list and no object of its name exists after 10 s, so that the anomaly shows without flooding the log.
12. As a server operator, I want a crate in that state kept loaded while its carrier exists, so that a late re-appearance of its object is still caught.
13. As a pilot, I want an ordinary unload, whose object comes back after a few seconds, to produce no warning, so that a normal delay is not reported as a fault.
14. As a pilot, I want the in-flight release through the tablet to keep working as today, so that the fix does not break airdrops.
15. As a pilot of a type that converts native loads to CTLD crates, I want that conversion unchanged, so that the fix does not change the UH-1H or CH-47F paths.
16. As the project owner, I want to see, from a measurement in single player, what the on-board list and the crate objects do through a tablet ground unload and a slot exit, so that the fixes rest on facts.
17. As the project owner flying the test, I want the 18 crates spawned by the same code as Request Equipment, in batches, with the aircraft parked and checked after each batch, so that the test cannot destroy my aircraft.
18. As the project owner, I want to know whether DCS keeps unloaded crates on the on-board list, so that the per-crate position check is decided on facts.
19. As a mission maker reading the crates catalogue, I want the per-type native cargo table to say what is verified for a ground unload through the tablet, so that I know what to expect.
20. As the VMCT maintainers, I want the issue answered with what was measured and what changed, so that we know what to look for on our server.

### Implementation Decisions

- **Three steps:** a measurement (ticket 01), the fixes (ticket 02), a live recheck (ticket 03).
- **The measurement**, in single player, the user being the only pilot, in the shared test mission at Batumi:
  - the user's C-130J-30 parked, engines off, on a clear spot, the user in external view;
  - 18 crates of 1000 kg from the catalogue (20 would exceed the C-130J-30's payload of about 19 t; the weights are checked in the catalogue before choosing), spawned by the **same code as the F10 Request Equipment menu** (the near-hull spawn plan validated live in an earlier lot), never at positions chosen by the script, because crates spawned by script 5 to 10 m from the user's C-130 caused a chain explosion on 2026-09-16; in batches of 5 with a pause, checking after each batch that no crate was destroyed and the aircraft is undamaged, and stopping at the first damage;
  - the user loads them through the tablet, takes off, lands elsewhere, unloads them on the ground through the tablet, then reloads 3 crates and leaves the slot with the aircraft on the ground; no scripted destruction, no gravity extraction;
  - the existing native carry observer is extended to log, every second: the aircraft's on-board list; for each crate, its CTLD state, whether the object CTLD holds exists, whether an object of the same name exists and where, and the crate's offset in the aircraft's frame (read from the list entry, which answers its position) at load, in flight and after the unload;
  - the result is recorded in the ticket. If the failure does not reproduce, it is recorded as **not reproduced in single player** and the fixes ship anyway: they at least make the cause show in the server's log. A local dedicated server stays possible later; it does not block the lot.
- **Carrier gone** — its unit no longer exists for DCS (crash, destruction, the pilot leaving the slot) — is checked first, for every crate in native carry, whatever the state of the crate's object:
  - the object CTLD holds exists: the crate goes back to the ground where it lies, as today ("transport lost");
  - it does not, but an object of the crate's name exists: the crate is rebound to it and goes back to the ground at its position, with its own INFO line;
  - nothing of that name exists: the crate is removed from tracking with an INFO line, as the sweep already does for a destroyed crate on the ground; no new event.
- **Carrier present, the crate's name has left its on-board list** (a list read in this pass; an unreadable list releases nothing, as today):
  - the object CTLD holds exists: ordinary release, as today;
  - it does not, but an object of the crate's name exists: the crate is rebound to it and released as an ordinary ground unload at its position — same pilot message, same unload event with the native method, offered in Unpack — plus an INFO line saying it was rebound by name;
  - nothing of that name exists: the crate stays loaded and CTLD keeps looking on every pass; after 10 s, one WARN per crate says that it left the carrier's list and no object of that name exists. It is never removed from tracking while its carrier exists; if the carrier disappears later, the carrier-gone rule applies. 10 s lets through the normal delay of about 5 s measured on 2026-10-01.
- **Conditional, decided after the measurement:** if DCS keeps a crate on the on-board list after it was unloaded, the list cannot tell. The user's idea is a per-crate consistency check over the list: the crate's offset in the aircraft's frame at load (DCS moves a loaded crate to a fixed spot in the hold, about 9 m forward at floor level, measured 2026-09-30) is compared with its current offset, **with the aircraft on the ground only** and stationary, with a tolerance and a confirmation delay of a few seconds. Never in flight: during a gravity extraction the crates roll aft while still aboard, which would read as an exit; in flight the list stays the only source, and the in-flight release works. It would need an addendum to ADR 0022 (which rejected geometry as the primary source and any geometric fallback; this is a check over the list, with no per-type box) and a decision on a crate DCS still holds (offered for unpacking, its destruction would leave a ghost entry in the tablet's cargo window, which CTLD avoids elsewhere; or only logged). If the measurement shows crates out but still listed, a ticket is added for it; otherwise the idea goes to the roadmap with the measured figures.
- **Roadmap:** the entry on adopting cargo CTLD does not track says it overlaps #332; it is reworded as a neighbour (#332 is about tracked crates lost at unload; the rebinding by name could serve there too). The entry on native types not verified in game, which asks to watch for DCS re-creating an object under a new identity, is updated with what the measurement showed.
- **Documentation:** the per-type native cargo table of the crates catalogue (English and French) gains what is verified for a ground unload through the tablet.
- **CHANGELOG:** a *Fixed* entry under `[Unreleased]`, citing #332. No configuration change; the new log lines are not player-facing, so no translation.

### Testing Decisions

- **A good test** checks what a pilot and the log observe: the crate's state, whether Unpack offers it, the events published, the pilot's message, the log lines. Not internal fields for their own sake.
- **Seam:** the crate manager's native carry pass in busted, with stubs of the on-board list, of the unit and static lookups by name and of object existence, beside the existing on-board list specs. Tests first, failing for the right reason, for each case of the two rules above: carrier gone with the object present, re-created under the same name, or absent; carrier present with the name gone from the list and the object present, re-created, or absent (no warning before 10 s, one warning after, none twice, still loaded); an unreadable list releases nothing; the in-flight release and the conversion path unchanged (existing specs pass unchanged).
- **Live:** the measurement (ticket 01) and the recheck (ticket 03), both flown by the user in single player, with the observer, through the HTTP runner (never the MCP tool). The recheck repeats the load, ground unload and slot exit with 5 crates: each unloaded crate released and offered in Unpack, a log line for every crate left aboard at the slot exit.

### Out of Scope

- Adopting cargo CTLD does not track (tablet-made cargo, editor crates).
- The conversion of native loads into CTLD crates (UH-1H, CH-47F) beyond what the shared pass covers.
- Setting up a local dedicated server.
- DCS-side faults (to be reported to Eagle Dynamics if the measurement shows one).
- Gravity extraction.

### Further Notes

- Lot ID `FIX-NATIVE-GROUND-UNLOAD-LOST`, branch `fix/FIX-NATIVE-GROUND-UNLOAD-LOST`.
- At the end, the issue is answered with what was measured and what changed, and closed.

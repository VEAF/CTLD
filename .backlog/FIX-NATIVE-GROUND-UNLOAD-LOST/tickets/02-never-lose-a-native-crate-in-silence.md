# 02 — Never lose a native crate in silence: carrier gone, and name gone from the list

**Status:** ✅ done (PR #339) · **Type:** AFK

## Parent

[PRD — FIX-NATIVE-GROUND-UNLOAD-LOST](../PRD.md), issue [#332](https://github.com/VEAF/CTLD/issues/332). Stories 1 to 15 and 19.

## What to build

A crate in DCS-native carry can no longer stay loaded in CTLD with nothing in the log.

- **Carrier gone** (its unit no longer exists: crash, destruction, the pilot leaving the slot), checked first, whatever the state of the crate's object: the object CTLD holds exists → back on the ground where it lies, as today; it does not but an object of the crate's name exists → rebound to it and back on the ground at its position, with its own INFO line; nothing of that name → removed from tracking with an INFO line, as the sweep does for a destroyed ground crate, no new event.
- **Carrier present, the crate's name has left its on-board list** (a list read in this pass): the object CTLD holds exists → ordinary release, as today; it does not but an object of the crate's name exists → rebound and released as an ordinary ground unload (pilot message, unload event with the native method, offered in Unpack) plus an INFO line saying it was rebound by name; nothing of that name → still loaded, looked for on every pass, and one WARN per crate after 10 s; never removed while its carrier exists.
- **Unchanged:** an unreadable list releases nothing; the in-flight release; the conversion of native loads into CTLD crates.
- **Adjusted** to the findings of ticket 01 where they bear on these rules (say so in the PR).
- **Documentation:** the per-type native cargo table of the crates catalogue (EN + FR) gains what is verified for a ground unload through the tablet. **Roadmap:** the adopt-cargo entry reworded as a neighbour of #332; the unverified-types entry updated with the measurement.
- **CHANGELOG:** a *Fixed* entry under `[Unreleased]`, citing #332. Rebuild.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green, for each case of the two rules (incl. no WARN before 10 s, one after, never twice, still loaded).
- [x] Every case logs a line naming the crate.
- [x] Existing native carry specs (in-flight release, conversion, unreadable list) pass unchanged; full busted suite and luacheck green.
- [x] Crates catalogue table (EN + FR), roadmap entries, CHANGELOG updated; `CTLD.lua` rebuilt.

## Blocked by

- [01 — Measure a tablet ground unload and a slot exit in single player](01-measure-in-single-player.md)

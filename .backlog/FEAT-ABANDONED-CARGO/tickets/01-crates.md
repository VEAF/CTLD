# 01 - Abandoned crates are destroyed, or left where the aircraft was

Status: done | AFK | Blocked by: -

## What to build

The whole path for crates: CTLD remembers the last position and flight state of a loaded aircraft, notices that
it is gone, and destroys its crates or, on the ground with `keepCargoOnGroundAbandon` on, recreates them there.
Covers DCS-loaded, F10-loaded and slingloaded crates. Introduces the setting (catalogue, `configVersion`, shape,
schema).

## Acceptance criteria

- [x] busted first: crash, left in flight, ground option off: object destroyed, crate untracked, one log line.
- [x] busted first: ground option on: one crate on the ground at the remembered position, loadable again.
- [x] A crew member leaving an aircraft that still exists changes nothing.
- [x] A new occupant of the slot carries nothing.
- [x] Catalogue shape test passes.

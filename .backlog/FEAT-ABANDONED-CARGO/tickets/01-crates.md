# 01 - Abandoned crates are destroyed, or left where the aircraft was

Status: ready-for-agent | AFK | Blocked by: -

## What to build

The whole path for crates: CTLD remembers the last position and flight state of a loaded aircraft, notices that
it is gone, and destroys its crates or, on the ground with `keepCargoOnGroundAbandon` on, recreates them there.
Covers DCS-loaded, F10-loaded and slingloaded crates. Introduces the setting (catalogue, `configVersion`, shape,
schema).

## Acceptance criteria

- [ ] busted first: crash, left in flight, ground option off: object destroyed, crate untracked, one log line.
- [ ] busted first: ground option on: one crate on the ground at the remembered position, loadable again.
- [ ] A crew member leaving an aircraft that still exists changes nothing.
- [ ] A new occupant of the slot carries nothing.
- [ ] Catalogue shape test passes.

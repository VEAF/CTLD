# 01 - A DCS-parachuted crate is followed until it lands

Status: done (live check left to the reporter) | AFK | Blocked by: -

## What to build

The three points of the PRD's solution, with their CHANGELOG entry and, if a published page states the delay, the
docs EN+FR.

## Acceptance criteria

- [x] busted first: a crate still descending after 120 s stays falling and is not unpacked.
- [x] busted first: once on the ground its position is the touchdown one, and auto-unpack runs once.
- [x] busted first: a crate that has not moved for 10 s above the ground is landed where it is.
- [x] A wrong release position is replaced by the object's position from the first poll.
- [x] A crate whose object disappears while falling behaves as before.
- [x] An incomplete recipe writes one log line with found/required.

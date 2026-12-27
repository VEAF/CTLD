# FIX-CRATE-PARACHUTE-TIMEOUT - a DCS-parachuted crate is followed until it lands

Status: merged (PR #398)

## Problem

GitHub issue #395: a crate dropped in flight through the DCS cargo system is declared landed 120 s after its
release, without reading its object again. From high up it is still in the air: it is unpacked under its release
point, and a wrong position read at the release is never corrected.

## Solution

The crate is followed until it lands, with no fixed timeout.

- Its position is read from its object at every poll.
- It has landed when it is within the existing ground tolerance, or when it has not gone down for 10 s (roof, bridge, moving
  ship, trees).
- When a landed parachuted crate leaves its recipe incomplete, a log line says how many of the required crates are
  within the radius.

## User stories

1. As a pilot, I want the vehicle to appear where my crates land, whatever the drop height.
2. As a pilot, I want a crate that comes to rest above the ground to be usable.
3. As a mission maker, I want the log to say why dropped crates were not assembled.

## Testing

busted, through the landing poll and the auto-unpack, with a stubbed static whose position changes over time.

## Out of scope

- The unexplained release position near the map origin, and the three crates never assembled in the second report:
  not reproduced.
- The virtual CTLD parachute path and whole vehicles (no timeout there).
- Dedicated server: not tried, ask the reporter.

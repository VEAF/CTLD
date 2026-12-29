# 01 — The AA defence axis follows the pilot's compass

Status: done (2026-12-29)

## What to build

The announced axis and the `aaAxis` of a drop-off zone are magnetic headings as the cockpit compass reads them.

## Acceptance criteria

- [x] Announced axis = map heading minus the declination.
- [x] A zone axis is turned to the map by adding the declination.
- [x] Regression test: unit.

## Blocked by

None - can start immediately

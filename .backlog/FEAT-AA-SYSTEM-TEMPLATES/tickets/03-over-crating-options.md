# 03 — Over-crating options per element

Status: ready · AFK · Blocked by: 02 · Stories: 6-10, 33

## What to build

- Per element, with a system default, options applied per extra complete crate set (`AASystemCrateStacking`):
  cover the circle (N sets turned by 360°/N), densify the sector (extra units within the sector, same facing),
  second ring (outer ring at a template radius, same facing), enlarge the ring (radius grows to keep a minimum
  spacing; combinable with the first two).
- The minimum spacing setting; catalogue fields for the options (same `configVersion` as ticket 02 if not released).

## Acceptance criteria

- [ ] busted first: each option alone and enlarge combined with cover / densify; 2 Patriot radar sets back to back;
      16 launchers never closer than the minimum spacing; an incomplete extra set adds nothing.
- [ ] luacheck clean; build OK.

# 03 — Over-crating options per element

Status: done · AFK · Blocked by: 02 · Stories: 6-10, 33

## What to build

- Per element, with a system default, options applied per extra complete crate set (`AASystemCrateStacking`):
  cover the circle (N sets turned by 360°/N), densify the sector (extra units within the sector, same facing),
  second ring (outer ring at a template radius, same facing), enlarge the ring (radius grows to keep a minimum
  spacing; combinable with the first two).
- The minimum spacing setting; catalogue fields for the options (same `configVersion` as ticket 02 if not released).
- Clearance from the aircraft: the site centre moves away from the aircraft (at least 100 m) so that the farthest
  unit of the computed site, extra units included, stays a clearance away from the landed aircraft; same rule for the
  AI delivery; the editor places its helicopter at that distance.
- Clearance value (maintainer, 2026-12-26): a field of each template, `clearance` (metres, 50 by default),
  editable in the ctld-tools template editor; it follows the template when duplicated or saved to the library.

## Acceptance criteria

- [x] busted first: each option alone and enlarge combined with cover / densify; 2 Patriot radar sets back to back;
      16 launchers never closer than the minimum spacing; an incomplete extra set adds nothing; no unit closer to
      the aircraft than the clearance, whatever the ring radius.
- [x] luacheck clean; build OK.

## Notes (2026-12-26)

- Template fields: overCrating (cover, densify or secondRing; default densify, the CTLD 2 stacking), enlargeRing
  (default false), minSpacing (10 m), secondRingRadius (80 m), clearance (50 m); an element may override
  overCrating and enlargeRing. Same catalogue version 2.9.0 (not released yet).
- Complete sets per part = floor(crates found / crates required); an incomplete extra set adds nothing. Crate
  consumption is unchanged.
- Centre distance = max(100, farthest unit + clearance): the default sites stay 100 m ahead.

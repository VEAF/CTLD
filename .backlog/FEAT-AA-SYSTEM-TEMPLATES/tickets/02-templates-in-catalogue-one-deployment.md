# 02 — AA system templates in the catalogue, one deployment oriented by the aircraft

Status: ready · AFK · Blocked by: none · Stories: 1-5, 10-11, 20-25, 45-46

## What to build

- The AA system templates move from the engine into the catalogue: new `configVersion`, new catalogue shape file,
  ctld-tools completes an older configuration with the default templates. Each unit position is stored as angle,
  distance and heading relative to the main defence axis (scene polar convention); each element carries its traverse.
- The six default templates (HAWK, NASAMS, KUB, BUK, Patriot, S-300) computed for the axis: sector-limited elements
  face it, 360° elements spread on the ring (final drawing in ticket 08).
- One deployment function from (template, centre, axis): unpack uses the pilot's heading, AI delivery the transport's
  heading at landing; centre 100 m ahead of the aircraft for both. AI delivery's own layout code goes away.
- Rearm and repair unchanged (same positions and headings).
- Unpack and AI delivery messages announce the main defence axis in degrees; i18n keys EN + FR.

## Acceptance criteria

- [ ] busted first: a template rotated by two different axes; unpack and AI delivery give the same site for the same
      axis and centre; the Patriot's first radar faces the axis; messages carry the axis; rearm/repair unchanged.
- [ ] pytest: completion of an older configuration with the default templates; catalogue shape test passes.
- [ ] luacheck clean; build OK; i18n dictionaries in sync.

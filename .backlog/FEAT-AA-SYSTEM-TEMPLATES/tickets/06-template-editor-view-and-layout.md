# 06 — AA system template editor: top view, layout and save

Status: ready · AFK · Blocked by: 02, 03 · Stories: 26-32, 34, 36

## What to build

- In ctld-tools, an editor per AA system template: top view with a small helicopter and an arrow ahead for the main
  defence axis, the site 100 m ahead; one icon per unit drawing its traverse sector (cone or full circle).
- Elements declared per system with their crates; traverse prefilled from a datamine-based table shipped with
  ctld-tools, editable.
- Dashed main ring; when "second ring" is ticked, a second dashed ring with a draggable radius; "place on the ring";
  drag to move and rotate each icon; "Propose a layout" (sector-limited elements face the axis, 360° elements spread
  on the ring, minimum spacing); over-crating options and the re-orientable flag ticked here.
- Open any existing template (default or mission), save it to the mission configuration.

## Acceptance criteria

- [ ] vitest first: place on ring, propose a layout, move/rotate, second ring radius, open and save round trip.
- [ ] pytest for any backend change; ruff check and ruff format --check clean.
- [ ] Checked in the browser preview.

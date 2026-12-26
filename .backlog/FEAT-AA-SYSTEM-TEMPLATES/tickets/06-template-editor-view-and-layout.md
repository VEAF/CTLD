# 06 — AA system template editor: top view, layout and save

Status: ready · HITL first, then AFK · Blocked by: 02, 03 · Stories: 26-32, 34, 36

## First: a small pilot of the editor (maintainer, 2026-12-26)

Before building the editor, a small throwaway pilot (a static or lightly interactive page in the browser preview)
shows what the editor will display and how it is used: helicopter and axis arrow, icons and sectors, rings, buttons.
The maintainer reviews it and the agreed design is recorded here; only then does the build below start.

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

- [ ] Pilot reviewed by the maintainer, agreed design recorded in this ticket.

- [ ] vitest first: place on ring, propose a layout, move/rotate, second ring radius, open and save round trip.
- [ ] pytest for any backend change; ruff check and ruff format --check clean.
- [ ] Checked in the browser preview.

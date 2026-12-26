# 06 — AA system template editor: top view, layout and save

Status: done · HITL first, then AFK · Blocked by: 02, 03 · Stories: 26-32, 34, 36

## First: a small pilot of the editor (maintainer, 2026-12-26)

Before building the editor, a small throwaway pilot (a static or lightly interactive page in the browser preview)
shows what the editor will display and how it is used: helicopter and axis arrow, icons and sectors, rings, buttons.
The maintainer reviews it and the agreed design is recorded here; only then does the build below start.

### Pilot review (validated by the maintainer, 2026-12-26)

- "Propose a layout" (agreed by the maintainer): each sector-limited radar defends one direction (1 radar: the main
  defence axis; 2: the axis and its back; N: 360/N apart), placed near the centre facing it; the launchers are
  shared among the radars and spread on the ring around each radar's direction, facing it, at least the minimum
  spacing apart; the other elements near the centre on the sides. Without a sector-limited radar, the launchers
  spread on the whole ring facing outward. Patriot result: radars at 0 and 180 (22 m), 4 launchers each from -37 to
  38 (and around 180), ECS and AMG at 90 and -90.
- "Place on the ring" gives the CTLD 2 layout (the default).
- An element gets a "radar" tick, like "launcher", instead of guessing radars from their names.
- Units may stand anywhere, on the ring or not (for example a square with a radar and its launchers at each
  corner): kept on purpose (maintainer).
- The "in my default set" star is large and coloured, clearly visible next to each template name.
- A "Help" button opens a short guide to the editor (view, units, buttons, extra crate set options, list ticks),
  in the tool language (EN / FR), linking to the full documentation page (ticket 09).
- Extra crate sets: "Preview with crate sets" draws the extra units, transparent, computed as in the engine.
- No Open or Save button (maintainer): a click on a name in the list opens the template; "Apply" puts the changes
  into the mission configuration, "Discard changes" goes back to it; a changed template shows "(not applied)" in the
  list. Only "Add to my library" and "Import from my library" read or write outside the mission.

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

- [x] Pilot reviewed by the maintainer, agreed design recorded in this ticket.

- [x] vitest first: place on ring, propose a layout, move/rotate, second ring radius, open and save round trip.
- [x] pytest for any backend change; ruff check and ruff format --check clean.
- [x] Checked in the browser preview.

## Built (2026-12-26 / 27)

- Apply / Discard changes, "(not applied)" marker, Help covering every part of the form.
- New empty template (name + coalition), add an element from a DCS type picker (air defence first, Mission Editor
  display names, kind icon), remove an element after confirmation (red trash can), components frame.
- Role dropdown (launcher / radar / both / other) filled from the datamine roles, correctable; coverage angle.
- Unit count next to + and -; mouse caption "Move a unit with the mouse".
- Apply creates the crates of new elements (new weight series for a new template) and removes the crates no
  template uses any more.
- Propose a layout: radars with a limited coverage angle defend a direction; the other units go to the centre
  (one), on either side (two) or on a small circle (three or more) (maintainer, 2026-12-27).

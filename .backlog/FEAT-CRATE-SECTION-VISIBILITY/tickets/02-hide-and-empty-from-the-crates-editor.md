# 02 — Hide and empty a section from the ctld-tools crates editor

Status: done · AFK · Blocked by: 01 · Stories: 9–12

## What to build

In ctld-tools' crate catalogue editor, each section title carries:

- a **Hide on F10 menu** checkbox: ticking it adds the section's name to `hiddenCrateSections`, unticking removes it;
  the box reflects the loaded configuration;
- an **empty the section** button (red cross): one confirmation naming the section and the number of crates
  ("The N crates of section X will be removed."), the same for every section; on confirmation every crate of the
  section is removed and the section stays, empty, with its add-crate button. Cancelling changes nothing.

Both changes go through the normal save path (the configuration shows as changed, export works as for any edit).

## Acceptance criteria

- [x] Web tests first (prior art: the existing editor component tests): the checkbox adds and removes the name and
  reflects a loaded list; emptying asks for confirmation, keeps the section with its add button, and cancelling keeps
  every crate.
- [x] Labels and the confirmation text in both locales (EN + FR).
- [x] CHANGELOG `[Unreleased]` **Added**: the checkbox and the empty-the-section button in ctld-tools.
- [x] Web build refreshed in the packaged static assets; `npm test`, type check and lint clean; ctld-tools pytest,
  `ruff check` + `ruff format --check` clean.

## Deviations

- `hiddenCrateSections` is marked `hidden: true` in the schema, like the tool-written sound labels (ADR 0012): it is
  written by the boxes of the crates editor only, never listed as a setting of its own, so no name can be typed that
  matches no section. A name the editor does not show (hand-written) is kept as it is.
- The packaged static assets are git-ignored and built by CI; the local check used the dev server.

## Result (2026-12-17)

- Web: 224 tests passed (the 4 new ones red first); svelte-check 0 errors, 0 warnings.
- ctld-tools: schema and web app pytest passed (74), including the new `hidden` check.
- Browser check on the dev server: ticking "Masquer du menu F10" on Drone marks one setting changed, unticking
  clears it.

# 02 — Hide and empty a section from the ctld-tools crates editor

Status: ready · AFK · Blocked by: 01 · Stories: 9–12

## What to build

In ctld-tools' crate catalogue editor, each section title carries:

- a **Hide on F10 menu** checkbox: ticking it adds the section's name to `hiddenCrateSections`, unticking removes it;
  the box reflects the loaded configuration;
- an **empty the section** button (red cross): one confirmation naming the section and the number of crates
  ("The N crates of section X will be removed."), the same for every section; on confirmation every crate of the
  section is removed and the section stays, empty, with its add-crate button. Cancelling changes nothing.

Both changes go through the normal save path (the configuration shows as changed, export works as for any edit).

## Acceptance criteria

- [ ] Web tests first (prior art: the existing editor component tests): the checkbox adds and removes the name and
  reflects a loaded list; emptying asks for confirmation, keeps the section with its add button, and cancelling keeps
  every crate.
- [ ] Labels and the confirmation text in both locales (EN + FR).
- [ ] CHANGELOG `[Unreleased]` **Added**: the checkbox and the empty-the-section button in ctld-tools.
- [ ] Web build refreshed in the packaged static assets; `npm test`, type check and lint clean; ctld-tools pytest,
  `ruff check` + `ruff format --check` clean.

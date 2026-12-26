# 11 — The mission maker's personal template library

Status: done · AFK · Blocked by: 07 · Stories: added 2026-12-26 (maintainer)

## What to build

- In ctld-tools, a personal library of AA system templates stored outside any mission and any repository, in a
  folder the user chooses (a default in the user profile, changeable in the tool to any folder, for example on
  another disk; changing it offers to move the existing library).
- The library holds the six CTLD 2 templates and the mission maker's own; each template can be marked "in my default
  set".
- From the editor: "Add to my library" (a copy of the open template).
- A mission without a CTLD configuration gets the mission maker's default set when ctld-tools installs CTLD into it;
  without a library, the six CTLD 2 templates.
- An existing mission is never changed by itself; "Import from my library" adds templates on request. An imported
  template keeps its crate weights when they are free in the mission, else gets new ones in its series (rule and
  limit of ticket 07).

- File format (confirmed by the maintainer, 2026-12-26): YAML, one file per template (`<template name>.yaml`), holding the template
  exactly as an `aaSystemTemplates` entry of the catalogue plus a header: `name`, `formatVersion` (the catalogue
  version it was written against) and `defaultSet` (true / false). A template can thus be copied by hand or by script
  between the library and a mission configuration, and edited in any text editor.

## Acceptance criteria

- [x] pytest / vitest first: library in a chosen folder, folder change and move, add, mark default, new mission
      filled with the default set, fallback to the six CTLD 2 templates, import with free and with taken weights.
- [x] ruff check and ruff format --check clean.
- [x] Checked in the browser preview.

## Notes (2026-12-27)

- Import into this mission and Add to my library are done; the library dialog was checked in the browser preview.
- Cosmetic, not fixed: the folder path is cut in the dialog, and Escape does not close it.

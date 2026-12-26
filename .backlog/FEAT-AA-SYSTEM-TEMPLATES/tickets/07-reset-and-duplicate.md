# 07 — Reset a default template, duplicate a template with its own crates

Status: ready · AFK · Blocked by: 04, 06 · Stories: 37-41

## What to build

- "Reset to default" on a modified default template.
- "Duplicate": a named variant with its own crates and labels; crate weights allocated as the first free ones in the
  original system's series (.01 to .99) across the whole mission configuration; refused with an explanation when the
  series is full.

## Acceptance criteria

- [ ] vitest / pytest first: reset, duplicate with weights in the series, refusal when full, no duplicate weight ever
      produced.
- [ ] ruff check and ruff format --check clean.
- [ ] Checked in the browser preview.

# 01 — A comment at the end of a configuration line is ignored

Status: done (2026-12-29)

Source: GitHub issue #419

## What to build

A `# ...` after a value is not part of it: `false   # ...` stays false. A `#` inside quotes or glued to a word stays.

## Acceptance criteria

- [x] The behaviour above.
- [x] Regression test: unit.

## Blocked by

None - can start immediately

# 04 — Duplicate crate weights refused and reported

Status: ready · AFK · Blocked by: none · Stories: 42-43

## What to build

- ctld-tools refuses saving a mission configuration where two crates (any kind: AA, vehicles, scenes, mission
  additions) share a weight, and names the crates in conflict.
- The engine writes one log line per duplicate weight at mission start.

## Acceptance criteria

- [ ] pytest first: a configuration with a duplicate is refused and names both crates; the defaults pass.
- [ ] busted first: a duplicate weight logged at start; none for the defaults.
- [ ] ruff check and ruff format --check clean; luacheck clean.

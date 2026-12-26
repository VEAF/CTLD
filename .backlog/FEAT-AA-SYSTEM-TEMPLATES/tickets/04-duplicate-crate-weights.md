# 04 — Duplicate crate weights refused and reported

Status: done · AFK · Blocked by: none · Stories: 42-43

## What to build

- ctld-tools refuses saving a mission configuration where two crates (any kind: AA, vehicles, scenes, mission
  additions) share a weight, and names the crates in conflict.
- The engine writes one log line per duplicate weight at mission start.

## Acceptance criteria

- [x] pytest first: a configuration with a duplicate is refused and names both crates; the defaults pass.
- [x] busted first: a duplicate weight logged at start; none for the defaults.
- [x] ruff check and ruff format --check clean; luacheck clean.

## Notes (2026-12-26)

- Checked: spawnable crates and the crate weights of the AA templates. Fat Cow crates are left out: their weight
  is their real mass and the engine already moves a taken one to a free slot (two default Fat Cow crates share 391).
- ctld-tools: save answers 422 naming both crates; validate names the other crate too.

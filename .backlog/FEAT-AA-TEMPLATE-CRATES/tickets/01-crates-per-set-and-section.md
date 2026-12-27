# 01 — Crates per set and section reach the configuration

Status: ready · AFK · Blocked by: —

## What to build

Applying, adding, duplicating and importing a template takes three settings carried by the template but not stored in `aaSystemTemplates`: `cratesPerSet` per element, `section` and `allCrates` per template. This ticket: the first two. 0 crates per set is the no-crate flag.

## Acceptance criteria

- [ ] pytest first: counts written to the crates, 0 removes the crate, back to 1 creates one.
- [ ] pytest first: the section moves every crate of the template, or creates the section.
- [ ] A template without these settings behaves as before.

# 07 — Documentation, CHANGELOG, live check

Status: done · AFK · Blocked by: 01-06

## What to build

Mission-maker docs EN and FR, CHANGELOG, and one live DCS check: "All crates" with an element at 2, then unpack.

## Acceptance criteria

- [x] Docs and CHANGELOG.
- [x] Live DCS check (with the maintainer).

## Live check (2026-12-27, DCS 2.9.34.31370, single player)

HAWK with the launcher at 2 crates per set, configuration written by ctld-tools. With one launcher crate, the unpack
builds nothing and keeps the crates; with two, the site is built with the units of the template and no crate is left.
Driven by script (crates of the "All crates" entry, then the unpack handler), not through the F10 menu.

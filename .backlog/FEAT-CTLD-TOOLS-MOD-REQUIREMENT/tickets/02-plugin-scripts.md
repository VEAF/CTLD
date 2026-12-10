# 02 — Warn for the mod types of the mission's plugins

Status: done

## What to build

The same warning for the `modTypes` declared by the scripts the mission loads (`DO SCRIPT` and `DO SCRIPT FILE`), one warning per script, silent as soon as one of its mod types is covered.

## Acceptance criteria

- [x] Both script forms read; commented lines and stock types ignored.
- [x] A script with two mod types is covered by either of them.

## Blocked by

- 01

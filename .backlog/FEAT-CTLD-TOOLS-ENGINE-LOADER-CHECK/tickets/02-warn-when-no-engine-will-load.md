# 02 — Warn when no engine will load, and document the mode

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK](../PRD.md). Stories 7 to 9 and 16.

## What to build

- In the web app, box ticked and no loader found in the picked mission → a window says no CTLD engine will be loaded by this mission and offers "Full install" (default), "Configuration only anyway", "Cancel". Same rules as ticket 01: nothing written before the answer, nothing on "Cancel", the checkbox takes the chosen mode, no window when box and mission agree.
- The ctld-tools page of the mission maker's guide (EN + FR): what "Configuration only" is for, and the two warnings.
- The CHANGELOG entry completed with this warning.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: the window, its three buttons, the default, the checkbox following the answer, no install call on "Cancel", no window when a loader is found.
- [x] The web app's type check and tests green (incl. the English/French parity test); pytest and ruff unaffected.
- [x] Guide page (EN + FR) and CHANGELOG updated.

## Result

vitest 3 red (no window), then green: 209 passed (3 new; the existing configuration-only test now uses a mission that loads its engine, as the new question requires). `npm run check` 0 errors / 0 warnings.

## Blocked by

- [01 — Warn before a double engine load](01-warn-before-a-double-engine-load.md)

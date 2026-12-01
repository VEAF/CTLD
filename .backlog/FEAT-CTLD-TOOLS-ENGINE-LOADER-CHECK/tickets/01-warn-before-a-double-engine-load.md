# 01 — Warn before a double engine load

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK](../PRD.md). Stories 1 to 6, 10 to 15 and 17.

## What to build

- A read-only inspection of a mission that returns the engine loaders it carries: in any trigger except those ctld-tools writes, a "DO SCRIPT" action whose text mentions `CTLD.lua`, or a "DO SCRIPT FILE" action whose included file is named `CTLD.lua` (case ignored); each with its trigger number, trigger name and kind. A web endpoint returns them for a mission path.
- In the web app, after the mission is picked and before anything is written: box unticked and a loader found → a window lists the loaders and offers "Configuration only" (default), "Install anyway", "Cancel". Nothing is written before the answer; "Cancel" writes nothing; the checkbox takes the chosen mode. No window when box and mission agree.
- The window's texts in English and French; CHANGELOG *Added*; the roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: the inspection reports the `CTLD_DEV_ROOT` loader of the tests' mission copy and a "DO SCRIPT FILE" including `CTLD.lua`, ignores ctld-tools' own engine trigger, reports nothing on a mission without `CTLD.lua`, finds a loader in another case; the endpoint returns them; the window, its three buttons, the default, the checkbox following the answer, no install call on "Cancel", no window when the box is ticked.
- [x] pytest, `ruff check`, `ruff format --check`, the web app's type check and tests green (incl. the English/French parity test).
- [x] CHANGELOG and roadmap updated.

## Result

pytest first red (no `engine_loaders`), vitest 3 red (no window), then green: pytest 430 passed (7 new), vitest 206 passed (4 new), `npm run check` 0 errors / 0 warnings, `npm run build` OK, `ruff check` and `ruff format --check` clean. The window cannot be driven in a browser preview (the mission is picked through the native file dialog), so the component tests are the proof.

## Blocked by

None — can start immediately.

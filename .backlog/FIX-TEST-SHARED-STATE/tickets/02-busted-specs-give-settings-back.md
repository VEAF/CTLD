# 02 — The busted specs give back the settings they change, and CI also runs them in reverse order

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — FIX-TEST-SHARED-STATE](../PRD.md). Stories 8 to 14, 15 (the reverse run) and 16.

## What to build

- Every busted spec that leaves a shared setting changed borrows it through the existing borrow-and-restore helper: at least the troop fast-rope spec and the troop manager spec's two-template setup, plus every spec the reverse run designates. Specs that already restore their settings by hand are left alone.
- CI: the busted job runs the suite a second time in reverse file order, without coverage; both orders must be green.
- The developer's building-and-testing page (EN + FR): the reverse-order run and its local command.
- The troop skill spec's comment about emptied templates corrected.

## Acceptance criteria

- [ ] The full busted suite green in file order and in reverse file order (12 failures in reverse order before the fix, measured 2026-12-01).
- [ ] The reverse run in the CI busted job, green on the PR.
- [ ] Building-and-testing page (EN + FR) updated.

## Blocked by

None — can start immediately.

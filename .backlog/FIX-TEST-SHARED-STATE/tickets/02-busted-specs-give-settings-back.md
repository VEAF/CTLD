# 02 — The busted specs give back the settings they change, and CI also runs them in reverse order

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — FIX-TEST-SHARED-STATE](../PRD.md). Stories 8 to 14, 15 (the reverse run) and 16.

## What to build

- Every busted spec that leaves a shared setting changed borrows it through the existing borrow-and-restore helper: at least the troop fast-rope spec and the troop manager spec's two-template setup, plus every spec the reverse run designates. Specs that already restore their settings by hand are left alone.
- CI: the busted job runs the suite a second time in reverse file order, without coverage; both orders must be green.
- The developer's building-and-testing page (EN + FR): the reverse-order run and its local command.
- The troop skill spec's comment about emptied templates corrected.

## Acceptance criteria

- [x] The full busted suite green in file order and in reverse file order (12 failures in reverse order before the fix, measured 2026-12-01).
- [ ] The reverse run in the CI busted job, green on the PR.
- [x] Building-and-testing page (EN + FR) updated.

## Result

Reverse order before: 12 failures (9 in the dropped-group spec, 3 in the functional config spec). Two kinds of leak:

- **Settings**: the troop fast-rope spec emptied `loadableGroups`, the troop manager spec's two-template setup replaced it outside its borrow scope. Both now borrow it (`ctldTestSettings.borrow` / `restore`); 9 failures gone.
- **Translation dictionaries** (found by the reverse run): three specs that load scene files (`scene_asset_gate_spec`, `scenes_minefields_spec`, `minefield_spec`) left the scenes' labels in every dictionary; a later spec reloading the FR dictionary file lost them in FR only, so the FR/ES completeness audits failed. A new helper `ctldTestSettings.borrowDictionaries()` keeps the dictionaries and gives them back; the three specs use it in setup/teardown; 3 failures gone.

busted 2162/0 in file order and in reverse file order. The troop skill spec's comment corrected.

## Blocked by

None — can start immediately.

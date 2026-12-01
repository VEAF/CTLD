# 01 — The ctld-tools tests start from a frozen copy of the mission

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — FIX-TEST-SHARED-STATE](../PRD.md). Stories 1 to 7, 15 (the mission copy) and 17.

## What to build

- An exact copy of the committed `missions/Test_CTLDNEXT_01.miz` in the ctld-tools test data; every ctld-tools test and shared fixture opens it instead of the developer's mission, and the "pristine mission" fixture derives from it. No assertion changes, only the path. A note where the path is defined: the copy changes only through a deliberate commit, never by a re-export.
- A guard test in the ctld-tools suite: it fails when a test file refers to the developer's mission folder, naming the file and the line.
- The developer's building-and-testing page (EN + FR): the ctld-tools tests use their own copy of the mission.
- `dev/roadmap.md`: the entry "ctld-tools — les tests lisent la copie de travail de la mission partagée" becomes a pointer to this lot.

## Acceptance criteria

- [x] The full ctld-tools suite green, also while the local developer mission is a re-exported one (engine and sounds installed); `ruff check` and `ruff format --check` clean.
- [x] The guard test seen red once with a test pointing at the developer's mission folder, then green.
- [x] The developer's mission unchanged and not committed.
- [x] Building-and-testing page (EN + FR) and roadmap updated.

## Result

Guard test written first: red on 9 references (conftest and five test files), then green. The copy `tests/data/mission_fixture.miz` is the committed mission's blob (same git hash, 42,959 bytes). pytest 423 passed with the local dev mission at 710,269 bytes (re-exported) — `test_every_payload_gets_a_resource_key`, red on that mission this morning, is green; `ruff check` and `ruff format --check` clean.

## Blocked by

None — can start immediately.

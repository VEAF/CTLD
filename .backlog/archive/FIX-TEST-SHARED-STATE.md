# FIX-TEST-SHARED-STATE

**Status:** merged (PR #349). Compacted from `FIX-TEST-SHARED-STATE/` on 2026-12-06; the ticket files live on in git history.

ctld-tools tests read the developer's working mission (red locally after a re-export, green in CI); busted specs leak settings (12 failures in reverse order). A frozen mission copy for ctld-tools + a guard test; leaking specs borrow their settings; CI also runs busted in reverse order.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-ctld-tools-frozen-mission` | ✅ done (PR #349) | 01 — The ctld-tools tests start from a frozen copy of the mission |
| `02-busted-specs-give-settings-back` | ✅ done (PR #349) | 02 — The busted specs give back the settings they change, and CI also runs them in reverse order |

## PRD

## FIX-TEST-SHARED-STATE — tests that depend on state they do not own

**Status:** ✅ merged (PR #349) — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: formalizes the `dev/roadmap.md` entry "ctld-tools — les tests lisent la copie de travail de la mission partagée", plus a busted defect found on 2026-12-01 during FEAT-TROOP-SKILL.

### Problem Statement

Two groups of tests give a result that depends on something they do not own, so a green suite in CI can be red on the developer's machine, or the reverse, with correct code.

- **ctld-tools tests read the developer's working mission.** About 35 uses across the ctld-tools test suite (installation, injection, sounds, completion, web app) and its shared fixtures open `missions/Test_CTLDNEXT_01.miz` directly. That file is also the developer's live-test mission: he opens it in DCS and re-exports it with ctld-tools, which adds the engine and the sounds. The tests assume a mission with neither, so on the developer's machine an installation "adds nothing" and they fail (`test_every_payload_gets_a_resource_key` on 2026-12-01), while CI, which uses the committed file, is green. Failures that are not real get ignored, and a real one would then go unnoticed.
- **busted specs leak settings.** Every spec shares one live settings table. Some specs write into it directly and do not put the old value back: the troop fast-rope spec empties the troop templates, and the troop manager spec's template setup replaces them outside its borrowing scope. Specs that run after them inherit the change: on 2026-12-01 a new troop spec found no template ("0 templates registered") only in the full suite. Run in reverse file order, the suite fails 12 tests in two innocent specs. CI runs one order only, so nothing catches a leak.

### Solution

The ctld-tools tests get their own frozen copy of the mission, stored with the tests; the developer's mission is his again, and a guard test keeps the tests away from it. The leaking busted specs borrow the settings they change and give them back, and CI runs busted a second time in reverse file order, so any dependence on the order of the specs fails in CI.

### User Stories

1. As a developer, I want the ctld-tools tests to pass on my machine whatever state my live-test mission is in, so that a red test means a real defect.
2. As a developer, I want to re-export my live-test mission with ctld-tools without breaking any test, so that I use it freely for live tests.
3. As a developer, I want my live-test mission to keep its name and place, so that the live runner and my habits do not change.
4. As a developer, I want the ctld-tools tests to start from an exact copy of the mission they were written against, so that none of their assertions has to be rewritten.
5. As a developer, I want that copy to change only through a deliberate commit, so that a test's starting point never drifts.
6. As a developer, I want the existing "pristine mission" fixture to derive from that copy, so that there is one starting point.
7. As a developer, I want a test to fail when a ctld-tools test points at the developer's mission folder again, naming the file and the line, so that the defect cannot come back unnoticed.
8. As a developer, I want every busted spec that changes a shared setting to give it back, so that the specs after it see the configuration they expect.
9. As a developer, I want the leaking specs fixed with the existing borrow-and-restore helper, so that there is one way to change a setting in a spec.
10. As a developer, I want the specs that already restore their settings left as they are, so that the change stays surgical.
11. As a developer, I want CI to run the busted suite a second time in reverse file order, so that a spec that depends on the order of the others fails in CI.
12. As a developer, I want both orders green before the lot is done, so that the leaks found today are all fixed.
13. As a developer, I want the reverse run to be cheap, so that CI does not slow down noticeably.
14. As a developer, I want to know how to run the reverse order locally, so that I can reproduce a CI failure.
15. As a developer, I want the developer documentation to say that the ctld-tools tests use their own copy of the mission, so that the next test is written against it.
16. As a developer, I want the troop skill spec's comment about emptied templates corrected, so that it no longer describes a leak that is gone.
17. As the project owner, I want the roadmap entry replaced by a pointer to this lot, so that the roadmap stays current.

### Implementation Decisions

- **A frozen mission for the ctld-tools tests.** An exact copy of the committed `Test_CTLDNEXT_01.miz` (about 43 KB) is added to the ctld-tools test data, and every ctld-tools test and shared fixture uses it instead of the developer's mission. The "pristine mission" fixture derives from it as it derives from the shared mission today. No assertion changes: only the path the tests open. A note where the path is defined says the copy changes only through a deliberate commit, never by a re-export.
- **The developer's mission is unchanged**: same name, same place, still the mission of the live tests (HTTP runner).
- **A guard test** in the ctld-tools suite reads its test files and fails when one of them refers to the developer's mission folder, naming the file and the line (the repo already has guard tests of this kind, e.g. the dependabot coverage test).
- **Leaking busted specs** are fixed with the existing settings borrow-and-restore helper: at least the troop fast-rope spec and the troop manager spec's two-template setup, plus every spec the reverse run designates. Specs that already restore their settings by hand are left alone (surgical rule).
- **CI**: the busted job runs the suite a second time, in reverse file order, without coverage; both orders must be green.
- **Documentation**: the developer's building-and-testing page (EN + FR) gets the reverse-order run and its local command, and the fact that the ctld-tools tests use their own copy of the mission.
- **CHANGELOG**: no entry — the lot does not change `src/` (the PR takes the `skip-changelog` label if the guard asks for it).
- **Roadmap**: the entry on the ctld-tools tests reading the working mission becomes a pointer to this lot.

### Testing Decisions

- **A good test here** is the suite itself run in conditions that used to break it: the ctld-tools suite against a re-exported developer mission (engine and sounds installed), and the busted suite in reverse order.
- **ctld-tools**: the full pytest suite green, with `ruff check` and `ruff format --check`; the guard test red when a test refers to the developer's mission folder (checked once by hand), green otherwise; the suite green while the local developer mission is the re-exported one (the case of 2026-12-01).
- **busted**: the full suite green in both orders; luacheck unaffected (no `src/` change).
- **No live test**: nothing in the mission changes.

### Out of Scope

- Converting the specs that already restore their settings to the borrow helper.
- A random-order (shuffled) busted run.
- A static ban on direct writes to the settings table.
- Changing the developer's live-test mission or the live-test runner.
- A minimal, hand-built test mission.

### Further Notes

- Lot ID `FIX-TEST-SHARED-STATE`, branch `fix/FIX-TEST-SHARED-STATE`.
- Measured on 2026-12-01: busted in reverse file order, 2150 successes / 12 failures (9 in the dropped-group spec, 3 in the functional config spec); the committed mission is 42,959 bytes, the developer's re-exported copy 710,269 bytes.
- Prior art: lot `FIX-SPEC-ISOLATION` (archived) introduced the borrow helper after a reverse run failed 29 tests.

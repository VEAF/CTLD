**Status:** ⬜ ready

# 01 — The documents a reader opens point to ParaSimNative's own page, with a test that keeps it so

**Parent:** [PRD](../PRD.md). **Type:** AFK. **Stories covered:** 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12.

## What to build

The README and the documentation, in English and in French, send a reader who wants the animated troop parachute to
ParaSimNative's own page in the showcase (the mod's page, not the catalogue of all mods), under the link text
"ParaSimNative mod". A test reads these documents as files and fails, naming the file and the line, when the old
repository's address comes back or when a page that mentions the mod does not carry the new address. The test runs in
CI whenever the documentation or the README changes.

## Acceptance criteria

- [ ] The test is written first, at the seam agreed in the PRD (ctld-tools' Python suite, in the style of the tests that read repository files), and fails on the current files, naming each file and line that holds the old address
- [ ] The README, the pilot pages on the parachute and on troop transport, the mission-maker page on configuration and the developer page on the troops subsystem carry the address of the mod's page, in English and in French, and the test passes
- [ ] Where the text of a link said "ParaSim mod", it says "ParaSimNative mod"; no other sentence is rewritten
- [ ] The test fails when the old address is put back in any of those documents (checked once by hand), and fails when one of the eight pages loses the new address
- [ ] The released CHANGELOG entry that mentions the old repository, the archive and the decision records are neither read by the test nor changed
- [ ] The Python quality workflow also starts when the documentation or the README changes, for pushes and for pull requests
- [ ] `mkdocs build` run locally shows no new warning (CI only publishes the site after the merge)
- [ ] ctld-tools' tests pass, including `ruff check` and `ruff format --check`

## Blocked by

None - can start immediately

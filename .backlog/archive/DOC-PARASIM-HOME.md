# DOC-PARASIM-HOME

**Status:** merged (PR #364). Compacted from `DOC-PARASIM-HOME/` on 2026-12-10; the ticket files live on in git history.

Every CTLD link to ParaSim (README, docs EN+FR, two settings descriptions) goes to ParaSimNative's page in the showcase. The old repository got its note and was archived on 2026-12-09 (ticket 03).

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-reader-documents-point-to-the-page` | ✅ done (PR #364) | 01 — The documents a reader opens point to ParaSimNative's own page, with a test that keeps it so |
| `02-settings-descriptions-point-to-the-page` | ✅ done (PR #364) | 02 — The settings' descriptions point to ParaSimNative's own page |
| `03-old-repository-archived` | ✅ done (maintainer, 2026-12-09) | 03 — The old ParaSim repository points to the new home and is archived |

## PRD

**Status:** ✅ done (tickets 01 and 02 merged in PR #364; the old repository was given its note and archived on 2026-12-09)

## DOC-PARASIM-HOME — CTLD points to ParaSimNative's new home

No GitHub issue: follows the move of ParaSimNative into the maintainer's workshop and its publication in the showcase (version 0.3.1, 2026-12-09). Announced as "the CTLD lot that follows" by the workshop lot FEAT-WORKSHOP-PARASIM-TRANSFER.

### Problem Statement

A pilot, a mission maker or a developer who wants the animated troop parachute is sent by CTLD's README, its documentation and the descriptions of its settings to the releases page of the old ParaSim repository. ParaSimNative no longer lives there: since 2026-12-09 its home is **the mod's own page** in the public showcase, which carries the installation steps, the direct download of the latest release and the integration contract. The old repository will receive no more versions and is to be archived, so every link to it sends a reader to a place that is out of date.

### Solution

Every place in CTLD that sends a reader to ParaSim sends them to **ParaSimNative's own page in the showcase** (the mod's page, not the showcase's catalogue of all mods), in English and in French: the README, the documentation and the two settings descriptions that carry the address. A test keeps the old address from coming back. Once this is merged, the maintainer adds a note to the old repository pointing to the new page and archives it (never deletes it).

### User Stories

1. As a pilot reading the parachute page, I want the link to the mod to lead to the mod's own page, so that I download the current version with its installation steps.
2. As a pilot reading the troop-transport page, I want the same link, so that I am not sent to two different places.
3. As a mission maker reading the configuration page, I want the link in the animated-parachute section to lead to the mod's page, so that I find its version and how to install it.
4. As a mission maker reading a setting's description in ctld-tools, I want the address in it to be the current one, so that the tool does not send me to an archived repository.
5. As a French-speaking reader, I want every one of these links corrected in the French pages and the French description too, so that both languages say the same.
6. As a developer reading the troops subsystem page, I want the link to the mod to lead to its page, where its integration contract is, so that I can read what CTLD relies on.
7. As a visitor to CTLD's README, I want the animated-parachute feature to link to the mod's page, so that I can install it.
8. As a reader, I want the link to land on the mod's own page and not on the catalogue of all mods, so that I do not have to find the mod again.
9. As a reader, I want the link text to call the mod by its real name, ParaSimNative, so that what I click is what I find on the page.
10. As the maintainer, I want a test that fails, naming the file and the line, when a link to the old repository comes back in the README, the documentation or the settings, so that the old address cannot return unnoticed.
11. As the maintainer, I want the same test to check that the pages concerned carry the new address in both languages, so that a page cannot be forgotten.
12. As the maintainer, I want the released entries of the CHANGELOG and the decision records left as they are, so that history is not rewritten; their old links keep working because an archived repository stays readable.
13. As the maintainer, I want the new CHANGELOG entry to say that the links changed, so that the change is announced.
14. As the maintainer, I want the settings' schema, its translations and the generated dictionaries to stay consistent, so that the build and the pre-push check pass.
15. As the maintainer, I want the old repository to carry a note pointing to the new page before it is archived, so that someone who still has the old address finds the way.
16. As the maintainer, I want the old repository archived and not deleted, so that its history, releases and issues stay readable.

### Implementation Decisions

- **Target of every link:** the mod's own page in the showcase, at the address `https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative` (checked on 2026-12-09: it answers and is titled after the mod; the catalogue is the showcase's front page and is not used). It is the one address that stays valid from version to version: it carries the installation steps, the direct download of the latest release and the integration contract. A direct link to one release would go out of date at the next version.
- **Link text:** where the text of a link names the mod "ParaSim mod", it becomes "ParaSimNative mod", the mod's real name, the page's title and the name used by the decision record and the adapter. The sentences around a link are not rewritten.
- **Places:** the README; the pilot pages on the parachute and on troop transport; the mission-maker page on configuration; the developer page on the troops subsystem; and the two descriptions of a setting in the settings schema (English and French) that carry the address. Every documentation page in English and in French.
- **Settings schema:** its descriptions are in `src/`, so the change follows the usual rules for `src/`: a CHANGELOG entry under a new `[Unreleased]` (there is none since the 2.2.1 release), the deliverable rebuilt locally, the dictionaries regenerated by the build, and ctld-tools' tests on the schema (coverage and translations) passing. No setting is added, removed or changed, so the catalogue version does not change.
- **History left alone:** the released CHANGELOG entry that mentions the old repository, and the decision record on the delegation of the animated parachute, which records a choice made when ParaSim was a separate repository. The current release notes already carry no such link.
- **The guard must run when the documentation changes:** the Python quality workflow starts only for changes to certain folders, and neither the documentation nor the README is among them (checked 2026-12-09). Without a change, a pull request that only brings the old address back into a page would not run the test. The documentation and the README are added to the folders that start that workflow, for pushes and for pull requests.
- **The adapter's code and the contract version CTLD requires are not touched:** this lot changes where readers are sent, not how CTLD talks to the mod.
- **The old repository** is handled last and by the maintainer: a note at the top of its README pointing to the new page, then archive. Archiving is done only once the CTLD links are merged.

### Testing Decisions

- A good test here checks what a reader can follow, not how the files are written: no page of the documentation, no line of the README and no settings description sends a reader to the old repository, and the pages that mention the mod send them to the new address.
- **Seam 1 (new test, at the highest existing seam):** one test in ctld-tools' Python suite, run by the Python quality CI, in the style of the tests that already read files of the repository (`test_dependabot_coverage.py`, `test_migration_guide_example.py`). It reads the README, the documentation in both languages and the settings schema as files; it fails naming the file and the line when it finds the old address, and checks that the concerned pages and descriptions carry the new one. It excludes the CHANGELOG, the archive and the decision records.
- **Seam 2 (existing, unchanged, kept green):** ctld-tools' tests on the schema (`test_schema_coverage.py`, `test_i18n.py`) and the regeneration of the dictionaries by the build.
- **Seam 3 (manual, no automation):** the documentation is built locally with `mkdocs build` and must show no new warning, because CI only publishes the site after the merge and does not build it for a pull request.
- No busted test: no logic of `src/` changes, only texts.
- Written first: the test is run on the current files and fails before the links are changed.

### Out of Scope

- Rewriting released entries of the CHANGELOG or any decision record.
- Changing the adapter, the contract version CTLD requires, or any behaviour of the animated parachute.
- Writing installation steps for ParaSimNative in CTLD's documentation: they live on the mod's page.
- Any workshop or showcase change, including bringing `FG_small_Helipad` into the workshop.
- Installing the published archive of 0.3.1 from the showcase in DCS.

### Further Notes

- Addresses, from the workshop lot's closing ticket: page `https://github.com/FullGas1/DCS-mods/tree/main/ParaSimNative`, release `ParaSimNative-v0.3.1`, contract `https://github.com/FullGas1/DCS-mods/blob/main/ParaSimNative/docs/INTEGRATION.md`.
- The published archive of 0.3.1 has not been installed from the showcase in DCS: CTLD's animated parachute was verified live (PASS 20/20, 2026-12-09) with the archive built by the workshop.
- The first version of this PRD and its tickets was written by hand without the skills and committed locally (`2955511`); this version replaces it, and the tickets are regenerated with `to-issues`.

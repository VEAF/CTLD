**Status:** ✅ done

# 03 — The old ParaSim repository points to the new home and is archived

**Parent:** [PRD](../PRD.md). **Type:** HITL (the maintainer). **Stories covered:** 15, 16.

## What to build

Nothing in CTLD. Once tickets 01 and 02 are merged into `develop`, the maintainer puts a note at the top of the old
`FullGas1/ParaSim` repository's README that says ParaSimNative moved and gives the address of its page in the showcase,
then archives the repository on GitHub. It is archived, never deleted: its history, releases and issues stay readable.

## Acceptance criteria

- [x] Tickets 01 and 02 are merged into `develop` (PR #364, 2026-12-09)
- [x] The README of `FullGas1/ParaSim` starts with a short note saying that ParaSimNative moved, with the address of the mod's page in the showcase
- [x] The repository is archived on GitHub (Settings, Danger zone, Archive this repository) and not deleted
- [x] The result is written in this ticket, with the date

## Result (2026-12-09)

- The note was added to `README.md` and `README_fr.md` of `FullGas1/ParaSim` in one commit on `main` (`e05ccd3`), then the repository was archived. It is still public, and its history and releases stay readable.
- Pushing that commit made the repository's own workflow publish a pre-release named "Release candidate 0.3.0 (main @ e05ccd3)". It carries no new version and the archive was done right after; the pre-release stays there with the others.

## Blocked by

- 01
- 02

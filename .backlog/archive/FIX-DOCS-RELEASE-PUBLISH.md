# FIX-DOCS-RELEASE-PUBLISH

**Status:** merged (PR #370; site operations done 2026-12-14, closed in PR #371). Compacted from `FIX-DOCS-RELEASE-PUBLISH/` on 2026-12-23; the ticket files live on in git history.

Found 2026-12-13: no stable release since 2.0.0 published its documentation (`master` made `latest` a mike version, and every stable tag's deploy failed), so `/2.2.1/` and ctld-tools' help are 404. Stable tags own `latest` and the site root again, a guard test and a release check, then the four missing versions published once and the ParaSim link fixed on the site.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-stable-tags-own-latest` | merged (PR #370) | 01 — Stable tags own `latest` and the site root |
| `02-publish-missing-versions` | done (2026-12-14, closed in PR #371) | 02 — Publish the missing release pages and fix the ParaSim link on the site |

## PRD

# FIX-DOCS-RELEASE-PUBLISH — every stable release publishes its documentation again

Status: merged (PR #370; site operations done 2026-12-14)

Found on 2026-12-13 while checking the ParaSimNative download link of release 2.2.1.

## What was measured (2026-12-13)

- The `Docs` workflow failed on every stable tag since 2.0.0: `published-v2.1.0`, `published-v2.1.1`, `published-v2.2.0`, `published-v2.2.1`, each with `error: alias 'latest' already specified as a version`.
- Cause: the `master` job runs `mike deploy --update-aliases latest`, which publishes a *version* named `latest`. The stable tag job then runs `mike deploy --update-aliases <version> latest`, which wants `latest` as an *alias*, and mike refuses. The 2.0.0 tag ran before the first `master` deployment, which is why it is the last stable version online.
- The site holds `latest`, `dev`, `2.0.0` and `2.0.0-rc4` to `rc17`; no 2.1.x, no 2.2.x.
- `https://veaf.github.io/CTLD/2.2.1/` answers 404. The release notes link to it, and ctld-tools' help panel builds its links on `https://veaf.github.io/CTLD/<version>/`, so the help of every ctld-tools since 2.1.0 lands on a 404.
- `latest` shows the 2.1.1 build of `master` (master has not moved since 2.1.1). The site root follows whichever of `develop` and `master` deployed last (`dev` since 2026-12-12).
- The 2.2.0 and 2.2.1 tags' docs link to the archived `github.com/FullGas1/ParaSim/releases`; `develop` already links to `github.com/FullGas1/DCS-mods/tree/main/ParaSimNative` (DOC-PARASIM-HOME). The 2.2.0 GitHub release notes were corrected by hand on 2026-12-13.

## Problem Statement

A player who downloads a stable CTLD release, or opens the help of its ctld-tools, finds no documentation for that version: the link is a 404, and the site's default pages describe either an older release (2.1.1) or unreleased work (`dev`). Nobody noticed for four releases, because nothing checks that a release's pages went online.

## Solution

Only stable tags decide what `latest` and the site root show: each stable release publishes its pages under `/<version>/`, points `latest` at them and makes them the site root. `develop` keeps publishing `/dev/` without touching the root; an rc tag publishes its own version only; `master` publishes nothing. A test keeps the conflicting deployment from coming back, and the release procedure checks that the pages are online. The four missing versions are then published once, in order, so that `latest` ends on 2.2.1, and the ParaSim download link of the 2.2.0 and 2.2.1 pages is corrected on the site.

## User Stories

1. As a player, I want the documentation link of a release's notes to open that release's pages, so that I read about what I installed.
2. As a mission maker, I want the help panel of my ctld-tools to open the pages of its own version, so that the settings it describes match the tool.
3. As a newcomer, I want the site root to show the last stable release, so that I do not read about features that are not released yet.
4. As a player of an older release (2.1.0, 2.1.1, 2.2.0), I want its pages online too, so that the help of my ctld-tools works.
5. As a player reading the 2.2.x parachute pages, I want the ParaSimNative link to point to the mod's current home, so that I download its latest version.
6. As a contributor, I want a pre-release tag to publish its own pages without moving `latest` or the site root, so that an rc never becomes what newcomers read.
7. As a contributor, I want `develop` to keep publishing `/dev/`, so that the README's `/dev/` links keep showing the current work.
8. As a maintainer, I want a test to fail if the workflow ever publishes `latest` as a version again, so that this breakage cannot come back silently.
9. As a maintainer, I want the release procedure to check that the new version's pages are online, so that any other deployment failure is seen on release day.
10. As a contributor, I want the developer workflow page to state which branch or tag publishes which version of the site, so that I do not have to read the workflow file.

## Implementation Decisions

- **`latest` belongs to stable tags only.** The `master` deployment step is removed from the docs workflow. A stable tag deploys `<version>` with the `latest` alias and sets `latest` as the site default; an rc tag deploys its version only; `develop` deploys `dev` and no longer sets the site default.
- **Guard test** in the ctld-tools Python suite, modelled on the existing Dependabot configuration tests: it reads the docs workflow and fails if any step deploys `latest` as a version (that is, `latest` given to `mike deploy` other than as an alias after a version), and checks that the site default is set to `latest` by the stable tag step only.
- **Release procedure**: the `/release` skill gains a step after the tag push: check that the `Docs` run on the tag succeeded and that `https://veaf.github.io/CTLD/<version>/` answers.
- **Documentation**: a short EN + FR paragraph in the release section of the developer workflow page (develop → `/dev/`; stable tag → `/<version>/`, `latest` and the site root; rc tag → its version; master → nothing), and the docs workflow's header comments updated to match. No CHANGELOG entry: nothing under `src/` changes.
- **One-shot site operations** (after the PR merges, after one confirmation from the user, done by the agent):
  1. delete the current `latest` version (`mike delete --push latest`);
  2. run the docs workflow by hand on `published-v2.1.0`, then `2.1.1`, `2.2.0`, `2.2.1`, **one at a time**, each after the previous one finished: the workflow's concurrency group replaces a pending run with a newer one, so queued runs would skip versions. Each tag runs its own workflow file, which works once `latest` is no longer a version;
  3. set the site default to `latest` (`mike set-default --push latest`), which the tags' own workflow files do not do;
  4. one commit on `gh-pages` replacing `github.com/FullGas1/ParaSim/releases` with `github.com/FullGas1/DCS-mods/tree/main/ParaSimNative` in the `2.2.0/` and `2.2.1/` directories only, search index included;
  5. verify: each `/<version>/` answers, `latest` and the root show 2.2.1, no old ParaSim link is left in `2.2.0/` and `2.2.1/`.
- Republishing the 2.2.0 or 2.2.1 tag later would bring the old ParaSim link back; this is accepted and recorded here.
- No CONTEXT.md term, no ADR: the change applies the intent the workflow's comments and the release skill already state.

## Testing Decisions

- A good test reads the workflow as the CI does and asserts the published behaviour (which step deploys what, which sets the default), not the exact command text.
- Tested: the docs workflow, by the new pytest guard (red first, against the current file with its `master` step).
- Prior art: the Dependabot configuration tests of the ctld-tools suite.
- The site itself is checked once by the one-shot operations' verification step (HTTP answers and a search for the old link), recorded in the ticket.

## Out of Scope

- Merging `develop` into `master`.
- Rebuilding the 2.2.0 and 2.2.1 pages from patched copies of their tags.
- Older rc versions and 2.0.0, already online.
- Editing the archived `FullGas1/ParaSim` repository or its releases.
- The README's `/dev/` links.

## Further Notes

- The 2.2.0 GitHub release notes already carry the new ParaSimNative link (fixed by hand on 2026-12-13); the 2.2.1 notes do not mention ParaSim.

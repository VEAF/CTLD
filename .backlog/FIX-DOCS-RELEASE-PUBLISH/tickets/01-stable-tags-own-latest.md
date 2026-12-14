# 01 — Stable tags own `latest` and the site root

Status: merged (PR #370) · AFK · Blocked by: none · Stories: 1–3, 6–10

## What to build

The docs workflow stops publishing a `latest` version from `master`: a stable tag publishes `/<version>/`, points the `latest` alias at it and makes it the site default; an rc tag publishes its version only; `develop` publishes `/dev/` without setting the default; `master` publishes nothing. A pytest guard keeps the conflicting deployment from coming back, the `/release` skill checks the new version's pages after the tag push, and the developer workflow page says which ref publishes what.

## Acceptance criteria

- [ ] A pytest guard in the ctld-tools suite (modelled on the Dependabot configuration tests) reads the docs workflow and fails when a step deploys `latest` as a version, or when the site default is set by anything other than the stable tag step. Red first against the current workflow (its `master` step), then green.
- [ ] The docs workflow: no `master` deployment; the stable tag step deploys `<version>` with the `latest` alias and sets the default to `latest`; the rc tag step is unchanged; the `develop` step deploys `dev` without setting the default. Header comments match.
- [ ] The `/release` skill gains a step after the tag push: check that the `Docs` run on the tag succeeded and that `https://veaf.github.io/CTLD/<version>/` answers.
- [ ] A short EN + FR paragraph in the release section of the developer workflow page: develop → `/dev/`; stable tag → `/<version>/`, `latest` and the site root; rc tag → its version; master → nothing.
- [ ] ctld-tools: `pytest`, `ruff check` and `ruff format --check` pass. No CHANGELOG entry (no `src/` change).
- [ ] The lot's index line in `.backlog/README.md` set to `merged (PR #NN)` in the PR.

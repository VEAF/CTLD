# 02 — Publish the missing release pages and fix the ParaSim link on the site

Status: done (2026-12-14, closed in PR #371) · HITL (one confirmation from the user before starting: it rewrites the public site) · Blocked by: 01 merged · Stories: 1–5

## What to build

One-shot operations on `gh-pages`, done by the agent after ticket 01 is merged and the user confirmed once, then the result recorded here.

1. Delete the current `latest` version: `mike delete --push latest`.
2. Run the docs workflow by hand (`workflow_dispatch`) on `published-v2.1.0`, then `published-v2.1.1`, `published-v2.2.0`, `published-v2.2.1`, **one at a time**, each after the previous run finished (the concurrency group replaces a pending run with a newer one). Each tag runs its own workflow file, which works once `latest` is no longer a version; the last one leaves `latest` on 2.2.1.
3. Set the site default: `mike set-default --push latest` (the tags' own workflow files do not).
4. One commit on `gh-pages` replacing `github.com/FullGas1/ParaSim/releases` with `github.com/FullGas1/DCS-mods/tree/main/ParaSimNative` in `2.2.0/` and `2.2.1/` only, search index included.
5. Verify and record here.

## Acceptance criteria

- [x] `versions.json` lists 2.1.0, 2.1.1, 2.2.0, 2.2.1, with `latest` an alias of 2.2.1 and no `latest` version.
- [x] `https://veaf.github.io/CTLD/<version>/` answers for the four versions; the site root and `/latest/` show 2.2.1; `/dev/` still answers.
- [x] No `github.com/FullGas1/ParaSim/` link left in `2.2.0/` and `2.2.1/` on `gh-pages`.
- [x] Recorded: republishing the 2.2.0 or 2.2.1 tag later brings the old ParaSim link back.

## Result (2026-12-14)

Run from a separate clone with mike 2.2.0, after PR #370 merged and the user's go.

1. `mike delete --push latest` → gh-pages `09c9c3d3`.
2. `workflow_dispatch` on each tag, one after the other, all **success**: `published-v2.1.0` (run 49288771299), `published-v2.1.1` (49288887298), `published-v2.2.0` (49288998783), `published-v2.2.1` (49289095381) → gh-pages `40fbb69e`.
3. `mike set-default --push latest` → gh-pages `50014b23`; the root redirects to `latest/`.
4. gh-pages `18d343f9`: the old link replaced in 16 pages of `2.2.0/` and `2.2.1/` (24 links, EN + FR: pilot parachute and troop transport, mission maker configuration, developer troops-jtac); the search index holds no link, so it was unchanged. No other line changed.
5. Checked online after the Pages build of `18d343f9`: `/2.1.0/`, `/2.1.1/`, `/2.2.0/`, `/2.2.1/`, `/latest/`, `/dev/` answer 200; `versions.json`: `dev`, `2.2.1 [latest]`, `2.2.0`, `2.1.1`, `2.1.0`, …; the 2.2.1 and 2.2.0 parachute pages and the `latest` configuration page carry the new link only.

Republishing the `published-v2.2.0` or `published-v2.2.1` tag later would bring the old ParaSim link back on those pages.

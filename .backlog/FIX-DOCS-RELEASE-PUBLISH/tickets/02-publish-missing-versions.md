# 02 — Publish the missing release pages and fix the ParaSim link on the site

Status: ready · HITL (one confirmation from the user before starting: it rewrites the public site) · Blocked by: 01 merged · Stories: 1–5

## What to build

One-shot operations on `gh-pages`, done by the agent after ticket 01 is merged and the user confirmed once, then the result recorded here.

1. Delete the current `latest` version: `mike delete --push latest`.
2. Run the docs workflow by hand (`workflow_dispatch`) on `published-v2.1.0`, then `published-v2.1.1`, `published-v2.2.0`, `published-v2.2.1`, **one at a time**, each after the previous run finished (the concurrency group replaces a pending run with a newer one). Each tag runs its own workflow file, which works once `latest` is no longer a version; the last one leaves `latest` on 2.2.1.
3. Set the site default: `mike set-default --push latest` (the tags' own workflow files do not).
4. One commit on `gh-pages` replacing `github.com/FullGas1/ParaSim/releases` with `github.com/FullGas1/DCS-mods/tree/main/ParaSimNative` in `2.2.0/` and `2.2.1/` only, search index included.
5. Verify and record here.

## Acceptance criteria

- [ ] `versions.json` lists 2.1.0, 2.1.1, 2.2.0, 2.2.1, with `latest` an alias of 2.2.1 and no `latest` version.
- [ ] `https://veaf.github.io/CTLD/<version>/` answers for the four versions; the site root and `/latest/` show 2.2.1; `/dev/` still answers.
- [ ] No `github.com/FullGas1/ParaSim/` link left in `2.2.0/` and `2.2.1/` on `gh-pages`.
- [ ] Recorded: republishing the 2.2.0 or 2.2.1 tag later brings the old ParaSim link back.

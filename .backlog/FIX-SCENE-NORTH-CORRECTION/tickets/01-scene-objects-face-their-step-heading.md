# 01 — Scene objects face the heading their step asks for

Status: ready · AFK · Blocked by: none · Stories: 1–10

## What to build

The north correction returns the real angle between grid north and true north (`math.atan2`), and scenes stop subtracting it: every object of a polar step, and every piece of the Fat Cow dressing, faces the scene's reference heading plus the relative heading of its step, exactly. Positions do not change. A requested deviation from the legacy behaviour (issue #369).

## Acceptance criteria

- [ ] busted first, red for the right reason, in a fake world whose grid north departs from true north (so that the old code turns the objects):
  - [ ] the north correction returns the angle of the offset (about 0.031° for 60 m east over 111 km north; 3π/4 for (1, -1)), not `atan(dz)`;
  - [ ] a polar step of a scene spawns its object at the reference heading plus the step's relative heading (0–360°);
  - [ ] the Fat Cow dressing spawns each static at the reference heading plus its own heading.
- [ ] `getNorthCorrectionInRadians` uses `math.atan2`; `getHeadingInRadians` keeps adding it for a magnetic heading only.
- [ ] The scene no longer reads the north correction; the relative-coordinates helper applies no declination to the heading. No scene layout changed.
- [ ] Developer scenes page, EN + FR: an object's heading is the reference heading plus the step's relative heading, with no north correction; the snapshot line no longer lists `_magDecDeg`.
- [ ] CHANGELOG `[Unreleased]`: **Fixed** entry (scene objects turned by up to about 90°), re-creating the section if needed.
- [ ] Rebuild (`merge_CTLD.ps1`), `busted tests/ci/` and luacheck clean.
- [ ] PR description says "Fixes #369"; the lot's index line in `.backlog/README.md` set to `merged (PR #NN)` in the PR.

# FIX-SCENE-NORTH-CORRECTION

**Status:** merged (PR #372). Compacted from `FIX-SCENE-NORTH-CORRECTION/` on 2026-12-23; the ticket files live on in git history.

GitHub issue #369: `getNorthCorrectionInRadians` calls `math.atan` with two arguments, which Lua 5.1 ignores, so every object of a scene (FARP, FOB, mine field, Fat Cow dressing) is turned by up to about 90°. `math.atan2`, and scenes no longer apply a north correction: each object faces its step's heading. busted + live heading check.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-scene-objects-face-their-step-heading` | merged (PR #372) | 01 — Scene objects face the heading their step asks for |
| `02-live-check-scene-headings` | merged (PR #372; live check 2026-12-14) | 02 — Live check in DCS: each scene object has its expected heading |

## PRD

# FIX-SCENE-NORTH-CORRECTION — scene objects face the heading their step asks for

Status: merged (PR #372)

Reported in GitHub issue #369 (2026-12-11, by veaf-Sharko, against `published-v2.2.1`), confirmed in the source on
`develop` (82f26a2) on 2026-12-14. Grill done 2026-12-14.

## What was found (2026-12-14)

- `ctld.utils.getNorthCorrectionInRadians` returns `math.atan(dz, dx)`. DCS runs Lua 5.1, whose `math.atan` takes one
  argument: the second is ignored, so the function returns `atan(dz)` (dz = east offset, in metres, of the point one
  degree of latitude north of the reference point) instead of the angle of that offset. The two-argument function in
  Lua 5.1 is `math.atan2`, which the next function of the same file already uses. The legacy monolith has the same line:
  the bug comes from CTLD v1.
- The only live reader is the scene: `CtldScene` stores the value at init as its "magnetic declination" and
  `ctld.utils.getRelativeCoords` subtracts it from the heading of every object it places — every polar step of a scene
  (FARP, FOB, countryside FARP, FARP Alpha, mine field) and the Fat Cow dressing. Positions are not affected, only
  headings. `getHeadingInRadians` adds it only for a magnetic heading, which no caller asks for.
- Size, read from the source (not observed in a mission): `atan(dz)` is 45° at dz = 1 m and close to 90° beyond a few
  tens of metres. On a map whose grid north departs from true north by a few degrees, dz is several kilometres, so every
  object of a scene turns by about ±90° (the sign depends on which side of the map's central meridian the scene is).
- The value is not a magnetic declination: it is the angle between the map's grid north and true north. The scene's
  reference heading is read in the map's frame (`getHeadingInRadians` with `rawHeading = true`), and DCS places objects
  in that same frame, so no correction belongs between the two.

## Problem Statement

A pilot who builds a FARP, a FOB or a mine field, or lands a Fat Cow, gets the objects of the layout at the right
places but turned the wrong way: tents, crates, ammo and dressing face up to about 90° away from the heading the scene
designer gave them, by an amount that changes with the map and the place. Nobody can tune a scene against it, because
the error is not the same from one map to another.

## Solution

The north correction returns the real angle (`math.atan2`), and scenes stop subtracting it: each object of a scene faces
the scene's reference heading plus the relative heading its step gives, exactly. This is a requested deviation from the
legacy behaviour (issue #369, the user's decision of 2026-12-14).

## User Stories

1. As a pilot building a FARP, I want its tents, ammo and fuel objects to face the way the layout was designed, so that
   the FARP looks like a FARP.
2. As a pilot building a FOB or a countryside FARP, I want the same, so that the layout is coherent around my aircraft.
3. As a pilot laying a mine field, I want each mine placed with the heading its step asks for, so that the field matches
   its design.
4. As a pilot landing a Fat Cow, I want its dressing (crates, barrels) to face the headings of its layout, so that the
   forward point looks as designed.
5. As a pilot, I want a scene to look the same on every map and anywhere on a map, so that a layout does not turn with
   the place it is built.
6. As a scene designer, I want a step's relative heading to be applied exactly (reference heading + relative heading),
   so that I can design a layout without compensating for a hidden correction.
7. As a scripter calling `ctld.utils.getNorthCorrectionInRadians`, I want it to return the angle between grid north and
   true north, so that it means what its name says.
8. As a scripter asking `ctld.utils.getHeadingInRadians` for a magnetic heading, I want the correction it adds to be a
   real angle, so that the result is a heading and not a heading plus up to 90°.
9. As the reporter of issue #369, I want the issue closed by the fix, so that I know which version carries it.
10. As a maintainer, I want a test that fails if a scene's object heading ever includes the north correction again, so
    that the bug cannot come back.
11. As a maintainer, I want a live check that reads the real heading of each object a scene placed, so that the fix is
    proven in DCS and not only in a fake world.

## Implementation Decisions

- **North correction**: `getNorthCorrectionInRadians` uses `math.atan2` with the same two operands. Its contract (the
  angle between grid north and true north at a point) is unchanged; `getHeadingInRadians` keeps adding it for a magnetic
  heading.
- **Scenes**: the scene no longer reads the north correction at init, and the heading of each object of a polar step,
  and of the Fat Cow dressing, is the reference heading plus the step's relative heading, normalised to 0–360°. The
  relative-coordinates helper stops applying a declination to the heading (the parameter and its "magnetic" wording are
  removed, or always zero — the simplest form that leaves no correction in the heading). Positions are computed as today.
- The scene's reference heading stays the map-frame heading of the trigger unit (`rawHeading = true`).
- No scene layout (step headings, angles, distances) is changed.
- No configuration key, no catalogue change, no CONTEXT.md term, no ADR.

## Testing Decisions

- A good test checks what CTLD hands to DCS: the heading of each object a scene spawns, against the reference heading and
  the step's relative heading, in a fake world whose map frame departs from true north (so that the old code would turn
  the objects); not internal fields.
- busted, red first for the right reason:
  - the north correction returns the angle of the offset (e.g. about 0.031° for 60 m east over 111 km north; π/4·3 for
    (1, -1)), not `atan(dz)`;
  - a polar step of a scene spawns its object at the reference heading plus the step's relative heading;
  - the Fat Cow dressing spawns each static at the reference heading plus its own heading.
- Prior art: `tests/ci/unit/scene_execution_spec.lua`, `tests/ci/unit/fatcow_core_spec.lua`.
- Live check (automatic `noPlayer` scenario over the HTTP runner, never the MCP tool), on the test mission (Caucasus):
  play a FARP scene at an AI helicopter far from the player, read back the real heading of each object the scene placed,
  compare with the expected heading (±1°), then clean everything up. The result is recorded in the ticket. Prior art:
  `tests/dcs/noPlayer/scenario_farp_countryside_spawn.lua`. No visual check by the user (his decision).

## Out of Scope

- Changing any scene layout.
- Magnetic variation (real magnetic declination) anywhere in CTLD.
- The other uses of headings in CTLD (troops, crates, vehicles), which do not read the north correction.
- The legacy monolith, which is immutable.

## Further Notes

- Documentation: one sentence in the developer scenes page, EN + FR (an object's heading is the reference heading plus
  the step's relative heading, with no north correction), and the snapshot line that lists `_magDecDeg` updated.
- CHANGELOG `[Unreleased]`: a **Fixed** entry (scene objects turned by up to about 90°).
- The PR description says "Fixes #369": GitHub closes the issue when the PR merges into `develop` (the default branch)
  and notifies its author. No separate comment.

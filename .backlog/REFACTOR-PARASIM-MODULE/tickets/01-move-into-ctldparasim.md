# 01 — Move the ParaSim code into the CTLDParaSim module

**Status:** ✅ done (PR #346) · **Type:** AFK

## Parent

[PRD — REFACTOR-PARASIM-MODULE](../PRD.md). Stories 1 to 15, 17 and 18.

## What to build

Everything that knows ParaSimNative leaves the troop manager for a module of its own, `CTLDParaSim`, with no change of behaviour.

- **The module**, a plain table of functions: `isReady()` (presence, version 0.3 or later, readiness, with the cache of a positive answer; `false` and the reason otherwise), `descentRate()` (the mod's value, 4.3 m/s when absent), `parachuteGroup(aircraftName, group, onGroupLanded)` (the protected hand-over; `false` and the reason when refused or when the call raises; `onGroupLanded` receives the rebuilt group, its unit names, the landing points by unit name, lost and refused), and `reset()` for the tests and the live scenario.
- **The troop manager** keeps the final unit names, the JTAC slot mapping, the hold, the announcement, the troops-deployed event, the once-per-mission INFO line, and everything after landing; it calls the module instead of the mod.
- **Build and tests:** the module is merged by the build and loaded by the test loader just before the troop manager.
- **The live scenario** of the animated parachute resets the cache through the module and the note on the troop manager.
- **Developer documentation** (EN + FR), section on the animated troop parachute: where the ParaSim code lives, its three functions, and that a contract change touches only that module.
- **ADR 0030:** the plugin alternative line (already on the branch).
- **No CHANGELOG entry:** the pull request carries the `skip-changelog` label. Rebuild.

## Acceptance criteria

- [x] The reset line is added to the animated parachute specs first and fails because the module does not exist; after the move, the 15 cases pass with all their assertions unchanged.
- [x] The troop manager no longer names ParaSimNative, its version or its contract fields.
- [x] Full busted suite and luacheck green; `CTLD.lua` rebuilt.
- [x] The live scenario uses the module's reset.
- [x] Developer documentation (EN + FR) and ADR 0030 updated.

## Blocked by

None — can start immediately.

# REFACTOR-PARASIM-MODULE

**Status:** merged (PR #346). Compacted from `REFACTOR-PARASIM-MODULE/` on 2026-12-06; the ticket files live on in git history.

Asked by the user after FEAT-PARASIM-PARADROP: should ParaSim have been a CTLD plugin? No (ADR 0030, alternatives), but the ParaSim code mixed into the troop manager moves into its own module, `CTLDParaSim` (`isReady`, `descentRate`, `parachuteGroup`), with no behaviour change.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-move-into-ctldparasim` | ✅ done (PR #346) (PR #346) | 01 — Move the ParaSim code into the CTLDParaSim module |
| `02-replay-stage-a` | ✅ done (PR #346) (PR #346) | 02 — Replay stage A in game |

## PRD

## REFACTOR-PARASIM-MODULE — the ParaSimNative integration in a module of its own

**Status:** ✅ done (PR #346) — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: asked by the user after FEAT-PARASIM-PARADROP (PR #336, ADR 0030). Pure refactor: no behaviour change.

### Problem Statement

The animated troop parachute hands a pilot's troop group to the ParaSimNative mod. Everything that knows the mod — whether it is present, its version, whether it is ready, the call that hands the group over, its descent rate, the signal it sends when the group is down — is mixed into the troop manager, among CTLD's own handling of the drop (about 140 lines). The troop manager therefore knows the mod's global name, its version numbers and the fields of its contract.

The user asked whether this should have been a CTLD plugin instead. It should not: the existing parachute effect hook cannot replace the spawn, so a plugin would need a new extension point for a single provider; the mission maker would have to load one more script, against the automatic activation decided in ADR 0030; and the handling after landing belongs to CTLD. But the mixing has a cost: a change of ParaSim's contract means editing the troop manager, and the boundary between "what the mod does" and "what CTLD does" can only be read from the code.

### Solution

Everything that knows ParaSim moves into a module of its own, behind a small interface of three functions: is ParaSim ready (and if not, why), what is its descent rate, and parachute this group from this aircraft. The troop manager keeps everything that is CTLD's: the names of the units, the JTAC, the hold, the announcement, the events and the whole handling after landing.

Nothing changes in game: pilots, mission makers and scripts see exactly the same behaviour, messages, log lines and events. The module is concrete — an adapter to this mod, not a generic provider system — and is ready to move into a plugin if a second provider ever appears.

### User Stories

1. As a CTLD developer, I want everything that knows ParaSim in one module, so that I can read the mod's contract in one place.
2. As a CTLD developer, I want the troop manager to contain no ParaSim name, version or contract field, so that it only describes CTLD's own behaviour.
3. As a CTLD developer adapting to a new ParaSim contract, I want to change only that module, so that the troop manager is not touched.
4. As a CTLD developer, I want the interface to say what it does — is it ready, its descent rate, parachute this group — so that the troop manager reads as a description of the drop.
5. As a CTLD developer, I want the readiness answer to carry the reason when ParaSim is not usable, so that the once-per-mission log line keeps saying why.
6. As a CTLD developer, I want a raising call into the mod to be answered as a refusal, so that the troop manager never has to protect itself.
7. As a CTLD developer, I want the landing signal read by the module, so that the troop manager receives the rebuilt group, the unit names, the landing points, the lost and the refused in its own terms.
8. As a CTLD developer, I want the module to be a plain table of functions, like the type collector, so that there is no class ceremony for an adapter with no entities.
9. As a CTLD developer, I want no generic provider registry, so that the code stays as simple as one provider needs.
10. As a pilot, I want my troop parachute to behave exactly as before, so that the refactor is invisible in game.
11. As a mission maker, I want the activation to stay automatic, with nothing more to install or load, so that installing the mod remains the only step.
12. As a mission maker whose server has no ParaSim, I want the virtual troops parachute and its single log line unchanged.
13. As a script author listening to CTLD's events, I want the same events with the same fields, so that my scripts keep working.
14. As a CTLD developer, I want the existing busted cases to keep all their assertions, so that they prove the behaviour did not change.
15. As a CTLD developer, I want the readiness cache to be resettable, so that each test and the live scenario start from a clean state.
16. As the project owner, I want the animated drop replayed once in game on the new build, so that the module is proven on the real mod.
17. As a CTLD developer reading the developer documentation, I want to be told where the ParaSim code lives and what it exposes, so that I find it at once.
18. As a future reader of ADR 0030, I want the plugin alternative recorded with the reasons it was rejected, so that the question is not reopened without them.

### Implementation Decisions

- **Boundary.** Into the module: ParaSim's presence (its global), its version (0.3 or later), its readiness (its own readiness function, protected) and the cache that keeps a positive answer for the mission; the call that hands the group over, protected, and the reading of its answer (accepted, or refused with the reason — a raising call is a refusal); the descent rate (the mod's own value, 4.3 m/s when absent); the reading of the landing signal. In the troop manager: the units' final names (`JTAC-` and `SVNT-` prefixes) and the servant placed beside its mortar; the JTAC found by its logical slot (servants not counted); the group leaving the hold, the menu refresh, the announcement and the troops-deployed event; everything after landing (registration of the dropped group and its template, the JTAC laser, the dropped-group order, the parachute-landed event, the "troops lost" message and its warning); and the once-per-mission INFO line saying why the virtual troops parachute is used, which is CTLD's decision, the module giving the reason.
- **Interface** (names chosen by the user):
  - `isReady()` → `true`, or `false` and the reason;
  - `descentRate()` → metres per second;
  - `parachuteGroup(aircraftName, group, onGroupLanded)` → `true`, or `false` and the reason. `group` holds the group name, its country and its units in order, each with its type, its final name and whether it is placed beside the previous one. `onGroupLanded` receives the rebuilt group, the names of its units, the landing point of each by name, and the numbers lost and refused.
- **Shape.** A plain table of functions named `CTLDParaSim`, as the type collector is: no entities and no instances, so no class singleton. A concrete adapter to the mod, not a provider registry. Its own source file, merged by the build and loaded by the test loader just before the troop manager, outside the folder of non-domain foundations. It owns the readiness cache and offers a reset for the tests and the live scenario.
- **Documentation.** The developer page on troops and JTAC (English and French), section on the animated troop parachute, gains a short paragraph: where the ParaSim code lives, its three functions, and that a change of ParaSim's contract changes only that module.
- **ADR 0030.** One line in its alternatives: the CTLD plugin, rejected, with the reasons, and the module as the outcome (already written on the branch).
- **CHANGELOG.** No entry: nothing changes for pilots or mission makers; the pull request carries the `skip-changelog` label.

### Testing Decisions

- **A good test** observes behaviour: what is handed over to the mod, the hold, the announcement, the handling after landing, the fallbacks and their log line. It never inspects the module's internals.
- **Seam, unchanged:** the troop manager's parachute path in busted, against a fake global ParaSimNative (the existing animated parachute specs, 15 cases). They keep all their assertions. Their only change is a reset of the module's readiness cache before each case: the cache used to live on the troop manager, recreated for each case, and at module level it would leak from one case to the next. That line is written first and fails because the module does not exist yet; the move makes it pass. Full suite and luacheck green.
- **Live:** the existing animated parachute scenario resets the readiness cache and the once-per-mission note in three places; the cache reset now goes through the module, the note reset stays on the troop manager. Stage A (the animated drop, 13 checks, about 3 minutes) is replayed once on the new build, the user present and the mission reloaded; stages B and C (ParaSim absent, not ready) are covered by busted.

### Out of Scope

- Any behaviour change.
- A CTLD plugin, or a registry of parachute providers.
- The virtual troops parachute and the parachute effect hook.
- Crates and whole vehicles.

### Further Notes

- Lot ID `REFACTOR-PARASIM-MODULE`, branch `feature/REFACTOR-PARASIM-MODULE`.

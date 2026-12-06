# FEAT-IMMOBILE-TYPES-MARCH

**Status:** merged (PR #347). Compacted from `FEAT-IMMOBILE-TYPES-MARCH/` on 2026-12-06; the ticket files live on in git history.

Seen in game (2026-11-30): a dropped group sent on a march left its `2B11 mortar` behind, and a DCS `JTAC` unit does not follow a route either. During a march CTLD orders, the mortar is carried by its servant and a JTAC walks under a stand-in of the same name; the group is rebuilt where it arrives or stops (ADR 0031).

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-carried-mortar` | ✅ done (PR #347) (PR #347) | 01 — The mortar is carried by its servant during the march |
| `02-jtac-stand-in` | ✅ done (PR #347) (PR #347) | 02 — An immobile JTAC marches under a stand-in |
| `03-document-the-march` | ✅ done (PR #347) (PR #347) | 03 — Document the march |
| `04-live-check` | ✅ done (PR #347) (PR #347) | 04 — Live check |

## PRD

## FEAT-IMMOBILE-TYPES-MARCH — a dropped group marches with its mortar and its JTAC

**Status:** ✅ done (PR #347) — decisions taken in the grill of 2026-12-01, recorded in [ADR 0031](../../dev/adr/0031-immobile-units-are-carried-or-stand-in-during-a-march.md) and in the `Immobile type` and `Carried mortar` terms of `CONTEXT.md`.

No GitHub issue: seen by the user in game (2026-11-30) and in the ParaSim tests. Formalizes the `dev/roadmap.md` entry "Groupes déposés — le mortier et le JTAC ne suivent pas la route de leur groupe".

### Problem Statement

When CTLD sends a dropped troop group on a march — its default order (the nearest enemy, else a random walk), a waypoint zone, or a task of its template — the group leaves some of its units behind. A `2B11 mortar` cannot move at all in DCS (maximum speed 0); a unit of the DCS `JTAC` type does not follow a route either (seen in the ParaSim tests, although its maximum speed is that of a rifleman). On 2026-11-30, a group parachuted onto Batumi's runway walked off on its order: its servant followed, its mortar stayed alone where it had landed. The group ends up stretched out, its weapon far behind, and a mortar left alone is lost to the group.

CTLD's own JTAC is a rifleman and walks; the DCS `JTAC` type only appears in a template that asks for it.

### Solution

During a march CTLD orders, a mortar is **carried by its servant**: it leaves the field when the group sets off and comes back, ready to fire, beside its servant where the group arrives or stops. A unit of an immobile type with no servant (the DCS `JTAC`) walks under a mobile stand-in that keeps its unit name, so its laser keeps working, and gets its own type back on arrival. Throughout, CTLD keeps counting the carried mortar as a troop — a pilot who extracts the group in the middle of its march takes the mortar along — and never takes it for a casualty.

The march ends when the group reaches its destination or stops (a fight, a JTAC lasing, an obstacle); the group is then rebuilt where it stands and given no new route.

### User Stories

1. As a pilot who drops a group with a mortar, I want the mortar to arrive with the group, so that the group can use its weapon where it goes.
2. As a pilot, I want the mortar to be back beside its servant where the group arrives, so that the group looks as it was dropped.
3. As a pilot whose group meets the enemy on its way, I want the mortar back where the group stopped to fight, so that it can fire there.
4. As a pilot whose group is held by its own JTAC lasing a target, I want the mortar back at once, so that the group is complete while it waits.
5. As a pilot whose group is blocked by the terrain, I want the mortar back where it stopped, so that nothing is left far behind.
6. As a pilot who extracts a group in the middle of its march, I want its carried mortar counted and taken aboard, so that I do not lose the mortar by picking the group up.
7. As a pilot who unloads that group again, I want its mortar to come back with it, so that the extraction lost nothing.
8. As a pilot, I want the troop count, the weight and the message of an extraction to include a carried mortar, so that the figures are right.
9. As a pilot whose mortar servant is killed during the march, I want the mortar to come back beside another soldier of the group, so that a shot at the crew does not remove the weapon.
10. As a pilot whose whole group is killed during the march, I want nothing to reappear, so that a destroyed group stays destroyed.
11. As a mission maker, I want a group made only of mortars and servants never to be removed as "orphaned servants" while it marches, so that a mortar team survives its own march.
12. As a mission maker whose template uses the DCS `JTAC` type, I want that JTAC to follow its group, so that it is not left behind.
13. As a pilot relying on that JTAC, I want its laser to keep working during and after the march, so that the switch of unit is invisible to me.
14. As a mission maker, I want the JTAC to get its real type back where the group arrives or stops, so that the group is as I configured it.
15. As a mission maker, I want this to apply to every drop path — parachute (virtual and animated), helicopter or vehicle unload, fast-rope, scripted spawn — so that a group behaves the same however it came.
16. As a mission maker, I want it to apply to every route CTLD gives — the default order, a waypoint zone, a template task — so that the behaviour does not depend on where the order came from.
17. As a mission maker whose groups have no immobile unit, I want nothing to change, so that ordinary groups march as today.
18. As a mission maker, I want to know that a route given by another script leaves the mortar behind, as today, so that I am not surprised.
19. As a mission maker, I want to know that a group stopped by a fight does not resume its march, so that I can plan for it.
20. As a script author, I want to know that a group with a DCS `JTAC` unit is recreated at departure and at arrival, so that I look its units up by name.
21. As a server operator, I want a log line when a march starts with carried or stand-in units and when the group is rebuilt, so that I can follow it.
22. As a CTLD developer, I want every route CTLD gives to go through one place, so that the march treatment applies everywhere at once.
23. As a CTLD developer, I want the list of immobile types in one constant, so that adding a type is one line.
24. As the project owner, I want the behaviour checked in game, with the group kept on the ground until I have seen it, so that I can judge what a pilot sees.

### Implementation Decisions

- **One choke point for CTLD's routes.** The troop manager gives a dropped group a route in three places: the route helper used by the default order of ADR 0029 and by the waypoint zone of the shared drop routing; the waypoint-zone route written inline in the helicopter unload; and the route of a template task. All three set a two-point route on the group about 2 s after it appears. They go through one function, where the march treatment applies; a group with no immobile unit gets its route exactly as today. Routes given by other scripts are not seen (a documented limit).
- **Immobile types:** an explicit constant list, `2B11 mortar` and `JTAC`. Not a catalogue setting (no `configVersion` change); a configurable list goes to the roadmap.
- **Carried mortar.** A unit of the list that has a servant (the unit right after it, marked as the servant) is recorded as carried — its name, type and servant — and removed from the field before the route is given. The dead-unit handler ignores the removal: it does not remove the mortar from the group and never takes the group for orphaned servants. The logical troop count of an extraction includes carried mortars (capacity, weight, message), and the extracted group keeps them, so that they come back when it is unloaded.
- **Stand-in.** A unit of the list with no servant: the group is recreated at departure, under its name, every unit where it stands, the immobile unit replaced by its coalition's rifleman (`Soldier M4 GRG` blue, `Infantry AK` red) under the same unit name; the route is then given to the recreated group. The deaths DCS reports for the recreation are ignored. The troop JTAC laser follows, since it looks its unit up by name on every pass.
- **End of the march.** A watch per marching group, every 5 s: arrived when a unit is within 50 m of the route's last point; stopped when no unit has moved more than 5 m in 60 s (a fight, a JTAC lasing — which already halts its group —, an obstacle). Either way the group is recreated where it stands: each immobile unit with its own type, a carried mortar 1 m from its servant, or beside the first surviving unit if the servant died; the recreation's deaths ignored; no new route. A group with no survivor: the notes are cleared, nothing is recreated.
- **Logs:** one INFO line when a march starts with carried or stand-in units, one when the group is recreated (arrived or stopped).
- **Roadmap:** the entry this lot formalizes is replaced by a pointer to ADR 0031; two entries are added — a configurable list of immobile types; resuming the remaining route after a stop.
- **Documentation:** the developer page on troops (EN + FR) describes the march treatment; the mission maker's guide (EN + FR) notes the limits (another script's route; a stopped group does not resume; a group with a DCS `JTAC` unit is recreated twice). **CHANGELOG:** an entry under `[Unreleased]`. No configuration change; no new player-facing text.

### Testing Decisions

- **A good test** observes what a pilot, a mission maker and the log see: which units stand on the field, their types and names, where the mortar comes back, the counts of an extraction, whether a group is removed, the log lines. Not internal fields for their own sake.
- **Seam:** the troop manager's drop routing and its march watch in busted, with DCS stubs for groups, units, their positions and the group rebuild, beside the existing dropped-group and route specs. Tests first, failing for the right reason, for each case: mortar carried at departure and put back beside its servant at arrival; stand-in at departure and real type at arrival; arrival at 50 m; stop after 60 s without moving; no false death and no orphaned-servant removal; extraction mid-march counting the carried mortar and taking it aboard; servant killed, mortar beside a survivor; group annihilated, nothing recreated; a group with no immobile unit unchanged. The existing dropped-group and route specs pass unchanged.
- **Live:** an automatic scenario with no player, over the HTTP runner (never the MCP tool), several kilometres from the user's aircraft (never near a player's unit): a scripted spawn of a test template with a mortar and its servant and a DCS `JTAC` unit, a route of about 300 m; checks at departure (mortar off the field and carried, the JTAC's stand-in under the same name), during the march (the group moves), at arrival (mortar beside its servant, JTAC with its real type). The group stays on the ground until the user has seen it, then the scenario cleans up.

### Out of Scope

- Routes given by other scripts.
- Resuming the march after a stop (roadmap).
- A configurable list of immobile types (roadmap).
- A fire order for mortars.
- Changing the troop counts or the glossary's mortar and servant.

### Further Notes

- Lot ID `FEAT-IMMOBILE-TYPES-MARCH`, branch `feature/FEAT-IMMOBILE-TYPES-MARCH`.
- The DCS `JTAC` type's failure to follow a route comes from the ParaSim tests; its cause is not known. The live scenario checks it again.

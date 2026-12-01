# ADR 0031 — During a march CTLD orders, an immobile unit is carried by its servant or walks under a stand-in, and the group is rebuilt where it arrives or stops

**Date:** 2026-12-01
**Status:** Accepted
**Lot:** `FEAT-IMMOBILE-TYPES-MARCH`.

## Context

A dropped troop group gets a route from CTLD in three cases: its default order (ADR 0029: the nearest enemy, else a random walk), a waypoint zone, or a task of its template. Some unit types never follow a route in DCS. The `2B11 mortar` has a maximum speed of 0; the DCS `JTAC` type, although of the infantry category, did not follow a route in the ParaSim tests. A group containing one sets off and leaves it behind: seen in game on 2026-11-30, a parachuted group walked away while its mortar stayed alone where it had landed. CTLD's own JTAC is a rifleman and walks; the DCS `JTAC` type only appears through a template's `componentTypes`.

DCS can remove one unit from a group, but cannot add a unit to an existing group nor change a unit's type: putting a mortar back or giving a JTAC its type back means recreating the whole group, which makes new DCS objects and makes DCS report deaths.

The user decided that the mortar's servant carries it during the march, as in reality, and that the glossary does not change: the mortar is the counted troop and the weapon, the servant the cosmetic crew.

## Decision

1. **Only the routes CTLD gives**, all through one place: the default order, the waypoint zone, the template task, whatever drop path led there (parachute, helicopter or vehicle unload, fast-rope, scripted spawn). A route given by another script is not seen.
2. **An explicit list of immobile types in the code** (`2B11 mortar`, `JTAC`), not a catalogue setting: their maximum speed alone does not find them (the `JTAC` type has 14.4 m/s).
3. **A unit of the list that has a servant is carried by it.** At departure CTLD records it as carried and removes it; the group marches. A carried mortar still counts as a troop (an extraction mid-march includes it) and its removal is never taken for a death, so a group of mortars and servants is not mistaken for orphaned servants.
4. **A unit of the list with no servant walks under a stand-in.** At departure the group is recreated with a mobile rifleman of its coalition under the same unit name; the troop JTAC laser follows it, since it looks its unit up by name. The recreation's deaths are ignored.
5. **Arrival or stop ends the march.** Every 5 s: a unit within 50 m of the last point (arrived), or no unit having moved more than 5 m in 60 s (stopped: a fight, a JTAC lasing — which halts its group — or an obstacle). The group is then recreated where it stands, each immobile unit with its own type, a carried mortar 1 m from its servant; no new route is given.
6. **A servant killed during the march hands its mortar over**: the mortar comes back beside the first surviving unit. With no survivor, the mortar is lost with its group.

## Alternatives considered

- **Also handle the routes of other scripts.** CTLD does not see those orders; it would have to watch every dropped group for movement. Rejected: costly and fragile for orders CTLD does not own. A known limit, documented.
- **A catalogue setting for the list of immobile types.** One more key (a `configVersion` bump and a catalogue shape) for a need nobody expressed. Rejected for now; recorded in the roadmap.
- **Resume the remaining route after a stop.** The mortar would have to be taken off and put back again at every stop. Rejected as more fragile for a doubtful gain; recorded in the roadmap.
- **The mortar lost with its servant**, or left where the servant fell. A shot at a cosmetic unit would remove the group's weapon, or the mortar would stand apart from its group, which CTLD's counts do not allow. Rejected.
- **Make the servant the counted troop and the mortar its prop.** It would change the troop counts, the templates and the glossary for no change a player sees. Rejected on 2026-11-30.

## Consequences

- A group with a mortar keeps its mortar: it walks without it and finds it again where it arrives or stops, ready to fire.
- A group with a JTAC of the DCS `JTAC` type is recreated twice per march: a script holding one of its DCS objects must look it up again by name. With CTLD's default templates this never happens.
- A group stopped by a fight does not resume its march afterwards.
- A group with a lasing JTAC does not march, as before: the stop ends the march at once.
- A mission script that moves a CTLD group itself still leaves its mortar behind.

# FEAT-AI-PARADROP — AI transports board troop groups and paradrop them on planned drop points

Status: on hold (2026-12-26)

Grill done 2026-12-17, formalised from the roadmap entry "Paradrop — AI transports: board groups, drop them on a
point, then send them to an objective" (asked on 2026-11-30 during the grill of the ParaSimNative integration).

## What was found (2026-12-17)

- Only a pilot paradrops troops (**Parachute Troops** menu). The paradrop path needs a player: it sends its messages to
  the pilot's group, so an AI transport cannot paradrop today.
- A mission script can preload a transport, AI included, with one troop group (`ctld.preLoadTransport`); the call
  replaces what is on board. CTLD already keeps a list of groups on board a transport.
- The paradrop itself (minimum altitude, ParaSimNative animated parachutes or CTLD's virtual paradrop, the group
  rebuilt on the ground) and the order given after landing (the troop template's drop order: the waypoint zone it lands
  in, else the nearest enemy, else a random walk; ADR 0029) are shared and work for any group.
- CTLD's startup report already shows the mission maker what is wrong in a mission at start.

## Problem Statement

A mission maker wants AI transports to carry paratroopers: board one or more troop groups, fly a route, drop each group
on its own drop point, and send each group, once rebuilt on the ground, to its own objective. Today only a pilot can
paradrop, and a dropped group can only go where the general rules send it.

## Solution

Two mission-script functions, used with the Mission Editor's own route:

- the mission maker **boards** troop groups into an AI transport, each linked to a named **drop point** and, if
  wanted, a **target** (a DCS trigger zone);
- on the waypoints above the drop zones, a waypoint action **triggers** a drop point: every group planned for it jumps,
  and each marches to its target once rebuilt on the ground.

CTLD keeps the **drop plan** of each transport, so a later lot can fill the same plan from a naming convention of DCS
zones. At mission start, CTLD reports what it can see is wrong (altitude, names, unused drop points), so the mission
maker does not have to search why a drop did not happen.

## User Stories

1. As a mission maker, I want to board a troop group into an AI transport by script, so that the transport carries
   paratroopers.
2. As a mission maker, I want to board several groups into the same transport, one call each, so that one flight drops
   several groups.
3. As a mission maker, I want to name the transport by its DCS unit name, so that two transports of the same type each
   have their own plan.
4. As a mission maker, I want to name the troop group by its troop template name, as in the catalogue, so that I reuse
   the templates I already have.
5. As a mission maker, I want to link each boarded group to a named drop point, so that I decide where each group
   jumps.
6. As a mission maker, I want to give each boarded group an optional target, the name of a DCS trigger zone, so that
   each group goes to its own objective.
7. As a mission maker, I want boarding to work anywhere and without stock by default, so that a transport can be
   loaded at mission start.
8. As a mission maker, I want an option that applies the same boarding rules as a pilot (inside an active troop pickup
   zone of its coalition, on the ground, template in stock, stock decremented), so that AI rotations use the base's
   stock.
9. As a mission maker, I want to mix both boarding rules in one mission, so that a first flight is preloaded and later
   rotations draw from a base.
10. As a mission maker, I want boarding refused beyond the aircraft's troop capacity, so that a transport never carries
    more than it can.
11. As a mission maker, I want a refused boarding (capacity, zone, stock, in flight) reported to the transport's
    coalition and in the log with its reason, so that I see why a group is missing.
12. As a mission maker, I want only transport types able to paradrop to accept a plan, so that a plan never waits on an
    aircraft that cannot drop.
13. As a mission maker, I want to trigger a drop point from a Mission Editor waypoint action, so that the transport's
    own route decides when the troops jump.
14. As a mission maker, I want every group planned for a drop point to jump when it is triggered, and only those, so
    that several groups can share a drop point and the others stay on board.
15. As a mission maker, I want a group with no drop point planned to stay on board, so that a drop never takes the
    wrong group.
16. As a mission maker, I want CTLD to keep each transport's drop plan and to let a script read it, so that a mission
    script can follow the plan.
17. As a mission maker, I want a drop refused when the transport is below the minimum paradrop altitude, with the
    groups kept on board, so that troops are never dropped too low.
18. As a player of the transport's coalition, I want a message when a planned drop did not happen because the
    transport was too low, so that the crew and the mission know.
19. As a mission maker, I want the same refusal in the log with the transport, its real altitude and the minimum, so
    that I can tune the route.
20. As a mission maker, I want each dropped group, once rebuilt on the ground, to march to the centre of its target
    zone, so that it reaches its objective.
21. As a mission maker, I want the given target to win over a waypoint zone the group lands in, so that my explicit
    order is not overridden by chance.
22. As a mission maker, I want a group with no target to follow today's drop order (waypoint zone, nearest enemy,
    random walk), so that nothing changes when I give no target.
23. As a mission maker, I want an unknown target name logged and the group to follow today's drop order, so that a typo
    does not leave the group idle.
24. As a mission maker, I want the groups on board to die with a transport shot down, so that losses are real.
25. As a mission maker, I want CTLD at mission start to report a drop waypoint whose altitude is below the minimum, so
    that I fix the route before flying it.
26. As a mission maker, I want CTLD at mission start to report an unknown transport name or a transport type that
    cannot paradrop, so that I fix the names.
27. As a mission maker, I want CTLD at mission start to report an unknown target zone name, so that I fix it.
28. As a mission maker, I want CTLD to report a planned drop point that the route never triggers, and a triggered drop
    point with no group planned, so that a forgotten action or a typo shows up.
29. As a mission maker, I want to know that calls made by triggers or other scripts are not seen at start, and are
    covered by the log at run time, so that I know the limits of the start check.
30. As a mission maker, I want both functions documented with a worked example (boarding, the waypoint action, the
    plan, the start messages), in English and in French, so that I can build such a mission alone.
31. As a developer, I want the drop plan to be the single place a later zone naming convention fills, so that the
    trigger can change without touching boarding, dropping or targets.

## Implementation Decisions

- **Script API** (names provisional, fixed in the first ticket): a boarding function taking the transport's DCS unit
  name, a troop template name and options `dropPoint` (name), `target` (DCS trigger zone name, optional) and
  `fromZone` (boarding rule B when true); a drop function taking the transport's unit name and a drop point name. Both
  are mission-script functions like the existing scripting API and return whether they acted.
- **Boarding appends** a group to what the transport carries; it never replaces the cargo.
- **Boarding rule A** (default): anywhere, no stock, within the aircraft's troop capacity from its capabilities; the
  group takes the transport's coalition. **Rule B** (`fromZone`): the same conditions as a pilot loading troops: on
  the ground inside an active troop pickup zone of its coalition that has the template in stock; the stock is
  decremented. A refusal under either rule boards nothing, sends a message to the transport's coalition and writes a
  log line with the reason.
- **Only transport types with `canParachuteDrop`** accept a plan.
- **Drop plan**: kept by CTLD per transport, one entry per boarded group (group, drop point, target). Readable by
  script. It is the seam a future zone naming convention will fill.
- **Drop**: triggering a drop point paradrops every group planned for it on that transport, through the existing
  paradrop path (ParaSimNative or virtual paradrop, group rebuilt on the ground); groups planned for other points, or
  without a plan, stay on board. The paradrop path is split so that its player-only parts (messages to the pilot's
  group) are not needed for an AI transport.
- **Minimum altitude** (`parachuteMinAltitudeTroops`, unchanged): below it, nothing jumps; a message to the transport's
  whole coalition (English text, new i18n keys in the dictionaries) and a log line (transport, real altitude,
  minimum).
- **Target order**: after the group is rebuilt, a given target sends it to its zone's centre, with the same march order
  a waypoint zone gives. The given target comes first; without one, the template's drop order applies unchanged
  (ADR 0029). An unknown target name is logged and the drop order applies.
- **Transport destroyed**: the groups on board are lost with it.
- **Start check** through the startup report: CTLD reads the Mission Editor routes and finds the waypoint actions that
  call the drop function. It reports a waypoint below the minimum altitude (barometric altitude minus the terrain
  height under the waypoint, or radar altitude as given), an unknown transport or one whose type cannot paradrop, an
  unknown target zone, a planned drop point never triggered by the route, and a triggered drop point with no group
  planned. Calls made by triggers or other scripts are not seen at start; the run-time log covers them.
- **No catalogue or ctld-tools change**: no new setting, no `configVersion` bump.

## Testing Decisions

- A good test drives the public script functions and checks what a mission maker or a player sees: groups on board,
  the plan, the groups dropped, the messages, the orders given, the startup report. Not internal tables.
- busted: boarding under rule A and rule B, with every refusal (capacity, type, zone, stock, in flight); appending
  several groups; plan storage and reading; a drop point dropping its groups only; altitude refusal with the coalition
  message; target order, its priority over a waypoint zone, the fallback without a target and with an unknown one; the
  start check on a fake Mission Editor mission (routes, waypoint actions, altitudes, terrain height).
- Prior art: the existing paradrop and drop-order specs (troop drop order, parachute troop names), the preload and
  scripting API specs, the startup report specs.
- Live DCS through the HTTP runner (never the MCP tool): an AI C-130 flying a route with drop waypoints, two groups
  boarded for two drop points with two targets, then each group seen rebuilt and marching to its target; one waypoint
  below the minimum to see the refusal. Nothing spawned near the user's aircraft.
- Docs build `mkdocs build --strict`.

## Out of Scope

- Building drop plans from a naming convention of DCS zones tied to an AI transport (a later lot; this lot only
  prepares the plan it will fill).
- Moving targets (a unit, a ship).
- Following a route drawn in the Mission Editor on a template group (separate roadmap entry).
- Any change to the pilot's paradrop menus.
- Vehicles and crates paradropped by AI transports.

## Further Notes

- Docs, English and French: the mission-maker page on scripting AI transports (both functions, the waypoint action,
  the plan, the start messages, a worked example), the developer troops page; CHANGELOG `[Unreleased]` **Added**.
- To settle in the first ticket: the start check compares the plan with the route, but boarding is usually called by a
  mission-start script that may run after CTLD's own start; the plan-versus-route part of the check may need to run a
  few seconds after start rather than at CTLD's initialisation.
- The roadmap entry is removed in the lot's first commit and replaced by a note pointing to this lot.

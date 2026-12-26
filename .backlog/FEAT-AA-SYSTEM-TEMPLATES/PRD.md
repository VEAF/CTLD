# FEAT-AA-SYSTEM-TEMPLATES — AA systems as editable templates, oriented by the pilot

Status: ready

Grill done 2026-12-26 with the maintainer, started from GitHub issue VEAF/CTLD#391 (reported by The-Skull: AA systems
built from crates ignore the heading of the helicopter and of the crates; the Patriot stays blind to the west and the
north). The maintainer chose to widen the fix into a parametric, template-based handling of AA systems. One lot, one
branch, one final PR: nothing ships before everything works and the maintainer validated it in game.

## What was found (2026-12-26)

- The six AA systems (HAWK, NASAMS, KUB, BUK, Patriot, S-300) are templates hard-coded in the engine; their crates are
  in the catalogue. A mission maker can change neither a template nor add one without touching code.
- Unpacking: the site centre is 100 m ahead of the transport's nose; every crate of the system within the assembly
  distance counts; crate positions and headings are not used otherwise.
- Layout: always a 50 m ring split into one equal arc per part, starting from north; each unit faces outward (its
  heading is its bearing on the ring). The site therefore always has the same orientation relative to north. Patriot
  radars land at 090 and 135; `Patriot str` traverses ±55° and `Patriot ln` ±110° (dcs-lua-datamine), so the site covers
  roughly 035 to 190 and nothing else.
- AI delivery (an AI transport landing in a drop-off zone with an AA system) has its own copy of the layout: centred on
  the transport itself, no heading used, a part's units spread on the whole ring (Patriot radars at 090/270).
- Crate stacking (`AASystemCrateStacking`) multiplies a part's units on the same ring: 16 Patriot launchers end up
  about 5 m apart.
- Rearm and repair respawn the group with the same positions and headings (ADR 0028: new group first, old one
  removed once it exists).
- Legacy CTLD placed each part on the centroid of its own crates with their average heading (arithmetic mean, wrong
  around north), random heading for crate-less parts; parts overlapped, which PR #101 fixed with the ring.
- Scenes (ADR 0006) already place objects by angle, distance and heading relative to the transport's position and
  heading at deployment ("polar" steps, `ctld.utils.getRelativeCoords`). They spawn objects one by one and carry Lua
  functions; an AA system must be one DCS group spawned at once.
- Nothing prevents two crates from sharing the same weight today (engine or ctld-tools).

## Problem Statement

A pilot who builds an AA system cannot choose where it defends: the site always comes out with the same orientation
relative to north, and a sector-limited system such as the Patriot is blind on most of the circle. Bringing more
crates piles units on top of each other. A mission maker cannot adapt a system's layout, nor offer a variant, without
editing code; the AI delivery gives yet another layout. Once deployed, a site cannot be turned.

## Solution

AA systems become **templates in the catalogue**, drawn in a small graphical **AA system template editor** in
ctld-tools, and deployed by **one engine path** shared by pilots and AI:

- The **main defence axis** of a site is the heading of the aircraft at unpacking (pilot) or at landing (AI); the site
  centre is 100 m ahead of it. The template is drawn relative to that axis: the first sector-limited element (for
  example the first Patriot radar) faces it.
- Each template element can tick **over-crating options**, applied when the pilot brings extra complete crate sets:
  cover the circle, densify the sector, add a second ring, enlarge the ring.
- A template can be ticked **re-orientable**: a pilot landed near the site can then rotate it 45° left or right, or
  align it on their own heading, from the CTLD menu.
- Messages announce the **main defence axis**.
- The editor shows a top view with a small helicopter and an arrow for the main axis, the site 100 m ahead, one icon
  per unit drawing its traverse sector, dashed rings, a "Propose a layout" button, and opens, resets, duplicates and
  saves templates. A duplicated template gets its own crates, with weights in the original system's series.

This is a deliberate deviation from legacy behaviour (crate-driven orientation), asked by the maintainer.

## User Stories

1. As a pilot, I want the AA system I unpack to defend in the direction my helicopter's nose points, so that I choose the threat axis.
2. As a pilot, I want a sector-limited system such as the Patriot to face my heading with its first radar, so that the main threat is covered.
3. As a pilot, I want the deployment message to tell me the main defence axis in degrees, so that I know where the site defends without looking at each unit.
4. As a pilot, I want the message to say "main" axis, so that I understand a large site can also defend other directions.
5. As a pilot, I want the site centre to stay 100 m ahead of my nose, so that nothing spawns under or around my aircraft.
6. As a pilot, I want to bring a second set of Patriot radar crates and get a radar facing the opposite direction, so that the site covers 360°.
7. As a pilot, I want extra launchers to fill the defended sector when the template says so, so that more missiles answer a saturation attack.
8. As a pilot, I want extra units to go on a second ring when the template says so, so that one bomb cannot hit two launchers.
9. As a pilot, I want the ring to grow with the number of units when the template says so, so that units never stand on each other.
10. As a pilot, I want extra units to appear only when a complete crate set is brought, so that the stacking rule stays the one I know.
11. As a pilot, I want rearm and repair to keep the site's positions and headings, so that a rearmed site still defends the same way.
12. As a pilot landed near a re-orientable site, I want a "Rotate 45° left" entry, so that I can correct its orientation.
13. As a pilot landed near a re-orientable site, I want a "Rotate 45° right" entry, so that I can correct it the other way.
14. As a pilot landed near a re-orientable site, I want an "Align on my heading" entry, so that one respawn turns the site to where my nose points.
15. As a pilot, I want the re-orientation menu only within the rearm distance of a site, so that turning a site needs a trip there.
16. As a pilot near several sites, I want a list of the nearby sites named by type, bearing and distance, so that I pick the one to turn.
17. As a pilot near a single site, I want the entries to act on it directly, so that I do not go through a one-item list.
18. As a pilot, I want a re-oriented site to be the same system (same units, same ammunition state as a rearm would keep), so that turning it is not a free rearm or repair.
19. As a pilot, I want a site whose template is not re-orientable to offer no such menu, so that the mission maker's choice holds.
20. As a mission maker, I want an AI transport delivering an AA system to deploy it exactly like a pilot, oriented by the transport's heading at landing, so that both paths give the same site.
21. As a mission maker, I want the AI delivery message to the coalition to announce the main defence axis, so that players know where the delivered site defends.
22. As a mission maker, I want AA system templates in the catalogue, so that I can change or add systems without code.
23. As a mission maker, I want the six current systems as default templates, so that a mission works without any editing.
24. As a mission maker, I want an older mission configuration completed with the default templates by ctld-tools, so that my mission keeps its AA systems after the update.
25. As a mission maker, I want to declare a system by its list of elements and the crates that build them, so that I work per system, not per unit.
26. As a mission maker, I want each element shown as an icon on a top view, so that I see the site as it will be deployed.
27. As a mission maker, I want a small helicopter with an arrow ahead showing the main axis, and the site 100 m ahead of it, so that I see how the site will sit relative to the pilot.
28. As a mission maker, I want each icon to draw its traverse sector (a cone for a limited unit, a full circle for a 360° one), so that I read the site's coverage at a glance.
29. As a mission maker, I want a dashed ring as a frame and a "place on the ring" action, so that elements spread evenly without manual work.
30. As a mission maker, I want to move and rotate each icon with the mouse, so that I adjust the layout by hand.
31. As a mission maker, I want a "Propose a layout" button applying the rules (sector-limited elements face the axis, 360° elements spread on the ring, minimum spacing kept), so that I start from a sensible layout.
32. As a mission maker, I want each element's traverse prefilled from a table built from the datamine dataset, and editable, so that the layout is right from the start and mod types stay possible.
33. As a mission maker, I want to tick the over-crating options per element, with a default for the whole system, so that radars and launchers behave differently.
34. As a mission maker, I want ticking "second ring" to show a second dashed ring around the first, with a radius I can drag, so that I see where extra units will go.
35. As a mission maker, I want to tick "re-orientable after deployment" per template, so that I decide whether pilots may turn the site.
36. As a mission maker, I want to open any existing template (default or mission) in the editor, modify it and save it, so that I can adjust templates later.
37. As a mission maker, I want a "Reset to default" button on a modified default template, so that I can undo my changes.
38. As a mission maker, I want a "Duplicate" button creating a named variant without touching the original, so that I build a slightly different system safely.
39. As a mission maker, I want a duplicated template to get its own crates with their own labels, so that the pilot chooses the variant by ordering its crates and no system is ever confused with another.
40. As a mission maker, I want the new crates' weights taken automatically in the original system's weight series, so that variants stay visibly related.
41. As a mission maker, I want duplication refused with an explanation when the series is full, so that template creation stays within the design limit of the system.
42. As a mission maker, I want ctld-tools to refuse saving a configuration where two crates share a weight, naming them, so that no crate is mistaken for another.
43. As a mission maker, I want the engine to log a duplicate crate weight at mission start, so that a configuration edited outside ctld-tools is caught.
44. As a mission maker, I want the documentation (EN and FR) to explain templates, the main axis, over-crating options and re-orientation, so that I can use them without reading code.
45. As a developer, I want template positions stored as angle, distance and heading relative to the main axis, the convention of scene polar steps, so that both formats stay compatible and share one tested calculation.
46. As a developer, I want one deployment function used by unpack, AI delivery and re-orientation, so that the layouts cannot drift apart again.
47. As a developer, I want an ADR recording the decision and the deviation from legacy, so that a future reader knows why orientation no longer follows the crates.

## Implementation Decisions

- **Catalogue**: a new list of AA system templates in the catalogue (new `configVersion`, a new catalogue shape file,
  ctld-tools completion of older configurations with the defaults). A template holds: name, side, menu section,
  "all crates" label, count/limit fields used today, its elements (DCS type, description, crate reference or
  crate-less, unit positions), the repair crate, the re-orientable flag. Each unit position: angle and distance
  relative to the main axis and the site centre, and a heading relative to the axis (scene polar convention). Each
  element: traverse (degrees, prefilled from the datamine table, editable) and over-crating options.
- **Over-crating options** (per element, with a system default), applied per extra complete crate set:
  1. cover the circle: the N sets are spread evenly, each turned by 360°/N around the centre (2 sets: opposite);
  2. densify the sector: extra units are inserted within the element's sector, same facing;
  3. second ring: extra units go on an outer ring at a template-defined radius, same facing;
  4. enlarge the ring: the ring radius grows so that a minimum spacing between units is kept; combinable with 1 and 2.
  The minimum spacing is a template (or system-wide) setting.
- **Clearance from the aircraft** (maintainer, 2026-12-26): a ring that grows (enlarge the ring, second ring, many
  units) must never reach the landed aircraft. The distance from the aircraft to the site centre is therefore not a
  fixed 100 m: it is at least 100 m, and grows so that the farthest unit of the computed site stays a clearance away
  from the aircraft (clearance value to set in ticket 03). The editor's helicopter sits at that same distance.
- **One deployment path**: unpack (pilot), AI delivery and re-orientation compute the site with the same function
  from (template, centre, axis, extra crate sets). Axis = the aircraft's heading at unpacking or landing; centre = 100 m
  ahead of the aircraft for both. AI delivery's own layout code goes away.
- **Rearm and repair** keep respawning the group with its current positions and headings (ADR 0028 unchanged).
- **Re-orientation**: only for templates ticked re-orientable; menu for a pilot landed within `aaRearmDistance` of a
  site; entries "Rotate 45° left", "Rotate 45° right", "Align on my heading"; with several sites in range, a list named
  "<template name> — <bearing>° <distance> m" from the helicopter, refreshed with the menu. A rotation respawns the
  group around its centre with rotated positions and headings, new group first (ADR 0028). A rotation must not be a
  free rearm: the ammunition level must be the same before and after. To study first (ticket): whether each unit's
  ammunition can be read before the rotation (for example `Unit.getAmmo`), and whether a level can be imposed on the
  respawned units; then decide what happens if it cannot (for example refuse the rotation while the site is not full,
  or accept the gap), with the maintainer.
- **Messages**: unpack, re-orientation and AI delivery messages state the main defence axis in degrees ("main
  defence axis 270°"); new i18n keys EN + FR.
- **Template lookup**: a crate still identifies exactly one template; variants always have their own crates.
- **Crate weights**: duplication allocates the first free weights in the original system's series (two decimals,
  .01 to .99) across the whole mission configuration; refused when the series is full. ctld-tools refuses saving a
  configuration with duplicate crate weights and names them. The engine logs duplicate weights at start.
- **AA system template editor** (ctld-tools web app): top view with a small helicopter and a main-axis arrow, the site
  100 m ahead; one icon per unit drawing its traverse sector; dashed main ring and, when ticked, a dashed second ring
  with a draggable radius; "place on the ring"; drag to move, rotate per icon; "Propose a layout" (sector-limited
  elements face the axis, 360° elements spread on the ring, minimum spacing); open an existing template, save, "Reset
  to default", "Duplicate". The datamine traverse table ships with ctld-tools.
- **Default templates** (maintainer, 2026-12-26, replaces the earlier "redrawn for tactical use"): the six default
  templates reproduce exactly the CTLD 2 layout (50 m ring, one equal arc per element from the axis, each unit facing
  outward), turned by the main defence axis. Tactical layouts come from "Propose a layout" or the mission maker's own
  templates.
- **Active templates**: each template has an "active" tick. An inactive template is gone from the mission: its crates
  are not offered in Request Equipment, a crate of it already on the ground does not unpack (message to the pilot),
  its AI delivery is refused (log line), and ctld-tools warns when an AI zone or a stock still names it.
- **Personal template library** (ctld-tools): the mission maker's own library, outside any mission, holding the six
  CTLD 2 templates and their own, each one markable "in my default set". A mission without a CTLD configuration gets
  the mission maker's default set when ctld-tools installs CTLD into it (the six CTLD 2 templates without a
  library). An existing mission is never changed by itself; "Import from my library" adds templates on request. An
  imported template keeps its crate weights when they are free in the mission, else gets new ones in its series
  (same rule and limit as "Duplicate"). The library folder is chosen by the user (a default in the user profile,
  changeable to any folder, for example on another disk); it never goes into a mission or a repository.
- **ADR**: "AA systems: templates as data, one site axis, one deployment for pilots and AI", including the shared
  polar convention with scenes and the deliberate deviation from legacy.
- **Glossary** (`CONTEXT.md`): AA system template, main defence axis, over-crating, AA system template editor,
  re-orientable site.

## Testing Decisions

- Good tests check behaviour seen from outside: the positions, headings and types handed to DCS for a given template,
  centre, axis and crate count; menu entries and messages; ctld-tools validation results and editor state. Not
  internal helpers.
- busted (engine): the deployment function (axis rotation, centre ahead, each over-crating option, minimum spacing,
  second ring), unpack and AI delivery giving the same site for the same axis, re-orientation (±45°, align, list with
  several sites, no menu when not re-orientable, out of range), rearm/repair unchanged, duplicate-weight log, the
  default templates reproducing their drawn layout. Prior art: the existing AA assembly, rearm and repair specs.
- pytest (ctld-tools): catalogue completion with the default templates, duplicate-weight refusal, weight allocation in
  the series and refusal when full. Prior art: the completion and catalogue shape tests.
- vitest (ctld-tools web): editor actions (place on ring, propose a layout, drag/rotate, second ring radius, reset,
  duplicate, save). Prior art: the existing list editor tests.
- Live DCS: unpack a Patriot and a HAWK at two headings, an extra radar set (cover the circle), re-orientation entries,
  an AI delivery; tier per scenario; the maintainer validates the default templates in game before the PR.
- Coverage ratchet holds.

## Out of Scope

- Over-crating option "detached site" (extra sets form a small group a few hundred metres away): roadmap.
- Re-orienting a deployed site (the CTLD menu entries of stories 12-19 and 35, tickets 01 and 05): moved to the
  roadmap on 2026-12-26, see "AA system — re-orient a deployed site" in `dev/roadmap.md`.
- Re-orienting a site from anywhere or by mission script: roadmap.
- A build animation played by a scene before the final group appears: roadmap.
- Opening the template editor to scenes made only of polar steps: roadmap.
- Any change to non-AA crates, vehicles or scenes beyond the duplicate-weight checks.

## Further Notes

- Fixes GitHub issue VEAF/CTLD#391; its author offered to fly the tests. A reply is drafted for the maintainer's
  approval before posting.
- One branch, one PR at the end; each ticket is committed on the branch with its tests.
- CHANGELOG `[Unreleased]` must be re-created (none since 2.3.0).

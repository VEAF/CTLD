# FEAT-CRATE-SECTION-VISIBILITY

**Status:** merged (PR #383). Compacted from `FEAT-CRATE-SECTION-VISIBILITY/` on 2026-12-23; the ticket files live on in git history.

GitHub issue #380: a mission maker can hide crate sections from the F10 Request Equipment menu (`hiddenCrateSections`, ticked in ctld-tools) and empty a section in one click; empty submenus are no longer shown. ctld-tools also folds its Mission data panels and crate sections, offers only aircraft in the aircraft list, and uses the refreshed DCS datamine; README donation link fixed. busted + web tests + live check.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-hide-a-section-from-request-equipment` | done | 01 — Hide a crate section from the F10 Request Equipment menu |
| `02-hide-and-empty-from-the-crates-editor` | done | 02 — Hide and empty a section from the ctld-tools crates editor |
| `03-fold-panels-and-sections` | done | 03 — Fold the Mission data panels and the crate sections |
| `04-refresh-datamine-and-filter-aircraft-list` | done | 04 — Refresh the datamine and offer only aircraft in the aircraft list |
| `05-document-the-lot` | done | 05 — Document the lot |
| `06-live-check` | done (issue reply after the merge) | 06 — Live check in DCS and in ctld-tools |

## PRD

# FEAT-CRATE-SECTION-VISIBILITY — hide crate sections from the F10 menu, and lighter editing in ctld-tools

Status: done

Grill done 2026-12-17, from GitHub issue VEAF/CTLD#380 (a mission maker building a single-player mission who only
needs one or two vehicle crates and wants the other crate sections out of the F10 CTLD menu; the same issue reports
the README donation link broken, and the author worked out by himself how to add the AH-6L mod aircraft).

## What was found (2026-12-17)

- The crate catalogue is a map of **crate sections** (Combat Vehicles, Artillery, Support, SAM short range, Drone,
  SAM mid range, SAM long range), each a list of crates. The pilot's Request Equipment menu has one submenu per
  section and per logistics zone in range. The submenu is added even when the section is empty, or holds only the
  other coalition's crates, or only JTAC crates while JTAC drops are off: the pilot then opens an empty submenu.
- Nothing lets a mission maker keep a section out of that menu. In ctld-tools, the crates editor can add and remove
  crates one by one, but cannot add, remove or rename a section; emptying a large section takes one click per crate.
- AA systems name their section only as a reference: at run time their parts are matched by DCS type. Removing or
  hiding the SAM crates only makes those systems unrequestable, like removing any other crate.
- JTAC crates also appear in a second menu, Request JTAC Equipment, governed by `JTAC_dropEnabled`.
- The "Mission data" panels of ctld-tools (aircraft capabilities, crate catalogue, troop templates, extractable groups,
  logistic units, troop zones, waypoint zones, …) all share one frame; long lists make the page tedious to scroll.
- ctld-tools' "add an aircraft type" list is the full datamine type list (1,143 stock types: vehicles, statics,
  ships, fortifications…), because one list serves every DCS-type field; only 141 planes and 26 helicopters are
  aircraft. Mod aircraft are not in it (they are typed by hand after being declared as mod types).
- The datamine list is pinned on DCS 2.9.26 (datamine commit `dc7d15e`, 2026-05-01); the datamine is now at DCS
  2.9.33.31054 (commit `583a4df`, 2026-12-09).
- The README's "Buy me a coffee" link (`https://coff.ee/veaf_zip`) answers HTTP 500; the long address
  `https://buymeacoffee.com/veaf_zip` works and shows the maintainer's page.

## Problem Statement

A mission maker who only needs a few crates cannot make the F10 Request Equipment menu show only those: every crate
section appears, even an empty one, and the only way to thin it out is to delete crates one by one, which still
leaves empty submenus. Editing in ctld-tools is heavy on long configurations: every panel and crate section is always
unfolded, and the aircraft list offers hundreds of types that are not aircraft. The donation link in the README is
broken.

## Solution

- In ctld-tools, each crate section gets a **Hide on F10 menu** checkbox next to its title. A hidden section stays in
  the configuration, its crates keep working everywhere (unpacking, AA systems, scripts), but the section no longer
  appears in the pilot's Request Equipment menu. Unticking it brings the section back.
- The F10 menu no longer shows a section submenu with nothing the pilot can request: an empty section, a section
  holding only the other coalition's crates, or only JTAC crates while JTAC drops are off.
- Each crate section also gets an **empty the section** button that removes all its crates in one click, after one
  confirmation; the section stays, empty, with its add-crate button.
- Every "Mission data" panel and every crate section can be **folded** to its title line with an arrow; the fold state
  is remembered by the browser and never touches the configuration.
- The "add an aircraft type" list offers only planes and helicopters; every other DCS-type field keeps the full list.
- The DCS type data is refreshed from the latest datamine.
- The README donation link points to the working address.

A configuration without the new setting behaves as today, apart from empty submenus no longer being shown.

## User Stories

1. As a mission maker, I want to hide a crate section from the F10 menu with one checkbox, so that pilots only see the
   crates my mission is about.
2. As a mission maker, I want a hidden section to stay in my configuration, so that I can bring it back later without
   re-entering its crates.
3. As a mission maker, I want the crates of a hidden section to keep working for unpacking, AA systems and scripts, so
   that hiding a menu entry never breaks something else in my mission.
4. As a mission maker, I want the Request JTAC Equipment menu to stay governed by its own switch, so that hiding a
   section does not silently change the JTAC menu.
5. As a mission maker, I want a mission without the new setting to keep its menus, so that upgrading CTLD does not
   change my existing missions unexpectedly.
6. As a pilot, I want the Request Equipment menu to show no empty submenu, so that I do not open a section to find
   nothing in it.
7. As a pilot of one coalition, I want sections that only hold the other coalition's crates to stay out of my menu,
   so that my menu shows what I can actually request.
8. As a pilot, I want sections that only hold JTAC crates to disappear when JTAC drops are off, so that my menu has no
   dead entry.
9. As a mission maker, I want to empty a crate section in one click, so that I do not click once per crate.
10. As a mission maker, I want a confirmation that tells me how many crates will go before a section is emptied, so
    that a stray click does not wipe a section.
11. As a mission maker, I want an emptied section to stay with its add-crate button, so that I can refill it with the
    one or two crates I need.
12. As a mission maker, I want an emptied section to vanish from the F10 menu on its own, so that I do not also have to
    tick Hide on F10 menu.
13. As a mission maker, I want to fold every "Mission data" panel to its title line, so that I reach the panels I am
    working on without scrolling through the others.
14. As a mission maker, I want to fold each crate section separately, so that a long catalogue shows only the sections
    I am editing.
15. As a mission maker, I want my fold choices remembered when I reopen ctld-tools, so that I find my workspace as I
    left it.
16. As a mission maker, I want folding never to change my configuration, so that a display choice never travels with
    the mission.
17. As a mission maker, I want everything unfolded the first time, so that nothing is hidden from me by default.
18. As a mission maker, I want a folded panel to still show its title, raw key and "changed" badge, so that I can see
    at a glance where I made changes.
19. As a mission maker, I want the "add an aircraft type" list to offer only planes and helicopters, so that I do not
    scroll past depots, mortars and excavators.
20. As a mission maker, I want every other DCS-type field to keep the full list, so that crates, loadable vehicles and
    AI zone stocks can still name any stock type.
21. As a mission maker, I want to type a mod aircraft by hand once it is declared as a mod type, so that aircraft such
    as the AH-6L can carry crates and troops.
22. As a mission maker, I want the documentation to explain how to add a mod aircraft, so that I do not have to guess
    it as the issue's author did.
23. As a mission maker, I want ctld-tools' type list to match the current DCS version, so that recent stock units are
    offered and checked.
24. As a mission maker, I want validation to keep checking against every stock type, so that a typo in a crate or a
    vehicle list is still caught.
25. As a developer, I want a CI check that every hidden section in the shipped catalogue exists, so that a change
    renaming or removing a section must also fix the hidden list.
26. As a developer, I want the engine to ignore an unknown hidden section name with one line in dcs.log, so that a
    hand-written configuration never breaks a mission and the cause can still be found.
27. As a mission maker, I want the new setting described in the settings table and in ctld-tools, so that I know what
    it does and that it only affects the F10 menu.
28. As a supporter of CTLD, I want the README donation link to work, so that I can support the maintainer.
29. As the issue's author, I want an answer that explains the new options and confirms how to add the AH-6L, so that
    I know my request was handled.

## Implementation Decisions

- **Catalogue**: a new setting `hiddenCrateSections`, a list of crate section names, present in the default
  catalogue as an empty list (absent or empty = nothing hidden). Adding the key raises `configVersion` 2.7.0 → 2.8.0
  with a new catalogue shape, a schema entry (group, description EN + FR) and a line in the settings table (EN + FR).
  The structure of the crate catalogue itself does not change.
- **No orphan handling for users**: ctld-tools cannot create, rename or remove a section, so a user cannot make a hidden
  name stale; ctld-tools shows no warning about it. A program change that renames or removes a section must fix the
  list: a CI check verifies that every name in the shipped catalogue's `hiddenCrateSections` is a section of its crate
  catalogue. The engine ignores a name that matches no section, writing one line to dcs.log and nothing to anyone in
  the game.
- **Runtime menu**: the Request Equipment builder skips a hidden section. In the same change it skips a section with
  nothing the player can request (no crate for the player's coalition, or only JTAC crates while JTAC drops are off,
  or no crate at all). Nothing else changes: crates stay found by weight, unpackable, usable by AA systems (matched by
  DCS type), scripts and preloaded crates; the Request JTAC Equipment menu keeps following `JTAC_dropEnabled`.
- **ctld-tools crates editor**: each section title carries a fold arrow, a Hide on F10 menu checkbox (adds or removes
  the section's name in `hiddenCrateSections`) and an "empty the section" button. Emptying asks one confirmation naming
  the section and the number of crates, the same for every section (no AA special case), then removes every crate and
  keeps the section with its add-crate button.
- **ctld-tools folding**: the shared "Mission data" panel frame carries a fold arrow, so every such panel folds
  (aircraft capabilities, crate catalogue, troop templates, extractable groups, logistic units, troop zones, waypoint
  zones, and any later one). A folded panel or section keeps only its title line (label, raw key, changed badge). The
  state is stored in the browser per panel and per section name, everything unfolded by default, never written to
  the configuration, independent of Hide on F10 menu.
- **ctld-tools aircraft list**: the "add an aircraft type" list is filtered to the datamine categories Planes and
  Helicopters. Every other DCS-type field keeps the full list; validation keeps the full set (plus declared mod
  types). A mod aircraft is still typed by hand.
- **Datamine refresh**: the pinned datamine reference moves to the latest commit at implementation time (DCS
  2.9.33.31054 on 2026-12-09), and both generated type lists (ctld-tools' bundled list and the CI lint's list) are
  regenerated. A type of the shipped catalogue renamed or removed by DCS is fixed in the catalogue in the same ticket.
- **README**: the donation link becomes `https://buymeacoffee.com/veaf_zip`.
- CONTEXT.md: the term **Crate section** (added during the grill). No ADR: every decision is easily reversed.

## Testing Decisions

- A good test checks what a mission maker or a pilot can observe: the F10 menu entries CTLD builds for a player, the
  configuration ctld-tools writes, what the editor shows; not internal tables.
- **busted (engine)**, tests first: a hidden section has no submenu; an empty section, a section holding only the other
  coalition's crates, and a JTAC-only section with JTAC drops off have none either; an unknown hidden name is ignored
  and logged once; without the setting the menu is today's menu (minus empty submenus); a hidden section's crates are
  still found by weight. Prior art: the existing Request Equipment menu specs and their fake menu manager.
- **CI catalogue**: `configVersion` 2.8.0 with its shape file (`test_catalogue_shape.py`); the new guard on the shipped
  catalogue's hidden names.
- **ctld-tools Python**: the schema entry of `hiddenCrateSections` (prior art: the schema coverage and setting
  description tests); the regenerated datamine still knows every type the shipped catalogue uses.
- **ctld-tools web** (vitest): the checkbox adds and removes the name; "empty the section" asks for confirmation and
  keeps the section; the fold state is restored from browser storage and defaults to unfolded; the aircraft list holds
  only planes and helicopters while crate fields keep every type. Prior art: the existing editor component tests.
- **Live DCS**: an automatic scenario through the HTTP runner (never the MCP tool) hides one section, empties another,
  rebuilds the Request Equipment menu of a transport inside a logistics zone, reads the F10 menu tree and restores
  everything; then the user's visual check of the F10 menu from the user's own helicopter. Nothing is spawned near the
  user's aircraft.
- **User check in ctld-tools**: the user opens the "add an aircraft type" list and checks that it offers only aircraft
  (planes and helicopters), and that a crate's DCS type field still offers the full list (vehicles, statics…), proof
  that the full list is still held by ctld-tools.

## Out of Scope

- A runtime function to hide or show a section during a mission (noted in `dev/roadmap.md`).
- Creating, deleting or renaming crate sections, in ctld-tools or elsewhere.
- Per-coalition hiding of a section.
- Any change to the Request JTAC Equipment menu, the troop menus or other F10 menus.

## Further Notes

- Documentation (EN + FR): the mission-maker crate catalogue page (hiding, emptying, empty sections not shown), the
  settings table, the ctld-tools page (folding, filtered aircraft list, how to add a mod aircraft: declare it as a mod
  type, then type its exact type id); the pilot crates page (the menu shows only the sections available); the
  developer crates subsystem page and the DCS data README (new pin); CHANGELOG `[Unreleased]` (Added: the setting,
  folding, emptying; Changed: empty submenus no longer shown, aircraft list filtered, datamine refreshed; Fixed: the
  donation link); a roadmap entry for the runtime function.
- A reply to the issue's author (EN) is drafted after the merge and posted only once the user has approved its text.

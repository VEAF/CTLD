# FIX-PARACHUTE-TROOP-NAMES

**Status:** merged (PR #373). Compacted from `FIX-PARACHUTE-TROOP-NAMES/` on 2026-12-23; the ticket files live on in git history.

GitHub issue #363: parachuted troops are named `<template>-<id>` (units `<template>-<id>-<n>`), unlike landed troops (`TroopGrp_<sanitised template>-<id>`, units `<ROLE>-<id>`), so tools that recognise CTLD troops by name miss them. Both parachute paths (virtual and ParaSimNative) now use the landed names. busted + live check.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-parachuted-troops-named-like-landed` | merged (PR #373) | 01 — Parachuted troops are named like landed troops |
| `02-live-check-parachute-names` | merged (PR #373; live check 2026-12-14) | 02 — Live check in DCS: parachuted troops carry the landed troops' names |

## PRD

# FIX-PARACHUTE-TROOP-NAMES — parachuted troops are named like landed troops

Status: merged (PR #373)

Reported in GitHub issue #363 (2026-12-09, by veaf-Sharko, against `published-v2.2.1`), confirmed in the source on
`develop` (8378da7) on 2026-12-14. Grill done 2026-12-14.

## What was found (2026-12-14)

- Troops unloaded on the ground are spawned through the object registry: the group is named
  `TroopGrp_<sanitised template>-<id>` and each unit `<ROLE>-<id>` (`INF`, `MG`, `RPG`, `JTAC`, `MORTAR`, `SVNT`…,
  one unique id per unit).
- Troops dropped by parachute, virtual or animated (ParaSimNative), get the group name `<template>-<id>` (the raw,
  free-text template name plus a unique id, from the collision fix of #103) and unit names
  `[SVNT-|JTAC-]<template>-<id>-<n>` (Mission Editor `GroupName-N` style). Both parachute paths build their names
  from the same group name.
- Tools outside the mission recognise CTLD troops by name: the reporter's stats collector takes a group whose name
  starts with `TroopGrp_` as CTLD troops, so it misses parachuted troops and their kills.
- The role of each unit is available in the parachute path (the template's unit descriptions carry it as their name
  prefix), contrary to the issue's assumption.
- Inside CTLD, unit names are read only for their `JTAC` / `SVNT` prefix (JTAC detection, servant filter); the
  `TroopGrp_` prefix itself is read by nothing. Pre-placed JTAC detection looks for "jtac" in a group name, which a
  JTAC template's name gives in both forms.

## Problem Statement

A server admin whose tools recognise CTLD troops by name, such as a stats collector crediting kills to a drop, sees
landed troops but not parachuted ones: the same template gets two naming schemes depending on how it reached the
ground, and a parachuted group's name, being free text, cannot be told apart from a Mission Editor group.

## Solution

A parachuted group, virtual or animated, is named exactly like a landed one: the group `TroopGrp_<sanitised
template>-<id>`, each unit `<ROLE>-<id>`. The unique ids keep groups from colliding (#103). `JTAC` and `SVNT` stay at
the start of the unit names, where CTLD looks for them. A requested change of the parachute names (issue #363, the
user's decision of 2026-12-14).

## User Stories

1. As a server admin, I want a parachuted troop group's name to start with `TroopGrp_`, so that my tools recognise it
   as CTLD troops, as they already do for landed troops.
2. As a server admin, I want each parachuted unit named `<ROLE>-<id>` like a landed unit, so that a tool reading unit
   names sees the same scheme whatever the delivery.
3. As a server admin, I want the stats of a drop to credit the kills of parachuted troops, so that the drop counts.
4. As a pilot, I want two groups dropped from the same template never to collide, so that the second drop does not
   replace the first.
5. As a pilot, I want a parachuted JTAC to keep lasing, so that the drop is still useful.
6. As a pilot, I want a mortar's servant to stay a servant (not counted as a troop, not lasing), so that capacity and
   counts stay right.
7. As a pilot, I want to pick a parachuted group up again and redeploy it, so that the field pickup still works.
8. As a pilot, I want the animated parachute (ParaSimNative) and the virtual one to give the same names, so that the
   drop path does not matter.
9. As a mission maker or scripter, I want the CHANGELOG to say the parachute names changed, so that a script matching
   the old names can be adapted.
10. As a developer, I want the troops page to state the naming scheme, so that I do not have to read the code.
11. As the reporter of issue #363, I want the issue closed by the fix, so that I know which version carries it.
12. As a maintainer, I want tests on both parachute paths and a live check, so that the names cannot drift apart
    again.

## Implementation Decisions

- **Group name**: both parachute paths name the group `TroopGrp_<sanitised template>-<id>`, the prefix and the
  sanitising being those of the landed troops' registry entry, `<id>` a fresh unique id.
- **Unit names**: each unit is named `<ROLE>-<id>` with a fresh unique id per unit, the role being the unit
  description's name prefix in the template (`JTAC` for a JTAC, `SVNT` for a servant). The fallback when the template
  is not found (units of a default soldier type) uses the infantry role.
- The animated path hands these names to ParaSimNative (its contract is unchanged: it takes the names CTLD gives).
- JTAC registration, the servant filter, dropped-group registration, the dropped-group order and the field pickup
  work as today with the new names. No change to the landed path.
- No configuration key, no catalogue change, no CONTEXT.md term, no ADR.

## Testing Decisions

- A good test checks what CTLD hands over: the group and unit definitions given to DCS (virtual) and to ParaSimNative
  (animated), and the observable behaviour that depends on names (JTAC lasing registration, servant not counted,
  field pickup), not internals.
- busted, red first for the right reason, in the existing parachute specs (`parachute_spec.lua`,
  `parachute_animated_spec.lua`, with its ParaSimNative double): group name `TroopGrp_<sanitised>-<id>`, unit names
  `<ROLE>-<id>` with `JTAC-` / `SVNT-` where they belong; a parachuted JTAC registered for the laser; a servant not
  counted; a parachuted group picked up again.
- Live check: the existing automatic scenario `scenario_animated_troop_parachute.lua` (animated drop and its virtual
  fallback, AI transport kilometres from the player) gains checks on the new names; run over the HTTP runner (never
  the MCP tool) before the PR is opened, result recorded in the ticket. No visual check by the user (his decision).

## Out of Scope

- The landed path and any other troop name (extraction zones, AI transports' own spawns, scripted spawns).
- Renaming groups already in a running mission.
- The ParaSimNative mod and its contract.

## Further Notes

- Documentation: one sentence in the developer troops page, EN + FR: landed and parachuted troops share the names
  `TroopGrp_<sanitised template>-<id>` (group) and `<ROLE>-<id>` (unit).
- CHANGELOG `[Unreleased]`: a **Changed** entry giving the new names and warning that a script or tool matching the
  old parachute names must adapt.
- The PR description says "Fixes #363": GitHub closes the issue when the PR merges into `develop` and notifies its
  author. No separate comment.

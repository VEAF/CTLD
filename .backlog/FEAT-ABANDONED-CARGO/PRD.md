# FEAT-ABANDONED-CARGO - cargo of an abandoned aircraft is destroyed, or left where the aircraft was

Status: ready-for-agent
Source: GitHub issue [#390](https://github.com/VEAF/CTLD/issues/390), expected behaviour agreed with the reporter
(issuecomment-8103494657).

## Problem Statement

A pilot leaves their slot with cargo aboard. DCS removes the aircraft without any death event, and CTLD does not treat
what was aboard consistently: a vehicle loaded through the DCS cargo system is forgotten but never destroyed; a crate
loaded that way is declared landed; a cargo loaded through the F10 menu stays aboard and the next pilot of the slot
inherits it; troops stay until a later cleanup.

Measured in single player (DCS 2.9.34.31370): for what was loaded through the DCS cargo system, DCS moves the crate or
vehicle to the map origin, under the ground, where it stays alive; the new aircraft of the slot has an empty hold. DCS
therefore offers no behaviour to follow: CTLD has to do the work.

## Solution

When an aircraft is abandoned, CTLD applies one rule to its crates, vehicles and troops, at once:

- crash, or slot left in flight: everything is destroyed;
- slot left on the ground, option off (default): everything is destroyed;
- slot left on the ground, option on: everything is put down where the aircraft was, as if it had been unloaded just
  before, and can be loaded again.

The option is one mission-wide setting, `keepCargoOnGroundAbandon`.

## User Stories

1. As a mission maker, I want cargo abandoned in flight to be destroyed, so that leaving a slot is not a free delivery.
2. As a mission maker, I want cargo lost in a crash to be destroyed, so that no object survives its aircraft.
3. As a mission maker, I want abandoned cargo destroyed by default, so that the mission stays realistic.
4. As a server operator, I want to keep the cargo of a grounded aircraft, so that a reconnection loses nothing.
5. As a pilot who leaves and retakes a slot on the ground, with the option on, I want my cargo lying beside the
   aircraft, so that I can load it again.
6. As any pilot, I want cargo left on the ground to be loadable by any capable transport.
7. As a pilot taking a slot, I want an empty aircraft, so that I never inherit another pilot's cargo.
8. As a mission maker, I want no copy of an abandoned object left at the map origin or anywhere else.
9. As a mission maker, I want the same rule for DCS-loaded cargo, F10-loaded cargo and slingloads.
10. As a mission maker, I want the same rule for crates, vehicles and troops.
11. As a crew member leaving a multi-crew aircraft that still flies, I want nothing to happen to its cargo.
12. As a pilot, I want the JTAC of a destroyed cargo released (laser code free), and that of a kept one working again.
13. As a script author, I want a destroyed vehicle to publish its usual death event, once.
14. As a server operator, I want one log line per abandoned item, saying destroyed or left, and why.
15. As a mission maker, I want the option described in ctld-tools and in the documentation, in English and French.

## Implementation Decisions

- **Trigger: the aircraft no longer exists.** Never the "player left unit" event, which DCS also sends when a mere
  crew member leaves (pitfall reported by the issue author). Applied as soon as noticed, with no grace delay.
- **Remember before it is gone.** While an aircraft carries anything, CTLD keeps its last position, heading and whether
  it was in flight, refreshed about every second. Nothing can be read once it has disappeared.
- **Crash versus slot left.** A death or crash event of the carrier means crash, whatever the last state.
- **One rule, one place** for the decision (destroy or leave), used by crates, vehicles and troops.
- **Destroy first.** The DCS object, wherever DCS moved it, is destroyed; a kept item is then recreated at the
  remembered position by the ordinary ground unload placement. Never two copies.
- **Kept items** become ordinary items on the ground: crates landed, vehicles waiting, troops disembarked as a group. Vehicles and troops
  get no march order: they stay put, to be picked up again (decided during the live check).
- **Lost items** leave CTLD's tracking. Vehicles publish their existing death event; no new event.
- **No pilot message**: the pilot is gone.
- **Catalogue**: new key `keepCargoOnGroundAbandon`, default off, `configVersion` incremented, shape file and schema
  description added.
- **AI transports** follow the same rule.

## Testing Decisions

- Tests observe outcomes: what exists on the map, what CTLD offers to load, which events and log lines appear.
- Seam: the existing periodic passes of the crate, vehicle and troop managers in busted, with stubbed unit and static
  lookups (prior art: the native carry and native vehicle specs). One table of cases shared by the three kinds:
  crash, left in flight, left on the ground with the option off and on, aircraft still existing.
- Live: single player, the maintainer flying, on a test mission copy; positions read for each kept or destroyed item.
- Multiplayer and multi-crew cannot be checked alone: asked of the issue reporter.

## Out of Scope

- A grace delay before applying the rule.
- A per-aircraft-type setting.
- Fat Cow holds and FARPs, which have their own rules.
- A ship deck moving away from the remembered position.
- Cargo DCS carries that CTLD does not track.

## Further Notes

- Known limit, accepted: an aircraft landed and abandoned within the same second may still be remembered as in flight.
- On the reporter's dedicated server the vehicles died with the retaken aircraft's crash, which single player does not
  show. Destroying and recreating does not depend on what DCS keeps attached.

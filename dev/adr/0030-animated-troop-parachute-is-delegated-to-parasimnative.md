# ADR 0030 — The animated troop parachute is delegated to ParaSimNative, which keeps the group's identity; CTLD falls back to its virtual troops parachute

**Date:** 2026-11-30
**Status:** Accepted
**Lot:** `FEAT-PARASIM-PARADROP`.

## Context

CTLD's troop parachute was entirely virtual. When a pilot parachuted a troop group, the group left the hold, CTLD computed one landing point per soldier (wind and inertia included), waited for the descent time, and then made the whole group appear on the ground at once. Nothing was visible during the descent. A hook for visual effects existed (`CTLDParachuteEffect`), but only its no-op implementation was ever plugged in.

ParaSimNative (repository `ParaSim`, the user's own mod) drops real DCS infantry by parachute from an aircraft, using only the engine's own paradrop. In its 0.2.0 version it only drops: each soldier lands as a one-unit group, possibly under a stand-in type for the types DCS cannot drop, and the calling script rebuilds the real group. CTLD could have done that rebuild itself, since it already builds its group on the ground (unique group name, `JTAC-` and `SVNT-` prefixes, the mortar servant next to its mortar, the JTAC laser, the dropped-group order of ADR 0029).

The user decided otherwise: the parachute simulation belongs to the mod, as if the original group had always existed before, during and after the drop.

## Decision

1. **The animated troop parachute is ParaSimNative's.** CTLD hands over the group at the moment of the drop (its name, chosen by CTLD and unique, its country, its units in order with their real type, their final name and their skill). ParaSim drops the soldiers, gives each one its **final unit name during the descent**, and once every soldier is down, lost or refused it **recreates the group under its original name**, with its original types and unit names, each unit at its own landing point, with no route and no regrouping. It then signals the end by a callback and by an event carrying the same fields.
2. **CTLD keeps the rest**: boarding, the manifest, the decision to drop and its conditions (minimum altitude, `enableParachuteDrop`, `canParachuteDrop`), and after the signal the registration of the dropped group, the JTAC laser, the dropped-group order (ADR 0029) and `OnTroopsParachuteLanded`.
3. **Automatic activation, no setting.** At each drop, CTLD uses ParaSimNative when it is present, at version 0.3 or more, and **ready** (its native module loaded and the engine function found). Otherwise it does its **virtual troops parachute**, exactly as before, and logs once per mission why ParaSim was not used. Since the mod is installed on the server only, its presence is the switch.
4. **The group leaves the hold when it is handed over.** A soldier who could not jump (the aircraft was destroyed) is lost; nothing returns to the hold. A jump refused by the native module is counted apart from a loss, and if no soldier can reach the ground the pilot is told that the troops are lost.
5. **A unit placed beside the previous one does not jump.** The mortar's cosmetic servant is recreated 1 m from its mortar when the group is rebuilt, as the virtual troops parachute already does.
6. **The descent time announced to the pilot uses ParaSim's descent rate**, which DCS fixes. `parachuteDescentRateTroops` applies to the virtual troops parachute only.

The contract itself (inputs, guarantees, signal fields, readiness, version, descent rate) is handed to the ParaSim project as a separate note; ParaSim implements it in its own repository, in version 0.3.0.

## Alternatives considered

- **CTLD rebuilds the group itself**, from ParaSim 0.2.0's per-soldier landings, as the ParaSim integration guide recommends. Less work on the mod's side, and CTLD already knows how to build its group. Rejected by the user: the simulation of the drop, including the group's continuity, belongs to the mod, so that any other script sees one group throughout.
- **A configuration setting** to keep the virtual troops parachute while the mod is installed. One more catalogue key for a need nobody expressed. Rejected; it can come later.
- **Returning the soldiers who did not jump to the hold.** It would need a reduced group on both sides for a case that practically cannot happen: CTLD refuses the drop below `parachuteMinAltitudeTroops` (152 m by default), and a stick leaves the aircraft in a few seconds.
- **A CTLD plugin** (like the scenes of `CTLD_plugins`), asked on 2026-12-01. Rejected: the existing `CTLDParachuteEffect` hook cannot replace the spawn, so a plugin would need a new extension point for a single provider, one more script for the mission maker to load (against the automatic activation of decision 3), and an API exposing the post-landing handling that belongs to CTLD. The integration is isolated in its own module instead (`REFACTOR-PARASIM-MODULE`), ready to move into a plugin if a second provider ever appears.
- **No readiness check, with CTLD catching up afterwards**, by making the refused soldiers appear through the virtual troops parachute. The troops would never be lost, but one group would mix two mechanisms and its rebuild would be shared. Rejected for the readiness check.

## Consequences

- With ParaSimNative 0.3.0 installed on the server, pilots see their troops jump and descend, and the group is recreated where they land, with the natural scatter of the landing instead of computed points.
- CTLD depends on a contract with another project. It never assumes the mod: presence, version and readiness are checked at each drop, and the virtual troops parachute remains the fallback.
- During the descent the soldiers are already ground units under their final names: scripts that count ground units (zones, victory conditions) see them before the group exists.
- The mortar and the JTAC do not follow a route in DCS. This is unchanged by this decision and recorded in the roadmap as a separate subject.
- Only the pilot's troop parachute is concerned: crates and whole vehicles keep their own parachute, and AI transports do not parachute troops (an idea recorded in the roadmap).

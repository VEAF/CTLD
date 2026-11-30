# 01 — Hand the parachuted group to ParaSimNative, act on its signal, fall back otherwise

**Status:** ✅ done (PR #336) · **Type:** AFK

## Parent

[PRD — FEAT-PARASIM-PARADROP](../PRD.md), [ADR 0030](../../../dev/adr/0030-animated-troop-parachute-is-delegated-to-parasimnative.md). Stories 1 to 15 and 21 to 23.

## What to build

When a pilot parachutes a troop group, CTLD uses the **animated troop parachute** if ParaSimNative is usable, and its **virtual troops parachute** otherwise. ParaSimNative 0.3.0's `docs/INTEGRATION.md` is the reference for the names of the contract.

- **Is ParaSim usable?** The mod is present, its version is 0.3 or more, and it declares itself ready. The check is made **at drop time**, never at load time: the mod is injected at the end of the mission load, possibly after CTLD started. A positive answer is kept for the rest of the mission; a negative one never is, so the next drop checks again.
- **The hand-over.** CTLD gives ParaSim the aircraft's unit name and the group as it was boarded: its name (unique, as today), its country, and its units in order, each with its real type, its final unit name (the `JTAC-` and `SVNT-` prefixes kept) and its skill. The mortar's servant is marked as placed beside the unit before it.
- **The group leaves the hold** when ParaSim accepts it. The drop conditions (minimum altitude, the global parachute switch, the aircraft type's parachute capability) still apply before anything else. The deployment event is published as today.
- **The announcement** keeps its text and uses the descent rate ParaSim exposes. The descent-rate setting applies to the virtual troops parachute only.
- **On ParaSim's signal**, CTLD does on the ground what it does today:
  - it registers the dropped group and its template;
  - it starts the JTAC laser on the JTAC unit, looked up **by its name** (the rebuilt units are new DCS objects);
  - it gives the dropped-group order (ADR 0029) from the landing points;
  - it publishes the parachute-landed event once, with the real landing points and the recreated group.
- **Nothing reached the ground.** When no group was recreated and jumps were refused, the pilot reads the existing "Parachute drop failed: troops lost." and a warning is logged. When the aircraft was destroyed, the soldiers who had not jumped are lost: nothing returns to the hold.
- **The fallback.** If ParaSim is absent, too old, not ready, or refuses the call, CTLD does its virtual troops parachute exactly as today, before the group leaves the hold, so no troops are lost. It writes one information line per mission saying why (absent; too old, with the version found and the version needed; not ready, with the reason ParaSim gives; or the refusal message).
- **The CHANGELOG** gets an *Added* entry for the animated troop parachute. Its wording is completed by ticket 02.

## Acceptance criteria

- [x] With a usable ParaSim (a double of the contract), the group handed over has the right name, country, ordered units, real types, final names (prefixes included) and skills, and the servant is marked as placed beside its mortar.
- [x] The group leaves the hold when ParaSim accepts it; CTLD spawns nothing itself; the announcement uses ParaSim's descent rate.
- [x] On the signal, CTLD registers the dropped group and its template, starts the JTAC laser on the JTAC unit found by name, gives the dropped-group order from the landing points, and publishes the parachute-landed event once with the real points.
- [x] When nothing reached the ground and jumps were refused, the pilot reads "Parachute drop failed: troops lost." and a warning is logged.
- [x] With ParaSim absent, at version 0.2, not ready, or refusing the call, the virtual troops parachute runs exactly as today and the group is not lost.
- [x] The information line saying why ParaSim is not used is written once per mission, not once per drop.
- [x] A positive check is kept for the rest of the mission; after a negative one, the next drop checks again (a mod that appears later is used).
- [x] The new cases fail before the change and pass after it; the existing virtual-parachute specs pass unchanged.
- [x] `busted tests/ci/` green; luacheck clean; the `CHANGELOG` entry is there.

## Blocked by

None - can start immediately.

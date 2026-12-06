# FEAT-PARASIM-PARADROP

**Status:** merged (PR #336). Compacted from `FEAT-PARASIM-PARADROP/` on 2026-12-06; the ticket files live on in git history.

Requested by the user: a pilot's troop parachute was entirely virtual, nothing seen in the sky. With the ParaSimNative mod (0.3.0+) on the server, the soldiers really jump and descend under their final names, and ParaSim recreates the group under its original identity where they landed (ADR 0030); CTLD then does on the ground what it did before. Without the mod, the virtual troops parachute is unchanged. Every doc page links the mod's download page.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-hand-the-group-to-parasim` | ✅ done (PR #336) (PR #336) | 01 — Hand the parachuted group to ParaSimNative, act on its signal, fall back otherwise |
| `02-document-the-animated-troop-parachute` | ✅ done (PR #336) (PR #336) | 02 — Document the animated troop parachute, with the ParaSim download link everywhere |
| `03-live-check` | ✅ done (PR #336) (PR #336) | 03 — Live check in DCS with ParaSimNative 0.3.0 |

## PRD

## FEAT-PARASIM-PARADROP — troops parachuted by a pilot really jump and descend, through the ParaSimNative mod

**Status:** ✅ done (PR #336) — decisions taken in the grill of 2026-11-30, recorded in [ADR 0030](../../dev/adr/0030-animated-troop-parachute-is-delegated-to-parasimnative.md) and in the `Virtual troops parachute` and `Animated troop parachute` terms of `CONTEXT.md`.

No GitHub issue: requested by the user. Provider: the ParaSimNative mod (repository `FullGas1/ParaSim`).

### Problem Statement

When a pilot parachutes a troop group (F10 **Parachute Troops**, **Parachute All**, or one group from the per-group submenu), nothing is seen in the sky. CTLD's troop parachute is entirely virtual:

1. the group leaves the hold;
2. CTLD computes one landing point per soldier, with wind and inertia, and a descent at the configured rate;
3. it waits for the descent time;
4. then the whole group appears on the ground at once.

What CTLD does on the ground is correct: a unique group name, the `JTAC-` and `SVNT-` unit prefixes, the mortar's cosmetic servant 1 m from its mortar, the dropped group registered, the JTAC laser started, the dropped-group order of ADR 0029, and its events. But the drop itself is invisible: no soldier leaves the aircraft, no canopy, no scatter seen from the cockpit. A hook for visual effects exists, but only its no-op implementation is plugged in.

This is the only path that parachutes troops: AI transports never parachute, and the drop mode of an AI zone only applies to landed drops.

### Solution

When the ParaSimNative mod is installed on the server, in a version that keeps the group's identity, a pilot's troop parachute becomes the **animated troop parachute**:

- the soldiers really jump from the aircraft and descend under canopy;
- each one is already, during the descent, the unit he will be on the ground, under his final name;
- the group is recreated under its own name where its soldiers landed, with its real unit types, the mortar's servant beside its mortar;
- then CTLD does on the ground what it does today: the dropped group is registered, the JTAC lases, the group gets its order, and its events fire.

When the mod is absent, too old or not working, nothing changes: CTLD does its **virtual troops parachute**, exactly as today, and its log says why.

Everywhere CTLD is documented, the reader learns that the ParaSim mod must be installed on the server to see the paratroopers under canopy, with a link to its download page.

### User Stories

1. As a pilot, I want to see my troops jump from my aircraft when I parachute them, so that the drop looks like one.
2. As a pilot, I want to see them descend under canopy and land scattered, so that I can judge where they came down.
3. As a pilot, I want the group on the ground to be the group I carried, with its real soldiers and weapons, so that nothing is lost in the animation.
4. As a pilot, I want the announced descent time to match what I see, so that I know when my troops will be ready.
5. As a pilot, I want to be told when my troops could not reach the ground at all, so that I am not left waiting for a group that will never exist.
6. As a pilot on a server without the mod, I want my troop parachute to work exactly as before, so that the mod is never a requirement.
7. As a pilot, I want my JTAC to start lasing once the group is on the ground, as it does today.
8. As a pilot, I want the parachuted group to act on its own once landed, as any dropped group does (ADR 0029).
9. As a pilot, I want to be able to extract the group later like any dropped group.
10. As a pilot, I want a mortar team to land with its servant beside the mortar, as it does today.
11. As a pilot, I want the troops to leave the hold when I parachute them, so that my weight and menu reflect it at once.
12. As a mission maker, I want the animated troop parachute without any setting, so that installing the mod on the server is enough.
13. As a mission maker, I want CTLD to fall back to its virtual troops parachute when the mod is absent, too old or broken, so that a DCS update never loses my players' troops.
14. As a mission maker, I want a log line saying why the mod was not used, so that I can tell an absent mod from a broken one.
15. As a mission maker, I want to know that during the descent the soldiers are already ground units under their final names, so that my own scripts that count units are not surprised.
16. As a mission maker, I want to read in the guide where to download the ParaSim mod, so that I can install it.
17. As a mission maker, I want the description of the descent-rate setting to say it only applies to the virtual troops parachute, so that I do not expect it to change the animated one.
18. As a pilot reading the guide, I want to know that the animation of the paratroopers needs the ParaSim mod on the server, with a link to it.
19. As a developer, I want the contract between CTLD and ParaSim summarized in the developer documentation, with the reason in an ADR, so that a later change respects both sides.
20. As a server administrator, I want the mod installed on the server only, with nothing on the clients, so that players need nothing extra.
21. As a maintainer, I want CTLD never to assume the mod: its presence, version and readiness checked at each drop.
22. As a maintainer, I want tests that hand a group to a double of ParaSim and play its signal, so that the hand-over and what follows are covered without DCS.
23. As a maintainer, I want the existing virtual troops parachute covered by its current tests unchanged, so that the fallback stays exactly as it is.
24. As a maintainer, I want a live scenario that drops a mixed group from an AI transport far from the player, and checks the fallback cases, so that the integration is verified in the game before the pull request.

### Implementation Decisions

- **The animated troop parachute is ParaSimNative's** (ADR 0030). ParaSim owns the whole drop, as if the original group had always existed before, during and after it.
- **What CTLD hands over at the drop:**
  - the aircraft's unit name;
  - the group's name, chosen by CTLD and unique, as today;
  - its country;
  - its units in order, each with its real type, its final unit name (with the `JTAC-` and `SVNT-` prefixes) and its skill;
  - the mortar's servant, marked to be placed beside the unit before it.
- **What ParaSim guarantees:**
  - each soldier carries his final unit name during the descent; a type DCS cannot drop descends under a stand-in type;
  - a soldier killed in the descent is a lost unit; a jump refused by the mod's engine module is counted apart;
  - once every soldier is down, lost or refused, the temporary units are removed and the group is recreated under its original name, types and unit names, each unit at its own landing point, with no route and no regrouping;
  - the servant does not jump and is recreated 1 m from its mortar;
  - a callback, which CTLD uses, and an event carry the same result: group name, recreated group, unit names, landing points, numbers landed, lost and refused, aircraft, drop id and duration.
- **What CTLD keeps:**
  - before the drop: boarding, the manifest, the drop conditions (minimum altitude, the global parachute switch, the aircraft type's parachute capability), the announcement to the pilot and the deployment event;
  - after the signal: registering the dropped group and its template, starting the JTAC laser on the JTAC unit (found by its preserved name), giving the dropped-group order from the landing points, and publishing the parachute-landed event with the real landing points and the recreated group.
- **Automatic activation, no setting.** At each drop, CTLD uses ParaSim only if the mod is present, its version is 0.3 or more, and it declares itself ready (its engine module loaded and the engine function found). Otherwise it does its virtual troops parachute exactly as today, and writes one information line per mission saying why: absent, too old (with both versions), or not ready (with the reason the mod gives). The check is made at drop time and never at load time, since the mod's hook injects it at the end of the mission load, possibly after CTLD started. Once the mod has been found usable, CTLD keeps that answer for the rest of the mission; a negative answer is never kept, so the next drop checks again.
- **The group leaves the hold when it is handed over**, as today when the virtual parachute starts. If the mod refuses the call itself, CTLD falls back to the virtual troops parachute before taking the group out of the hold, so no troops are lost. A soldier who could not jump because the aircraft was destroyed is lost; nothing returns to the hold. When no soldier can reach the ground, the pilot reads the existing "Parachute drop failed: troops lost." and a warning is logged.
- **The announced descent time** uses the descent rate the mod exposes (about 4.3 m/s, fixed by DCS) when the animated troop parachute is used. The descent-rate setting applies to the virtual troops parachute only. The message text is unchanged, so no new translation is needed.
- **ParaSim's side is a separate project.** The contract is handed to it as a note. ParaSim implements it in its own repository and releases version 0.3.0, updating its own rule that "what happens on the ground is up to the calling script" and its integration guide. This lot proceeds against a test double of the contract; its pull request waits for the live check with ParaSim 0.3.0 installed.
- **Documentation**, in English and French:
  - the pilot guide's parachute page (and the troop transport page where it describes the parachute): what the pilot sees with and without the animated troop parachute, the announced time, lost soldiers;
  - the mission maker's guide: an "animated troop parachute" section covering the server-only installation, version 0.3 or more, no setting, the automatic fallback and its log line, the soldiers that are already ground units under their final names during the descent, and the mortar and JTAC limit recorded in the roadmap;
  - the settings table and the `ctld-tools` schema description of the descent-rate setting: "virtual troops parachute only". A description change, so no `configVersion` change and no catalogue shape;
  - the developer documentation (troop subsystem): the contract in short, and a link to ADR 0030;
  - the CHANGELOG: an *Added* entry;
  - the README feature list, which today says "Virtual Parachute".
- **The download link, everywhere CTLD is consulted.** Every one of these places says that the ParaSim mod must be installed on the server to see the paratroopers animated under canopy, and links to its download page, `https://github.com/FullGas1/ParaSim/releases`.
- **Recorded with the lot:** ADR 0030, the two glossary terms, and two roadmap entries (AI transports that parachute groups onto a point and then an objective; the mortar and the JTAC that do not follow a group's route).

### Testing Decisions

- **A good test** observes what CTLD hands over to the mod, what the pilot reads, what exists on the ground, and which CTLD events fire. It does not look at internals.
- **Seam.** The troop manager's parachute path, in the existing parachute and dropped-group specs, with a **double of the ParaSimNative contract**: a fake mod with a version, a readiness answer and a descent rate, whose drop call records what it was given and lets the test play the signal with chosen results.
- **Cases, red first:**
  - with the mod usable, the group handed over has the right name, country, ordered units, types and final names (prefixes included), and the servant is marked; the group leaves the hold; CTLD spawns nothing itself; the announcement uses the mod's descent rate;
  - on the signal, CTLD registers the dropped group and its template, starts the JTAC laser on the JTAC unit by its name, gives the dropped-group order from the landing points, and publishes the parachute-landed event once with the real points;
  - when nothing reached the ground and jumps were refused, the pilot reads "Parachute drop failed: troops lost." and a warning is logged;
  - the mod absent, at version 0.2, not ready, or refusing the call: the virtual troops parachute exactly as today, the group not lost, one information line per mission and not per drop;
  - controls: the existing virtual-parachute specs pass unchanged.
- **Live check, before the pull request**, with ParaSim 0.3.0 installed, through the HTTP runner:
  - an automatic scenario with no player: an AI transport spawned in flight several kilometres from the player's aircraft, over open ground, given a group shaped like CTLD's templates (riflemen, M249, RPG, JTAC, mortar with its servant), and CTLD's parachute triggered;
  - it checks the group recreated under its name with its types and unit names, the servant 1 m from its mortar, the JTAC registered for the laser, the group registered as dropped with its order given, the parachute-landed event fired once, and the announcement using the mod's rate;
  - then, in the same scenario, the mod hidden and the mod "not ready": the virtual troops parachute and the log line;
  - everything is cleaned up at the end;
  - plus a visual check by the user from his own aircraft, which a script cannot judge.

### Out of Scope

- Implementing ParaSim's side: a separate project, with its own repository, session and release.
- Crates and whole vehicles: they keep their own parachute.
- AI transports parachuting troops: recorded in the roadmap.
- The mortar and the JTAC not following a group's route: recorded in the roadmap.
- A configuration switch for the animated troop parachute.
- Returning soldiers who could not jump to the hold.
- Visual effects through the parachute-effect hook.

### Further Notes

- **The download link.** The `FullGas1/ParaSim` repository was made **public** by the user on 2026-11-30, so the link to its download page works for every reader of CTLD's documentation.
- **ParaSim 0.3.0 is released** (2026-11-30, release `v0.3.0`, commit `fb5d0c4` of the ParaSim repository), and holds the contract handed over. Its `docs/INTEGRATION.md` is the reference for the names; they are the proposed ones: `dropGroup(aircraftUnitName, group, opts)` in original group mode when `group.name` is given, `opts.onGroupLanded(result)`, the DCS event `ParaSimNative.EVENT_GROUP_LANDED` (8800), `ready()`, `version` `'0.3.0'`, `DESCENT_RATE` 4.3. Points of that release this lot must respect:
  - the rebuilt units carry the same names but are **new DCS objects**: CTLD looks them up by name after the signal, never through an object kept from the descent;
  - a unit placed beside the previous one is counted in neither `landed`, `lost` nor `refused`;
  - a unit that landed and was killed on the ground before the rebuild counts as lost;
  - `dropGroup` refuses, without dropping anything, a group or unit name that already exists, duplicate unit names, a first unit marked beside the previous one, or an unknown aircraft: CTLD then falls back to the virtual troops parachute;
  - CTLD never cancels a drop (a cancel would count the remaining jumps as refused, and still send the signal);
  - the event 8800 has no `initiator`. CTLD's own event bridge only calls the handlers registered for an event's id, so it ignores it without error (checked in the code).
- **During the descent, the soldiers are already ground units under their final names.** Scripts that count ground units (zones, victory conditions) see them before the group exists.
- Proposed breakdown, for the `to-issues` quiz:
  1. the hand-over to ParaSim, what follows its signal, and the fallback, against the double;
  2. the documentation with the download link;
  3. the live check, which needs ParaSim 0.3.0.

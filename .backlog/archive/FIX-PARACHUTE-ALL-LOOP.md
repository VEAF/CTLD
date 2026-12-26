# FIX-PARACHUTE-ALL-LOOP

**Status:** merged (PR #386). Compacted from `FIX-PARACHUTE-ALL-LOOP/` on 2026-12-26; the ticket files live on in git history.

GitHub issue #385: with two or more troop groups aboard, "Parachute All" below `parachuteMinAltitudeTroops` retried forever and froze the mission. It now stops at the first group that cannot leave the hold; parachuting one group reports whether a group left. busted + live check.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-parachute-all-stops` | done | 01 — "Parachute All" stops when a group cannot leave the hold |
| `02-live-check` | done | 02 — Live check in DCS, no pilot |
| `03-issue-reply` | done (reply posted 2026-12-23) | 03 — Reply on issue #385 |

## PRD

# FIX-PARACHUTE-ALL-LOOP — "Parachute All" below the minimum altitude freezes the mission

Status: ready

Grill done 2026-12-23, from GitHub issue VEAF/CTLD#385 (a server operator whose server froze on 2026-12-18 seconds
after a C-130J carrying two troop groups flew below the minimum parachute altitude; the pilot had chosen
"Parachute All").

## What was found (2026-12-23)

- "Parachute All" is offered in the pilot's Troop Commands menu only when two or more troop groups are aboard. It
  parachutes groups one after the other for as long as the transport still holds troops.
- Parachuting one group first checks the altitude above ground. Below `parachuteMinAltitudeTroops` it shows "Altitude
  too low for parachute drop…" to the pilot's group and stops, leaving the group aboard.
- "Parachute All" does not notice that nothing left the hold and tries again. While the mission's Lua runs, the
  simulation does not advance, so the altitude never changes and the loop never ends: the mission stops and the
  server stops responding.
- The altitude check comes before any drop is chosen, so the freeze happens the same way with ParaSimNative, with
  CTLD's virtual drop, and with no animation at all.
- Above the minimum, a group always leaves the hold: when ParaSimNative refuses a drop, CTLD falls back to its
  virtual drop, which removes the group.
- "Disembark All" already stops as soon as one disembark fails; "Parachute All" lacks that guard.
- The defect is in the published 2.2.1 and 2.2.2 and in `develop`.

## Problem Statement

A pilot carrying two or more troop groups who presses "Parachute All" while too low freezes the whole mission for
every player on the server. A server operator has no way to prevent it short of patching CTLD in their missions.

## Solution

"Parachute All" stops as soon as a group fails to leave the hold. Below the minimum altitude the pilot sees the
altitude message once, every group stays aboard, and the mission carries on; the pilot can climb and press it again.
Above the minimum, every group is parachuted as today.

## User Stories

1. As a pilot, I want "Parachute All" below the minimum altitude to show the altitude message and give control back,
   so that the mission keeps running.
2. As a pilot, I want my troop groups to stay aboard after a refused "Parachute All", so that I can climb and drop
   them again.
3. As a pilot, I want the altitude message shown once per press, not repeated, so that my screen stays readable.
4. As a pilot, I want "Parachute All" above the minimum altitude to drop every group aboard, as it does today.
5. As a pilot, I want the same behaviour whatever the parachute animation (ParaSimNative, virtual drop, none).
6. As a server operator, I want no menu entry to be able to freeze the server, so that one pilot cannot stop the
   mission for everyone.
7. As a server operator, I want to drop my own patch of "Parachute All" once this fix is released.
8. As a mission scripter, I want parachuting one group to report whether a group left the hold, so that a caller
   (such as the coming AI transport paradrop) can stop or react without inspecting the hold.

## Implementation Decisions

- Parachuting one group returns `true` when a group left the hold and `false` otherwise (altitude too low, no troops
  aboard). Every path that removes the group returns `true`, the ParaSimNative path and the virtual drop alike.
- "Parachute All" stops as soon as one parachuting returns `false` — the same pattern as "Disembark All".
- Parachuting by index (the "[i] …" entries) passes that result on unchanged.
- No message, setting, menu entry or catalogue change; no `configVersion` change, no ctld-tools change.
- The coming FEAT-AI-PARADROP lot (ticket 03, altitude refusal) reuses this return value.

## Testing Decisions

- Test external behaviour only: what stays aboard, what is dropped, the messages shown, the value returned.
- busted first, failing on today's code: two groups aboard below the minimum altitude, "Parachute All" must return
  (the test guards against the endless loop, for instance by counting altitude checks and failing past a small cap),
  both groups still aboard, one altitude message.
- busted: above the minimum, "Parachute All" drops every group; parachuting one group returns `true` after a drop
  (virtual drop and ParaSimNative accepted), `true` when ParaSimNative refuses and the virtual drop takes over, and
  `false` below the minimum and with no troops aboard.
- Prior art: the functional parachute specs (`parachute_spec`, `parachute_animated_spec`).
- Live DCS: a noPlayer scenario, tier `auto`. A C-130J-30 parked on the ground (so below the minimum) with two troop
  groups preloaded; "Parachute All" is called by script. It passes when the call returns, both groups are still
  aboard, and mission time keeps advancing. Spawned far from any player unit; run only on the fixed code (on today's
  code it would freeze DCS — the busted test shows that case).

## Out of Scope

- The AI transport paradrop (lot FEAT-AI-PARADROP).
- Any change to the minimum altitude, its message or the menu layout.
- Other bulk actions: "Disembark All" already has its guard.

## Further Notes

- `CHANGELOG.md` `[Unreleased]` gets a Fixed entry. The developer troops page is checked for any description of
  parachuting that a return value would change.
- A reply on VEAF/CTLD#385 is drafted for the user's approval before it is posted.
- This fix ships before the 2.3.0 release.

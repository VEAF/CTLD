# 02 — Live check in DCS, no pilot

Status: done · AFK · Blocked by: 01 · Stories: 1, 2, 6

## What to build

A noPlayer scenario: an AI C-130J-30 standing on the ground at Kutaisi (so below the minimum) with two troop groups in
its hold; "Parachute All" is called by script. Spawned away from any player (aborts within 3 km).

## Acceptance criteria

- [x] The call returns, both groups stay aboard, the altitude message is shown once.
- [x] Mission time keeps advancing afterwards.
- [x] Run on the fixed build only.

## Result (2026-12-23)

- `scenario_parachute_all_low` PASS 5/5 on the fixed build (HTTP runner, dcs-bridge).
- The scenario is tagged `auto-check`, not `auto`: the time check needs a timer 2 s after the call.

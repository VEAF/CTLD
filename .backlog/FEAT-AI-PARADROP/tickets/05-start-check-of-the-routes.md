# 05 — Start check of the Mission Editor routes

Status: ready · AFK · Blocked by: 01, 03, 04 · Stories: 25-29

## What to build

- Through the startup report, CTLD reads the Mission Editor routes, finds the waypoint actions that call the drop
  function, and reports: a waypoint below the minimum paradrop altitude (barometric altitude minus the terrain height
  under it, or radar altitude as given), an unknown transport or one whose type cannot paradrop, an unknown target zone,
  a planned drop point the route never triggers, a triggered drop point with no group planned.
- Settle the open point of the PRD: boarding is often called by a mission-start script that may run after CTLD's own
  start, so the plan-versus-route part may need to run a few seconds after start. Record the choice here.
- Calls made by triggers or other scripts are not seen at start; the run-time log covers them (documented in 06).

## Acceptance criteria

- [ ] busted first, on a fake Mission Editor mission: each report above, and no report for a correct mission.
- [ ] The timing choice recorded here.
- [ ] luacheck clean; build OK.

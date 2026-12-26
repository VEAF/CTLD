# 04 — Send each dropped group to its target

Status: ready · AFK · Blocked by: 03 · Stories: 20-23

## What to build

- Once a dropped group is rebuilt on the ground, a given target sends it to the centre of that DCS trigger zone, with
  the same march order a waypoint zone gives.
- The given target wins over a waypoint zone the group lands in. Without a target, the template's drop order applies
  unchanged (ADR 0029). An unknown target name is logged and the drop order applies.

## Acceptance criteria

- [ ] busted first: march to the target, priority over a waypoint zone, fallback without a target and with an unknown
      one.
- [ ] luacheck clean; build OK.

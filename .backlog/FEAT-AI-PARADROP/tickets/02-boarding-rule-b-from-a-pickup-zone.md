# 02 — Boarding rule B from a troop pickup zone

Status: ready · AFK · Blocked by: 01 · Stories: 8, 9, 11

## What to build

- The `fromZone` option of the boarding function: the same conditions as a pilot loading troops (on the ground,
  inside an active troop pickup zone of the transport's coalition, template in stock); the stock is decremented.
- A failed condition (in flight, outside a zone, stock empty) boards nothing, sends a message to the transport's
  coalition and writes a log line with the reason.
- Rule A stays the default; both rules can be mixed in one mission.

## Acceptance criteria

- [ ] busted first: boarding in a zone with stock (stock decremented), each refusal, rule A unchanged.
- [ ] luacheck clean; build OK.

# 01 — "Parachute All" stops when a group cannot leave the hold

Status: done · AFK · Blocked by: none · Stories: 1-8

## What to build

- Parachuting one group reports whether a group left the hold: true after a drop (ParaSimNative, or the virtual drop,
  including when ParaSimNative refuses and the virtual drop takes over), false when the altitude is too low or no troops
  are aboard. Parachuting by index passes that result on.
- "Parachute All" stops at the first false, as "Disembark All" does.
- CHANGELOG `[Unreleased]` Fixed entry; developer troops page checked.

## Acceptance criteria

- [x] A busted test, failing on the old code (endless loop caught by a cap on altitude checks), passes: two groups
  below the minimum, the call returns, both groups stay aboard, one altitude message.
- [x] Above the minimum, "Parachute All" drops every group.
- [x] Return values tested for the virtual drop, ParaSimNative accepted, ParaSimNative refused, altitude too low, no
  troops.
- [x] busted (normal and reverse file order) and luacheck clean; CTLD.lua rebuilt.

## Result (2026-12-23)

- busted 2228 successes in both orders (was 2221; 7 tests added); luacheck 0 warnings.
- Developer troops page: it describes what parachuting does, not what it returns; no change needed.

# 02 — Live check: stop and start a JTAC three times, as VMCT markers do

**Status:** ✅ done (PR #338) · **Type:** HITL (the mission must be reloaded on the new build and the user must be in game; no visual check)

## Parent

[PRD — FIX-JTAC-STOP-AUTOLASE](../PRD.md), issue [#333](https://github.com/VEAF/CTLD/issues/333). Stories 2, 3, 12, 13 and 19.

## What to build

Before the pull request, the fix is checked in a running mission. Injection goes through the HTTP runner, never the MCP tool.

- **An automatic scenario with no player**, tier `auto-check`: an enemy ground target and a ground JTAC group named `JTAC 1 6 8 8` are spawned **several kilometres from the player's aircraft** (nothing is ever spawned near a player's unit).
- **It checks** that the JTAC lases, then stops and starts it three times under the same name, as three VMCT markers would. After each start: the JTAC is registered and out of standby, it lases again on the right code, and a single loop runs (loop passes counted over a minute).
- **Everything is removed** at the end: the groups, the registry entry, every replaced function.

The result is recorded in this ticket, with the log lines that prove it. Then issue #333 is answered with what changed and closed.

## Acceptance criteria

- [x] Each check is recorded PASS or FAIL with its proof.
- [x] Nothing the scenario created or replaced is left in the mission afterwards.
- [x] Issue #333 is answered and closed with a comment (once the PR is merged): closed by PR #338, comment posted 2026-11-30.

## Result (2026-11-30, `Test_CTLDNEXT_01.miz` reloaded on the new build): PASS 13/13

Scenario `tests/dcs/noPlayer/scenario_jtac_stop_then_start.lua`, injected with the HTTP runner. A `Hummer` named
`JTAC 1 6 8 8` 4 km north-east of Batumi's runway centre (the player's UH-1 3.7 km away), an unarmed `Ural-375`
600 m beyond it, both on weapon hold.

```
[JTAC] register: 'JTAC 1 6 8 8', code 1688 (imposed), radio 40.4 FM
[JTAC] lase: 'JTAC 1 6 8 8', code 1688 on 'JSA target-1' (Ural-375), range 600 m, JTAC at 24 m, spot created
[JSA] PASS L0 the JTAC lases on 1688
CTLDJTACManager:stopAutoLase — 'JTAC 1 6 8 8' stopped
[JTAC] release claim on 'JSA target-1' (was: 'JTAC 1 6 8 8')
CTLDJTACManager:deregisterJTAC — 'JTAC 1 6 8 8' silently deregistered
[JSA] PASS C1.a the stop deregisters the JTAC
[JTAC] register: 'JTAC 1 6 8 8', code 1688 (imposed), radio 40.4 FM
[JSA] PASS C1.b the start registers a new JTAC, out of standby, on 1688
[JTAC] lase: 'JTAC 1 6 8 8', code 1688 on 'JSA target-1' (Ural-375), range 600 m, JTAC at 24 m, spot created
[JSA] PASS C1.c it lases again on 1688
[JSA] PASS C1.d a single loop (3 passes in 45 s)
```

Cycles 2 and 3 give the same lines (C2.a–d, C3.a–d all PASS). Stop and start ran in the same millisecond each time,
as VMCT does; the JTAC lased again one second later. Three loop passes in 45 s, at the 15 s lase interval, is one
loop; the "already active" warning of the issue never appears.

**Cleanup.** After the run: no `JTAC 1 6 8 8` or `JSA target` group, no registry entry, the loop counter removed.

## Blocked by

- [01 — A JTAC stopped by script is deregistered, and runs a single loop](01-stop-deregisters-one-loop.md)

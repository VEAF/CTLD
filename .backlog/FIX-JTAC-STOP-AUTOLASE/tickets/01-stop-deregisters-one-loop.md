# 01 — A JTAC stopped by script is deregistered, and runs a single loop

**Status:** ✅ done (PR #338) · **Type:** AFK

## Parent

[PRD — FIX-JTAC-STOP-AUTOLASE](../PRD.md), issue [#333](https://github.com/VEAF/CTLD/issues/333). Stories 1 to 18.

## What to build

A mission script that stops a JTAC's auto-lase and then starts it again under the same name gets a JTAC that lases, with the code and radio given to the start.

- **The stop deregisters the JTAC**, through the existing silent deregistration: laser off, current target and every claim released, a non-imposed code back in the pool, registry entry removed, player menus rebuilt, no "JTAC dead" event. Stopping a JTAC that is not registered keeps its warning and does nothing else.
- **One auto-lase loop per JTAC.** Each loop is bound to the registry entry it was started for, and stops as soon as the entry under its name is absent or is another one: a stop and a start in the same millisecond, repeated, never leave two loops running. This holds for group-keyed and unit-keyed JTACs.
- **Unchanged:** the F10 "Standby Mode" toggle, the resume after a vehicle unload, the start's "already active" warning for a JTAC that really is registered.
- **Documentation:** the API reference rows (English and French) of the stop (it deregisters: kept) and of the resume (fixed: it resumes a JTAC after its vehicle was unloaded, in transit to idle); the legacy API page's mapping of the v1 stop checked.
- **CHANGELOG:** a *Fixed* entry under `[Unreleased]`, citing #333. Rebuild.

## Acceptance criteria

- [x] Tests written first, failing for the right reason, then green: the stop deregisters (laser off, claims released, non-imposed code freed, imposed code not, menus rebuilt, no "JTAC dead" event).
- [x] Stop then start under the same name: the JTAC is out of standby, has the new code and radio, lases on the loop's next pass, and no "already active" warning is logged.
- [x] Several stops and starts in the same millisecond: loop passes counted over simulated time show a single loop.
- [x] The v1 stop function gives the same result as the v2 one.
- [x] The existing JTAC specs (standby toggle, vehicle unload resume, imposed code, supplied radio) pass unchanged; full busted suite and luacheck green.
- [x] API reference rows (EN + FR) of the stop and the resume match the code; the legacy API page stays true.
- [x] `CHANGELOG.md` `[Unreleased]` has the *Fixed* entry; `CTLD.lua` rebuilt.

## Blocked by

None — can start immediately.

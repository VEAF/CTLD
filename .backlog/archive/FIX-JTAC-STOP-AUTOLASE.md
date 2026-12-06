# FIX-JTAC-STOP-AUTOLASE

**Status:** merged (PR #338). Compacted from `FIX-JTAC-STOP-AUTOLASE/` on 2026-12-06; the ticket files live on in git history.

Issue #333 (VMCT): a JTAC stopped then started again by script under the same name stayed in standby and never lased again (about two hours without a marker JTAC on the VMCT server). The stop now deregisters the JTAC, as documented and as in v1, and a JTAC runs a single auto-lase loop whatever the stops and starts.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-stop-deregisters-one-loop` | ✅ done (PR #338) (PR #338) | 01 — A JTAC stopped by script is deregistered, and runs a single loop |
| `02-live-check` | ✅ done (PR #338) (PR #338) | 02 — Live check: stop and start a JTAC three times, as VMCT markers do |

## PRD

## FIX-JTAC-STOP-AUTOLASE — a JTAC stopped then started again by script never lases again

**Status:** ✅ done (PR #338) — decisions taken in the grill of 2026-11-30 (below).

GitHub issue [#333](https://github.com/VEAF/CTLD/issues/333), reported by veaf-Sharko for VMCT (VMCT 6.37.0, CTLD 2.0.0-rc17; same code on `develop` 2.1.0).

### Problem Statement

A mission script that stops a JTAC's auto-lase and then starts it again under the same group name gets a JTAC that never lases again.

VMCT does exactly this each time a player spawns a JTAC from a map marker: it calls the stop, then the start, on a group named after the laser code (`JTAC 1 6 8 8` for the default code 1688). The AFAC spawn uses the same pair. The first marker JTAC of a code lases. Every later marker on the same code produces, in the same millisecond, the log line "set to standby" then the warning "JTAC already active", and from then on that JTAC never lases: the previous laser goes off at the next pass of the loop, and the player still reads VMCT's success message ("JTAC spawned, lasing on 1688"). On the VMCT server on 2026-11-23, this cost about two hours of play without that JTAC; the same pair appears on 2026-11-21. Only the F10 "Standby Mode" toggle brought the laser back.

The cause: the stop only puts the JTAC in **standby** and keeps it in CTLD's registry, although the developer documentation says it "stops auto-lase and deregisters the JTAC". The start then finds the JTAC still registered, warns that it is already active, and returns it unchanged, still in standby. Nothing but the player's F10 toggle ever leaves standby.

A second, smaller defect sits next to it: the developer documentation says the resume function "resumes a JTAC that was paused (standby mode)". It does not: it resumes a JTAC after its vehicle was unloaded, and never touches standby.

### Solution

Stopping a JTAC's auto-lase by script **deregisters** it, as the documentation says and as CTLD v1 did: its laser goes off, its target claims are released, its laser code goes back to the pool unless it was imposed, it leaves the registry and the players' menus, and no "JTAC dead" event is sent. A start that follows registers it afresh, with the code and radio it is given, and it lases.

A JTAC has **one** auto-lase loop, whatever the sequence of stops and starts, including a stop and a start in the same millisecond.

Standby stays what it is for the player: the F10 toggle. The documentation of the resume function says what it really does.

### User Stories

1. As a mission maker whose script stops a JTAC and starts it again under the same name, I want the JTAC to lase again after the start, so that a player's new JTAC works.
2. As a VMCT player who spawns a second JTAC from a map marker on a code already used, I want it to lase, as the first one did, so that I can strike.
3. As a VMCT player, I want every later marker JTAC on the same code to lase too, so that the third and fourth markers work as well.
4. As a mission maker, I want the stop to switch the JTAC's laser off at once, so that no spot stays on a target after the stop.
5. As a pilot using a JTAC's target, I want its target claims to be released when it is stopped, so that another JTAC can designate the same target.
6. As a mission maker who did not impose a laser code, I want the code of a stopped JTAC to go back to the pool, so that codes are not used up by JTACs that no longer exist.
7. As a mission maker who imposed a laser code, I want the stop not to put that code in the pool, so that it is not handed to another JTAC.
8. As a player, I want a stopped JTAC to leave my JTAC menu, so that I am not offered a JTAC that no longer lases.
9. As a mission maker listening to CTLD's events, I want a stop not to be reported as a JTAC death, so that my death handling is not triggered by a script stop.
10. As a mission maker, I want a start after a stop to use the laser code and the radio given to the start, so that a new marker's code and frequency are the ones announced.
11. As a mission maker, I want the start after a stop not to log "JTAC already active", so that the log does not report a problem that is not there.
12. As a mission maker, I want one JTAC to run a single auto-lase loop whatever I do, so that it does not search, lase or claim targets twice as often.
13. As a mission maker who stops and starts a JTAC several times in the same millisecond, I want it still to run a single loop, so that repeated markers do not pile loops up.
14. As a mission maker using the v1 function name to stop a JTAC, I want the same result as the v2 function, so that a v1 script keeps working.
15. As a player, I want the F10 "Standby Mode" toggle to keep working as today, so that I can still pause and resume a JTAC myself.
16. As a pilot unloading a JTAC vehicle, I want it to resume lasing as today, so that the fix does not change the vehicle path.
17. As a developer reading the API reference, I want the resume function's row to say that it resumes a JTAC after its vehicle was unloaded, so that I do not call it to leave standby.
18. As a developer reading the API reference, I want the stop function's row to keep saying that it deregisters the JTAC, so that the documentation and the code agree.
19. As the VMCT maintainers, I want the issue answered and closed with what changed, so that we know which CTLD version fixes it.

### Implementation Decisions

- **The stop deregisters.** The JTAC manager's stop of auto-lase uses the existing silent deregistration (the one used when a JTAC vehicle is packed into crates): laser off, current target and every claim released, non-imposed code freed, registry entry removed, player menus rebuilt, no "JTAC dead" event. Stopping a JTAC that is not registered keeps its current warning and does nothing else. This matches v1, where the stop flag led the loop to clean the JTAC up completely (laser cancelled, targets and radio data cleared, submenu removed, entry removed).
- **The start needs no change for this.** Once the entry is gone, the start registers the JTAC as new, with its code, smoke, lock, colour and radio; its "already active" warning stays for a start on a JTAC that really is registered.
- **One loop per JTAC.** The auto-lase loop is scheduled with the JTAC's registry name and looks the entry up by that name on every pass, so after a deregistration and an immediate registration under the same name the old loop would find the new entry and keep running beside the new loop. Each loop is bound to the registry entry it was started for and stops as soon as the entry under its name is absent or is a different one. This covers both kinds of JTAC: group-keyed (drones, vehicles, scripted JTACs) and unit-keyed (a troop group's JTAC).
- **Standby is unchanged.** It stays a player feature, set and cleared by the F10 toggle; no script path enters it any more.
- **The resume function is unchanged**; only its API reference row changes, in English and in French: it resumes a JTAC after its vehicle was unloaded (in transit to idle) and restarts its lasing.
- **Documentation:** the API reference rows (English and French) of the stop (kept: it deregisters) and of the resume (fixed). The mission maker's legacy API page maps the v1 stop to the v2 stop; its wording is checked and stays true.
- **CHANGELOG:** a *Fixed* entry under `[Unreleased]`, citing #333.
- No configuration or catalogue change; no new player-facing text, so no translation.

### Testing Decisions

- **A good test** checks what a caller and a player observe: the registry, the laser, the codes in the pool, the menus rebuilt, the events published, whether the JTAC lases after a start, and how many loops run. It does not check internal fields for their own sake.
- **Seam:** the JTAC manager's public API in busted, with the DCS stubs of the test helpers, beside the existing JTAC manager specs (the functional ones already cover the start with an imposed code and a supplied radio, and the loop's logging). Tests are written first and must fail for the right reason:
  - the stop deregisters: laser off, claims released, a non-imposed code back in the pool, an imposed one not, menus rebuilt, no "JTAC dead" event;
  - stop then start under the same name: a JTAC out of standby, with the new code and radio, that lases on the loop's next pass, and no "already active" warning;
  - several stops and starts in the same millisecond: the loop passes counted over simulated time show a single loop;
  - the v1 stop function gives the same result as the v2 one;
  - the F10 standby toggle and the vehicle unload resume behave as before (the existing specs pass unchanged).
- **Live check:** an automatic scenario with no player, injected with the HTTP runner (never the MCP tool), tier `auto-check`. An enemy target and a ground JTAC group named `JTAC 1 6 8 8` are spawned several kilometres from the player's aircraft (never near a player's unit). The scenario checks that the JTAC lases, then stops and starts it three times, as three VMCT markers would; after each start the JTAC lases again on the right code, with a single loop (passes counted over a minute). Everything is removed at the end. It needs the mission reloaded on the new build; no visual check by the user.

### Out of Scope

- The F10 "Standby Mode" toggle.
- Any change to VMCT.
- Making the resume function leave standby.
- Troop JTACs keyed by unit beyond what the one-loop guard covers by itself.

### Further Notes

- Lot ID `FIX-JTAC-STOP-AUTOLASE`, branch `fix/FIX-JTAC-STOP-AUTOLASE`.
- The issue's own second suggestion (keep standby and let the start leave it) was set aside in the grill: it contradicts the documentation and v1, and a JTAC stopped by script would keep its laser code.
- At the end, the issue is answered and closed with a comment.

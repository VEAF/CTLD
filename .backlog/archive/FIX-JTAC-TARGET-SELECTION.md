# FIX-JTAC-TARGET-SELECTION

**Status:** merged (PR #357). Compacted from `FIX-JTAC-TARGET-SELECTION/` on 2026-12-23; the ticket files live on in git history.

Reported from VMCT (shop JTAC drone, 2026-12-06): a v2 JTAC has no way to choose its target. v1's per-JTAC "Selection" menu was never ported; `selectedTarget` was set by nothing. Restores it (Reset, Refresh, one entry per visible enemy type). The drone is an ordinary CTLD JTAC: no VMCT change.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-target-selection-menu` | merged (PR #357) | 01 — Target selection in the per-JTAC F10 submenu |

## PRD

# FIX-JTAC-TARGET-SELECTION — the pilot chooses the target a JTAC lases

Status: merged (PR #357)

Reported by David on 2026-12-06 on the VEAF Campagne server, from VMCT (`VMCT FIX-SHOP-JTAC-CTLD-CONTROL`): the JTAC drone bought in the campaign shop "cannot be controlled as a CTLD JTAC and ignores CTLD's target priorities".

## What was measured

- The drone **is** an ordinary CTLD JTAC. VMCT's `veafSpawn.spawnAFAC` ends in `CTLDJTACManager:autoLase(name, code, false, "all", nil, radio)`, the same call as any script-registered JTAC, and the dcs.log shows `[JTAC] register: 'Enfield 9 1', code 1688 (imposed), radio 40.4 FM`, then claims and lases. It gets the same per-JTAC F10 submenu as every other JTAC, and the automatic priorities (`hpriority`/`priority` in a unit name, then air defence, then the nearest) already apply: the log shows it taking an Osa, a radar and manpads before infantry.
- The warning `stopAutoLase — JTAC not found` before the registration is harmless: VMCT stops a JTAC that does not exist yet before starting it.
- What is missing is **not specific to the drone**: v1 gave every JTAC a "Selection" menu (`Reset TGT Selection` and one entry per visible enemy type, `migration/source/CTLD.lua` ~l.4447-4570 and `ctld.setJTACTarget` ~l.5800). v2 kept the field `selectedTarget` and a "was selected" flag in the messages, but nothing ever sets it and no menu offers it. A JTAC of v2 lases whatever its automatic rules pick and the pilot cannot say otherwise.

## Scope

[01 — Target selection in the per-JTAC F10 submenu](tickets/01-target-selection-menu.md). No change in VMCT.

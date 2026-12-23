# FIX-TROOP-ZONE-UPDATED-EVENT

**Status:** merged (PR #375). Compacted from `FIX-TROOP-ZONE-UPDATED-EVENT/` on 2026-12-23; the ticket files live on in git history.

Reported from VMCT (2026-12-15): `registerFOBAsTroopZone`, `unregisterTroopZone` and `setTroopZoneActive` publish no `OnTroopZoneUpdated`, so a grounded player's troop menu misses a new FOB and keeps a zone that changed sides. They publish it now.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-publish-troop-zone-updated` | ✅ done | 01 — Publish OnTroopZoneUpdated from the three functions |

## PRD

# FIX-TROOP-ZONE-UPDATED-EVENT — a troop zone that changes refreshes the grounded players' troop menu

Status: ✅ done

Reported from VMCT (lot CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14, tickets 03 and 04, measured 2026-12-15 on CTLD 2.2.1).

## Problem

`CTLDPlayerManager` rebuilds a grounded player's troop menu on `OnTroopZoneUpdated`.
Three functions of `CTLDZoneManager` change the troop zones without publishing it:

- `registerFOBAsTroopZone`: the pilot who builds a FOB and stays landed in it gets no « Load from » entry until they take off and land again.
- `unregisterTroopZone` and `setTroopZoneActive`: when a mission moves a zone to the other coalition (VMCT unregisters it, then registers it again under the new side) or turns it off, a helicopter already on the ground keeps the old menu. The old side keeps a « Load from » entry that refuses to load; the new side does not get one.

The zones themselves are right: only the menus lag.

## Fix

The three functions publish `OnTroopZoneUpdated`, as `registerFOBAsLogistic`, `activateLogisticZone` and `deactivateLogisticZone` already publish `OnLogisticZoneUpdated`: an added zone in `unitsAdded`, a removed or deactivated one in `unitsRemoved` with its `reason`.
Nothing is published when nothing changes (zone already registered, unknown name).
The FARP troop zone, registered through `registerFOBAsTroopZone`, gets the same refresh.

## Tickets

| # | Ticket | Status |
|---|---|---|
| 01 | [Publish OnTroopZoneUpdated from the three functions](tickets/01-publish-troop-zone-updated.md) | ✅ |

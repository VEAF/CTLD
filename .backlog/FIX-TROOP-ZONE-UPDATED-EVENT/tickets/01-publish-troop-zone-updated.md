# 01 — Publish OnTroopZoneUpdated from the three functions

Status: ✅ done

`registerFOBAsTroopZone`, `unregisterTroopZone` and `setTroopZoneActive` (`src/CTLD_zone.lua`) publish `OnTroopZoneUpdated`.
Test: `tests/ci/unit/troop_zone_updated_event_spec.lua`.

Measured on the built `CTLD.lua` under VMCT's Lua mocks: a FOB registration publishes 1 event (0 before); the six changes of hands VMCT makes on an airfield publish 8 (0 before), and the zone still serves the right side at each step.

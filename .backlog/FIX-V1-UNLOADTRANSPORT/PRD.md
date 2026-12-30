# FIX-V1-UNLOADTRANSPORT - Script unloading of vehicles

Status: implemented

## Problem

`ctld.unloadTransport` and `ctld.unloadInProximityToEnemy` act on troops only; v1 unloaded vehicles too.

## Solution (approved rules)

- `unloadTransport(unitName, vehicleTypes)`: troops as before, in every case; then vehicles. Without a list, all the
  vehicles CTLD holds aboard; with one, one vehicle per item, if aboard.
- In a pickup zone, vehicles go back to the base (one stock given back to a zone counting groups), as in v1; elsewhere
  they are set down, only when the aircraft is on the ground.
- `unloadInProximityToEnemy` (AI only): the troops; with none aboard, the vehicles, as in v1.
- Vehicles carried by DCS cargo are left to DCS.

## Tickets

1. Script vehicle unloading

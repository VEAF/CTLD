# FIX-V1-LOADTRANSPORT - Script loading gives vehicles again, and picks up what lies nearby

Status: implemented

## Problem

`ctld.loadTransport` and `ctld.preLoadTransport` load no vehicle, unlike v1, and `loadTransport` does not take back
the troops standing nearby.

## Solution (approved rules)

- `loadTransport(unitName, vehicleTypes)`: troops, then vehicles. For each, what stands nearby first, else creation
  in a pickup zone with stock. Aircraft on the ground.
- `vehicleTypes` is an optional list of DCS types; without it, any loadable vehicle standing nearby (those the F10
  menu offers) first, then the first types of the aircraft's list, up to its capacity.
- Only types of `loadableVehiclesRED/BLUE`, within `maxWholeVehiclesOnboard`, vehicles aboard included. What cannot
  be loaded is skipped and logged, the rest is loaded.
- `preLoadTransport(unitName, list)` or `(unitName, number, false)`: vehicles created aboard, no zone, same checks.

## Tickets

1. Script vehicle loading

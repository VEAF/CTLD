# FIX-AA-AXIS-MAGNETIC - the AA defence axis follows the pilot's compass

Status: implemented

## Problem Statement

The main defence axis announced when an AA system is deployed does not match the pilot's compass, and a system an AI
delivers on a zone with an `aaAxis` is turned by the same error. Reported by The-Skull after a flight test.

## Solution

Magnetic heading = map heading minus the declination, both ways. No correction towards true north: DCS does not apply
one to its compasses.

Measured in DCS on 2026-12-29 (Caucasus, UH-1H parked, map heading 0.42 degrees): declination 6.42, map-to-true-north
angle 5.8, `LoGetMagneticYaw` and both cockpit compass cards 354.0. CTLD gave 348.2.

## User Stories

1. As a pilot, I want the announced axis to read like my compass, so that I can point the system at the threat.
2. As a Mission Maker, I want `aaAxis` to be a compass heading, so that the delivered site faces where I said.

## Implementation Decisions

- Only the two conversions of the AA assembly manager change. The site of a pilot unpack was already right.

## Testing Decisions

- The axis specs give the map a non-zero angle to true north, which must not reach the result.

## Out of Scope

- Other uses of the true-north correction.

# FIX-FATCOW-FARP-NO-SERVICE — an enemy soldier near a Fat Cow's FARP stops its ground crew

Status: merged (PR #PRNUM)

Reported on the VEAF Campagne server (2026-12-06): a Ka-50 on the FARP of an AI Fat Cow, radio selector on GRND CREW, got no answer from the ground crew. Investigated and measured in VMCT (lot `FIX-FATCOW-FARP-NO-SERVICE` there).

## What was measured (2026-12-07, VMCT campaign mission, DCS bridge, Ka-50 III)

| Condition | FARP coalition | Ground crew |
|---|---|---|
| no enemy | 2 (blue) | "copy", fuel taken from the FARP |
| red CSAR pilots at 158 m and 326 m | 3 (contested) within 15 s | no answer |
| pilots removed | 2 again | "copy" |
| one red pilot at 600 m / 1500 m / 3000 m | 3 / 3 / 2 | not asked |
| `Airbase:autoCapture(false)`, red pilot at 600 m | stays 2 | "copy" |

A CSAR pilot, invisible and immortal, still counts for the capture. The FARP was blue from its deployment: no explicit coalition is needed.

## Scope

One ticket: [01 — capture off](tickets/01-capture-off.md).

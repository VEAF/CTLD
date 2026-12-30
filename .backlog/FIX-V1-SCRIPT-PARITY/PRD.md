# FIX-V1-SCRIPT-PARITY - Two v1 script behaviours lost (#452, #454)

Status: implemented

## Problem

v1 missions calling `ctld.spawnGroupAtTrigger`, `ctld.spawnGroupAtPoint`, `ctld.preLoadTransport` or
`ctld.cratesInZone` get different results: troops of the closest template instead of the requested ones (#452), and
cargo placed in the Mission Editor no longer counted (#454).

## Solution

As written in the two issues.

## Tickets

1. Troops asked by number or composition (#452)
2. Mission-editor cargo counted in a zone (#454)

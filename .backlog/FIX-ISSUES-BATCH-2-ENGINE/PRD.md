# FIX-ISSUES-BATCH-2-ENGINE - second batch of code review defects

Status: implemented

## Problem Statement

Four open issues with a visible effect on missions: #426, #415, #414 and #408, and two older departures from v1 in
the pickup zones found by the review.

## Solution

One fix per issue, see `tickets/`.

## User Stories

1. As a Mission Maker migrating from v1, I want my pickup zone limits to keep their meaning.
2. As a pilot, I want only crates I can build to be offered.
3. As a scene author, I want the documented side values to work.
4. As a JTAC user, I want two JTACs never to mark the same target unless I asked for it.

## Testing Decisions

Unit and functional specs; no DCS trial (user's choice for this batch).

## Out of Scope

- #416: moved to its own lot, with a redesign of the template list in ctld-tools.

# UX-MISSION-ORDER-LABEL — call it "mission order after landing", not "drop order"

Status: done

Decided 2026-12-23 with the user, while preparing the 2.3.0 release notes.

## Problem Statement

A troop template's `dropOrder` (FEAT-TROOP-DROP-ORDER) is shown as "Drop order" ("Ordre de dépôt" in French). A Mission
Maker can read it as the order given to jump from the aircraft, when it is the mission the group carries out once on
the ground.

## Solution

Every displayed label says **mission order after landing** ("ordre de mission après atterrissage"), short form
**mission order**: the ctld-tools column and its validation message, the mission-maker and developer pages (EN + FR),
the glossary, the troops diagram, and the unreleased changelog entries.

## Implementation Decisions

- Displayed text only. The configuration key `dropOrder`, its values and aliases, the catalogue and `configVersion` do
  not change; no mission needs migrating.
- Page anchors follow the new headings (`#the-mission-order-of-a-troop-template`,
  `#the-mission-order-of-a-dropped-group`), and every link to them is updated.
- Code comments, test names and the lot id FEAT-TROOP-DROP-ORDER stay as they are: not displayed.

## Testing Decisions

- The ctld-tools web test reads the column by its new name; pytest, ruff, vitest and the docs build pass.

## Out of Scope

- Renaming the configuration key.

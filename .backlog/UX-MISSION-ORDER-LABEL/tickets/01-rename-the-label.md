# 01 — Rename the displayed label

Status: done · AFK · Blocked by: none

## What to build

"Drop order" becomes "Mission order after landing" (short form "mission order"; French "Ordre de mission après
atterrissage" / "ordre de mission") wherever it is displayed: ctld-tools (column, validation message), mission-maker
and developer pages EN + FR with their anchors and links, the glossary, the troops diagram, the unreleased changelog.

## Acceptance criteria

- [x] No displayed "drop order" / "ordre de dépôt" left; the key `dropOrder` unchanged.
- [x] pytest, ruff (check + format), vitest pass; links checked by CI (mkdocs not installed locally).

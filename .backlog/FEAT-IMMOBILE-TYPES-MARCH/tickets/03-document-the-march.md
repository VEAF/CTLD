# 03 — Document the march

**Status:** ✅ done (PR #347) · **Type:** AFK

## Parent

[PRD — FEAT-IMMOBILE-TYPES-MARCH](../PRD.md). Stories 18 to 20.

## What to build

- **Developer documentation** (troops page, EN + FR): the march treatment — the one routing function, the immobile types, the carried mortar, the stand-in, the end of the march and the rebuild, with a link to ADR 0031.
- **Mission maker's guide** (EN + FR): what a mission maker sees, and the limits — a route given by another script leaves the mortar behind; a group stopped by a fight does not resume its march; a group with a DCS `JTAC` unit is recreated at departure and at arrival (scripts look its units up by name).
- **Roadmap:** the entry "Groupes déposés — le mortier et le JTAC ne suivent pas la route de leur groupe" replaced by a pointer to ADR 0031; two entries added — a configurable list of immobile types; resuming the remaining route after a stop.
- **CHANGELOG:** an entry under `[Unreleased]`.

## Acceptance criteria

- [x] Developer page and mission maker's guide updated in English and French, anchors and links checked.
- [x] Roadmap entry replaced and the two new entries added.
- [x] `CHANGELOG.md` `[Unreleased]` entry.

## Blocked by

- [01 — The mortar is carried by its servant during the march](01-carried-mortar.md)
- [02 — An immobile JTAC marches under a stand-in](02-jtac-stand-in.md)

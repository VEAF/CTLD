# 02 — Document the animated troop parachute, with the ParaSim download link everywhere

**Status:** ✅ done (PR #336) · **Type:** AFK

## Parent

[PRD — FEAT-PARASIM-PARADROP](../PRD.md), [ADR 0030](../../../dev/adr/0030-animated-troop-parachute-is-delegated-to-parasimnative.md). Stories 16 to 19.

## What to build

Every place where CTLD is consulted tells its reader about the animated troop parachute. Each of them says that **the ParaSim mod must be installed on the server to see the paratroopers animated under canopy**, with a link to its download page, `https://github.com/FullGas1/ParaSim/releases`. Everything is written in English and in French.

- **Pilot guide.** The parachute page, and the troop transport page where it describes the parachute: what the pilot sees with the animated troop parachute (the soldiers jump, descend and land scattered, then the group stands where they landed) and without it (as today); the announced descent time; soldiers who could not jump are lost.
- **Mission maker's guide.** An "animated troop parachute" section:
  - the mod is installed on the server only, in version 0.3 or more;
  - there is no setting;
  - the fallback to the virtual troops parachute is automatic, and the log line says why;
  - during the descent the soldiers are already ground units under their final names, which matters to scripts that count units;
  - a pointer to the mortar and JTAC limit recorded in the roadmap.
- **The descent-rate setting** (`parachuteDescentRateTroops`), in the settings table and in its `ctld-tools` schema description: it applies to the virtual troops parachute only. This is a description change, so there is no `configVersion` change and no catalogue shape.
- **Developer documentation** (troop subsystem): the contract in short, and a link to ADR 0030.
- **README**: the feature list, which says "Virtual Parachute" today.
- **CHANGELOG**: the *Added* entry of ticket 01, completed with the download link.

## Acceptance criteria

- [x] The pilot guide (English and French) describes what the pilot sees with and without the animated troop parachute, and links to the ParaSim download page.
- [x] The mission maker's guide (English and French) has the "animated troop parachute" section with installation, version, no setting, fallback and log line, the soldiers seen as ground units during the descent, the roadmap pointer, and the download link.
- [x] The settings table (English and French) and the schema description (English and French) say that the descent rate applies to the virtual troops parachute only, and mention the mod and its link.
- [x] The developer documentation summarizes the contract and links ADR 0030 and the download page.
- [x] The README feature list and the `CHANGELOG` entry mention the mod and link its download page.
- [x] No `configVersion` change and no catalogue shape; the documentation build has no broken link (anchors and links checked by hand: `mkdocs` is not installed locally, and the site is built by the CI on `develop`).

## Also fixed in this ticket (asked by the user, 2026-11-30)

The developer page on crates (English and French) linked ADR 0024 at `github.com/FullGas1/CTLD`, which does not exist
(the GitHub API answers 404, with no redirection). The link now points to `github.com/VEAF/CTLD`, where the ADR is.
The paragraph that cites it was checked against the code and is accurate: the crate spawn plan, the row layout
(`size + crateSpawnGap`, rows as long as the aircraft), the side picked at random and flipped when it stands in another
aircraft's volume, the radial rule for a model without a size (the default `sling` model has none), the single crate
of Request Equipment, and the scene pack's third return value.

## Blocked by

- [01 — Hand the parachuted group to ParaSimNative, act on its signal, fall back otherwise](01-hand-the-group-to-parasim.md) (it documents its behaviour)

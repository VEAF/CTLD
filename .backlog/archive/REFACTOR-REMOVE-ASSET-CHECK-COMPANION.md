# REFACTOR-REMOVE-ASSET-CHECK-COMPANION

**Status:** merged (PR #354). Compacted from `REFACTOR-REMOVE-ASSET-CHECK-COMPANION/` on 2026-12-06; the ticket files live on in git history.

The dev-time asset-check companion overlapped ctld-tools' validation, which however missed troop template types, AI zone vehicles and aircraft loadable vehicles. ctld-tools now checks them; then the companion is removed, the guide points to ctld-tools, ADR 0007 addendum.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-validate-every-configured-type` | ✅ done (PR #354) | 01 — ctld-tools validates every DCS type a mission's configuration names |
| `02-remove-the-companion` | ✅ done (PR #354) | 02 — Remove the asset-check companion, and point to ctld-tools' validation |

## PRD

## REFACTOR-REMOVE-ASSET-CHECK-COMPANION — retire the dev-time asset-check companion

**Status:** ✅ merged (PR #354) — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: formalizes the `dev/roadmap.md` entry "ctld-tools — dépréciation du companion asset-check" (decided on 2026-07-20 to come as a separate lot).

### Problem Statement

The asset-check companion (`dist/CTLD_asset_check.lua`, built from `tools/companion/` by CI and attached to every release) is a script a mission maker loads into a mission during development: it checks every configured DCS type against the stock types of the datamine plus the declared mod types (`modTypes`), and warns on unknowns. ADR 0007 chose it because a mission's own configuration then lived in no repository and could only be checked inside DCS.

That is no longer true: ctld-tools reads the mission's configuration and validates it before DCS is even started. But its validation was narrower than the companion's (found in the grill of 2026-12-01, while writing the guide page): it checked the crates' `unit` and the two type-list settings, not the custom unit types of the troop templates (`loadableGroups[].componentTypes`), nor the AI zones' vehicles (`aiZones[].vehicleTypes`, the keys of `aiZones[].vehicleStock`), nor the vehicles each aircraft may carry (`capabilitiesByType[].loadableVehiclesRED/BLUE`). The AA system parts and the object registry are fixed in the engine, not in a mission's configuration, and the CI type lint already checks them.

### Solution

First, ctld-tools' validation covers every DCS type a mission's configuration names: the troop templates' custom types, the AI zones' vehicle types and the aircraft's loadable vehicles become errors when unknown, like the crates; a key of an AI zone's vehicle stock that is neither a known type, a declared mod type nor an AA system of the catalogue (the names its repair crates give) gets a non-blocking warning, since it may be the name of a scene that ctld-tools cannot know. Then the companion is removed: its source and build script, its spec, the CI step that builds and checks it, and its release asset. The guide's asset-validation page points to ctld-tools' validation and keeps explaining `modTypes`. An addendum to ADR 0007 records why the companion half of that decision is dropped. The type collector and the CI type lint, which the rest of the project uses, stay.

### User Stories

1. As a mission maker, I want one way to check the DCS types my configuration uses, so that I am not unsure which tool to trust.
2. As a mission maker, I want the asset-validation page to tell me to validate in ctld-tools, so that I find the check without reading history.
3. As a mission maker, I want `modTypes` still explained, so that I can declare the mod types my configuration uses.
4. As a mission maker who downloaded the companion before, I want the CHANGELOG to tell me what replaces it, so that I can remove it from my mission.
5. As a mission maker, I want older releases to keep their companion file, so that nothing I already have disappears.
6. As a mission maker, I want to be reminded that a known type name does not prove every client has the mod, so that I keep testing in DCS.
7. As a CTLD developer, I want CI and the release to stop building a file nobody needs, so that they are simpler and faster.
8. As a CTLD developer, I want the type collector and the CI type lint kept, so that the built-in scenes and the default configuration stay checked.
9. As a CTLD developer, I want ADR 0007 to say why its companion half is dropped, so that a future reader understands the change.
10. As the project owner, I want the roadmap entry (and its stale note about `logDefaults`) closed with a pointer to this lot, so that the roadmap stays current.

### Implementation Decisions

- **ctld-tools validation, extended** (same known set as today: the datamine ∪ `modTypes`): an unknown type in `loadableGroups[].componentTypes`, `aiZones[].vehicleTypes` or `capabilitiesByType[].loadableVehiclesRED/BLUE` is an **error** (blocks the install), naming the setting and the entry; a key of `aiZones[].vehicleStock` (other than `All`) that is not a known type and not an AA system name of the catalogue (the `_repairFor` values of its repair crates) is a **warning** (does not block), saying it must be a scene name if it is not a typo. Messages in English and French.
- **Removed**: `tools/companion/` (the validator and its build script), the companion spec, the CI step that builds and checks `dist/CTLD_asset_check.lua` and its upload, and the release's build step and asset.
- **Kept**: the type collector in the engine and its spec, the CI type lint over the configuration, the scene asset gate, and the `modTypes` setting (read by ctld-tools' validation).
- **Guide**: the asset-validation page (EN + FR) keeps its place and address, rewritten around ctld-tools' validation and `modTypes`, keeping the caveat that a known type name does not prove every client has the mod; the `modTypes` row of the settings table says ctld-tools' validation reads it.
- **ADR 0007**: an addendum — the companion is dropped because ctld-tools now validates the mission's own configuration at design time; the rest of the decision (lookup instead of probing, hard gate for scenes) stands.
- **CHANGELOG**: *Removed* — the companion, and what to use instead.
- **Roadmap**: the entry becomes a pointer to this lot; the stale note about `logDefaults` (no longer in the code) goes with it.

### Testing Decisions

- **The extended validation, tests first** (pytest, red for the right reason): an unknown type in each of the three new places is an error naming its setting and entry; a known one and a `modTypes` one pass; an unknown `vehicleStock` key is a warning, an AA system name or `All` is not; the shipped catalogue still validates clean. Prior art: the crate and type-list validation tests.
- **The removal**: the rest of the suite still green without the companion: busted in both file orders (the type collector and type lint specs unchanged), luacheck, the ctld-tools suite, and the CI and release workflows valid without the companion steps.
- **No live test**: nothing in the engine changes.

### Out of Scope

- Checking scene names in ctld-tools (it does not know the scenes; a warning only).
- Removing the type collector or the CI type lint.
- Checking at run time that clients have a mod installed.

### Further Notes

- Lot ID `REFACTOR-REMOVE-ASSET-CHECK-COMPANION`, branch `feature/REFACTOR-REMOVE-ASSET-CHECK-COMPANION`.
- The companion came with `ASSET-VALIDATION-REVAMP` (PR #27, ADR 0007).

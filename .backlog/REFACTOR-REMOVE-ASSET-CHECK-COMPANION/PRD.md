# REFACTOR-REMOVE-ASSET-CHECK-COMPANION — retire the dev-time asset-check companion

**Status:** ⬜ ready — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: formalizes the `dev/roadmap.md` entry "ctld-tools — dépréciation du companion asset-check" (decided on 2026-07-20 to come as a separate lot).

## Problem Statement

The asset-check companion (`dist/CTLD_asset_check.lua`, built from `tools/companion/` by CI and attached to every release) is a script a mission maker loads into a mission during development: it checks every configured DCS type against the stock types of the datamine plus the declared mod types (`modTypes`), and warns on unknowns. ADR 0007 chose it because a mission's own configuration then lived in no repository and could only be checked inside DCS.

That is no longer true: ctld-tools reads the mission's configuration and its validation does the same check, against the same stock set and the same `modTypes`, before DCS is even started. The companion is a second, later, manual way to get the same answer, which CI builds and every release ships. The only case it saw that ctld-tools does not — types a plugin scene adds at run time — is already covered by the plugins' own CI gate.

## Solution

The companion is removed: its source and build script, its spec, the CI step that builds and checks it, and its release asset. The guide's asset-validation page points to ctld-tools' validation and keeps explaining `modTypes`. An addendum to ADR 0007 records why the companion half of that decision is dropped. The type collector and the CI type lint, which the rest of the project uses, stay.

## User Stories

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

## Implementation Decisions

- **Removed**: `tools/companion/` (the validator and its build script), the companion spec, the CI step that builds and checks `dist/CTLD_asset_check.lua` and its upload, and the release's build step and asset.
- **Kept**: the type collector in the engine and its spec, the CI type lint over the configuration, the scene asset gate, and the `modTypes` setting (read by ctld-tools' validation).
- **Guide**: the asset-validation page (EN + FR) keeps its place and address, rewritten around ctld-tools' validation and `modTypes`, keeping the caveat that a known type name does not prove every client has the mod; the `modTypes` row of the settings table says ctld-tools' validation reads it.
- **ADR 0007**: an addendum — the companion is dropped because ctld-tools now validates the mission's own configuration at design time; the rest of the decision (lookup instead of probing, hard gate for scenes) stands.
- **CHANGELOG**: *Removed* — the companion, and what to use instead.
- **Roadmap**: the entry becomes a pointer to this lot; the stale note about `logDefaults` (no longer in the code) goes with it.

## Testing Decisions

- **A good test** here is the rest of the suite still green without the companion: busted in both file orders (the type collector and type lint specs unchanged), luacheck, the ctld-tools suite, and the CI and release workflows valid without the companion steps.
- **No new test**: nothing is added; the companion spec goes with the companion.
- **No live test**: nothing in the engine changes.

## Out of Scope

- Any change to ctld-tools' validation itself.
- Removing the type collector or the CI type lint.
- Checking at run time that clients have a mod installed.

## Further Notes

- Lot ID `REFACTOR-REMOVE-ASSET-CHECK-COMPANION`, branch `feature/REFACTOR-REMOVE-ASSET-CHECK-COMPANION`.
- The companion came with `ASSET-VALIDATION-REVAMP` (PR #27, ADR 0007).

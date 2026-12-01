# 02 — Remove the asset-check companion, and point to ctld-tools' validation

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-ASSET-CHECK-COMPANION](../PRD.md). Stories 2 to 10.

## What to build

- Remove `tools/companion/` (validator and build script), the companion spec, the CI step that builds, checks and uploads `dist/CTLD_asset_check.lua`, and the release's build step and asset.
- Keep the type collector and its spec, the CI type lint, the scene asset gate and `modTypes`.
- Guide: the asset-validation page (EN + FR) rewritten around ctld-tools' validation and `modTypes`, keeping the mod caveat; the `modTypes` row of the settings table (EN + FR).
- ADR 0007 addendum; CHANGELOG *Removed*; the roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [x] No reference to the companion left outside history (archived lots, ADR 0007's original text, older CHANGELOG entries).
- [x] busted green in both file orders, luacheck green, ctld-tools suite and ruff green; the CI and release workflows parse without the companion steps.
- [x] Guide (EN + FR), ADR 0007 addendum, CHANGELOG and roadmap updated.

## Result

Removed `tools/companion/` and `companion_asset_check_spec.lua`; the CI build job no longer builds, checks nor uploads `dist/CTLD_asset_check.lua`, and the release no longer builds nor attaches it (both workflows parse). The asset-validation page (EN + FR) now lists what ctld-tools checks (errors and the `vehicleStock` warning), keeps `modTypes` and the mod caveat, and tells a mission still loading the companion to remove it; the `modTypes` row and the developer architecture page (EN + FR) updated. ADR 0007 addendum 1. busted 2161/0 in both orders (the 6 companion tests gone), luacheck 0/0, `CTLD.lua` rebuilt.

## Blocked by

- [01 — ctld-tools validates every configured type](01-validate-every-configured-type.md)

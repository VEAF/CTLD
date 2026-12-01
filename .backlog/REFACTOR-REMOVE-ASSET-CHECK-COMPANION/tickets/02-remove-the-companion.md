# 02 — Remove the asset-check companion, and point to ctld-tools' validation

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-ASSET-CHECK-COMPANION](../PRD.md). Stories 2 to 10.

## What to build

- Remove `tools/companion/` (validator and build script), the companion spec, the CI step that builds, checks and uploads `dist/CTLD_asset_check.lua`, and the release's build step and asset.
- Keep the type collector and its spec, the CI type lint, the scene asset gate and `modTypes`.
- Guide: the asset-validation page (EN + FR) rewritten around ctld-tools' validation and `modTypes`, keeping the mod caveat; the `modTypes` row of the settings table (EN + FR).
- ADR 0007 addendum; CHANGELOG *Removed*; the roadmap entry becomes a pointer to this lot.

## Acceptance criteria

- [ ] No reference to the companion left outside history (archived lots, ADR 0007's original text, older CHANGELOG entries).
- [ ] busted green in both file orders, luacheck green, ctld-tools suite and ruff green; the CI and release workflows parse without the companion steps.
- [ ] Guide (EN + FR), ADR 0007 addendum, CHANGELOG and roadmap updated.

## Blocked by

- [01 — ctld-tools validates every configured type](01-validate-every-configured-type.md)

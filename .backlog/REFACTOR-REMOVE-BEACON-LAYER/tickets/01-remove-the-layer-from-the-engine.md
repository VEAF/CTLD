# 01 — Remove the beacon map layer from the engine

**Status:** ✅ done · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-BEACON-LAYER](../PRD.md). Stories 4 to 7.

## What to build

- The beacon manager loses the layer: the toggle function, its drawing and mark helpers, the per-player layer state, the adding and removing of a beacon on open layers when it is dropped or destroyed, and the `OnBeaconLayerToggled` event. Its two translated messages leave the dictionaries (the build's sync marks them stale).
- Developer docs (EN + FR): the beacon subsystem page and the event reference. CHANGELOG *Removed*.
- The beacon menu, transmissions, battery and RECON layers unchanged.

## Acceptance criteria

- [x] Tests written first, red while the layer exists, then green: no layer function on the beacon manager; a dropped and a destroyed beacon draw and remove nothing on the F10 map; specs that exercised the layer removed with it.
- [x] Full busted suite green in both file orders, luacheck green, `CTLD.lua` rebuilt.
- [x] Developer docs (EN + FR) and CHANGELOG updated.

## Result

`beacon_no_map_layer_spec` red first (layer functions present; the manager failed without its layer state), then green. Removed from `CTLD_beacon.lua`: `toggleLayer`, `_nextMark`, `_drawBeaconIcon`, `_removeMarkId`, `_addBeaconToLayers`, `_removeBeaconFromLayers`, `_layerState` and their four call sites; the two messages marked stale (dictionaries 1.44). Specs: the layer stubs left `beacon_scripted_api_spec`; `mark_ids_spec` cases [4] and [5] (the layer's mark allocation) removed. busted 2166/0 in both orders, luacheck 0/0. Docs: event reference (beacon events 5 → 4), beacon subsystem page, API reference summary line (EN + FR); CHANGELOG *Removed*.

## Blocked by

None — can start immediately.

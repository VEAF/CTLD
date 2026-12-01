# 01 — Remove the beacon map layer from the engine

**Status:** ⬜ ready · **Type:** AFK

## Parent

[PRD — REFACTOR-REMOVE-BEACON-LAYER](../PRD.md). Stories 4 to 7.

## What to build

- The beacon manager loses the layer: the toggle function, its drawing and mark helpers, the per-player layer state, the adding and removing of a beacon on open layers when it is dropped or destroyed, and the `OnBeaconLayerToggled` event. Its two translated messages leave the dictionaries (the build's sync marks them stale).
- Developer docs (EN + FR): the beacon subsystem page and the event reference. CHANGELOG *Removed*.
- The beacon menu, transmissions, battery and RECON layers unchanged.

## Acceptance criteria

- [ ] Tests written first, red while the layer exists, then green: no layer function on the beacon manager; a dropped and a destroyed beacon draw and remove nothing on the F10 map; specs that exercised the layer removed with it.
- [ ] Full busted suite green in both file orders, luacheck green, `CTLD.lua` rebuilt.
- [ ] Developer docs (EN + FR) and CHANGELOG updated.

## Blocked by

None — can start immediately.

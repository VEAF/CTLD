# REFACTOR-REMOVE-BEACON-LAYER

**Status:** merged (PR #353). Compacted from `REFACTOR-REMOVE-BEACON-LAYER/` on 2026-12-06; the ticket files live on in git history.

The beacon map layer was reachable from no menu, absent from v1, duplicated "List Beacons" and would have drawn a coalition's beacons for the enemy. Removed with its five settings and its event.

## Tickets

| Ticket | Status | Title |
|---|---|---|
| `01-remove-the-layer-from-the-engine` | ✅ done (PR #353) | 01 — Remove the beacon map layer from the engine |
| `02-remove-the-settings-from-the-catalogue` | ✅ done (PR #353) | 02 — Remove its five settings from the catalogue (2.7.0) |

## PRD

## REFACTOR-REMOVE-BEACON-LAYER — remove the beacon map layer that no menu offered

**Status:** ✅ merged (PR #353) — decisions taken in the grill of 2026-12-01 (below).

No GitHub issue: formalizes the `dev/roadmap.md` entry "Balises — le calque de la carte n'est proposé par aucun menu", found while describing the settings (DOC-SETTING-DESCRIPTIONS, PR #352).

### Problem Statement

The beacon manager carries a "beacon map layer": a function that, for a player, draws every beacon of their coalition on the F10 map (circles, name, MGRS), and adds or removes beacons on it as they are dropped or destroyed. Five catalogue settings tune it (`beaconLayerEnabled`, `beaconIconRadius`, `beaconIconColor`, `beaconTextSize`, `beaconAutoRefreshLayer`), and it publishes a public event, `OnBeaconLayerToggled`.

- **Nothing reaches it**: no F10 entry calls it and it is not in the API reference; it came with the v2 rewrite and was never wired. CTLD v1 had no such layer.
- **It would leak information**: it draws for every coalition (`-1`), so the enemy would see a coalition's beacons on its own map. DCS cannot draw a shape for one player, only for a coalition or for all, so the "per-player layer" it was written as cannot exist anyway.
- **It duplicates "List Beacons"**, which already gives the coalition's beacons in text.
- Five settings and an event a mission maker can set or subscribe to, with no effect, mislead.

### Solution

The beacon map layer, its five settings and its event are removed. Beacons work as before: drop, remove the closest, list. A mission whose configuration still carries the removed settings loads as before (the engine ignores a key it no longer knows), and ctld-tools reports them as removed when it opens that configuration, as it does for any removed key.

### User Stories

1. As a mission maker, I want no setting that has no effect, so that I do not tune something that does nothing.
2. As a mission maker, I want my mission that still sets the removed settings to load as before, so that the removal breaks nothing.
3. As a mission maker, I want ctld-tools to tell me these settings were removed when I open an older configuration, so that I know why they disappear.
4. As a pilot, I want the beacon menu unchanged (drop, remove the closest, list), so that nothing I use moves.
5. As a coalition, I want my beacons never drawn on the enemy's map, so that no code path can reveal them.
6. As a mission script author, I want the event reference to list only events CTLD can publish, so that I do not subscribe to one that never comes.
7. As a CTLD developer, I want the dead layer code gone from the beacon manager, so that it is simpler to read and maintain.
8. As a CTLD developer, I want the catalogue version raised with its shape file, so that ctld-tools knows these keys were removed by CTLD, not by the mission maker.
9. As the project owner, I want the roadmap entry closed with a pointer to this lot, so that the roadmap stays current.

### Implementation Decisions

- **Engine**: the beacon manager loses the layer: the toggle function, its drawing and mark helpers, the per-player layer state, the adding and removing of a beacon on open layers when it is dropped or destroyed, and the `OnBeaconLayerToggled` event. Its two translated messages leave the dictionaries (marked stale by the dictionary sync). The beacon menu, the radio transmissions, the battery and the RECON layers are unchanged.
- **Catalogue**: the five settings (`beaconLayerEnabled`, `beaconIconRadius`, `beaconIconColor`, `beaconTextSize`, `beaconAutoRefreshLayer`) leave the catalogue and the ctld-tools schema; the catalogue version becomes 2.7.0 with its shape file (as `CLAUDE.md` requires), the defaults oracle and the ctld-tools version tests updated.
- **Older configurations**: unchanged behaviour — the engine ignores a key it no longer knows; ctld-tools' version-gap dialog lists the removed keys.
- **Documentation**: the settings table of the mission maker's guide (EN + FR), the developer pages of the beacon subsystem and of the events (EN + FR); the roadmap entry becomes a pointer to this lot.
- **CHANGELOG**: *Removed* — the beacon map layer, its five settings and its event.

### Testing Decisions

- **A good test** checks what a mission sees: no layer function or event left on the beacon manager, and a dropped or destroyed beacon draws or removes nothing on the F10 map; the rest of the beacon specs unchanged.
- **busted, tests first** (red while the layer exists), then the full suite in both file orders and luacheck; `CTLD.lua` rebuilt. Existing specs that exercise the layer are removed with it.
- **ctld-tools**: the catalogue shape test, the oracle, the version tests and the description guard; `ruff check` and `ruff format --check`.
- **No live test**: no menu reached the layer, and the beacon menu is unchanged.

### Out of Scope

- A coalition beacon map layer with a menu entry (option set aside in the grill; to be designed from scratch if a need appears).
- Any change to "List Beacons", to beacons themselves or to the RECON layers.

### Further Notes

- Lot ID `REFACTOR-REMOVE-BEACON-LAYER`, branch `feature/REFACTOR-REMOVE-BEACON-LAYER`.
- DCS draws shapes per coalition (`-1` all, `0` neutral, `1` red, `2` blue), never per player; `markToGroup` only places a text marker.

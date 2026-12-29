# CONTEXT — CTLD ubiquitous language

Canonical glossary of the CTLD domain. Keep terms consistent across code, tests and docs. New or
redefined terms are added here in the same move as the decision that introduces them (see
`docs/agents/domain.md`).

## Core concept

- **CTLD** — Combined Transport and Logistics Dispatcher: a DCS World mission script letting
  helicopter/transport crews move troops, vehicles and supply crates around the battlefield. This
  project is its modular OOP rewrite (targeting **v2.0.0**): source in `src/`, merged into the
  single deliverable `CTLD.lua`.
- **Legacy / `source`** — the original monolithic v1 `CTLD.lua` in `migration/source/`, kept as the
  immutable functional-parity reference.
- **Mission Maker (MM)** — the person who creates a DCS World mission using CTLD: configures zones,
  aircraft types, crate catalogues and troop templates. Historically hand-edited in
  `CTLD_userConfig.lua`; the target authoring surface is a validated YAML processed by
  [ctld-tools](#configuration--authoring), which generates the Lua. Target proficiency: comfortable
  with DCS ME triggers, not necessarily a Lua developer.

## Architecture terms

- **Class framework** — `src/core/class.lua`: minimal OOP (`class(base)` → `:new()` calling
  `init()`), inheritance via metatables.
- **Manager + Entity** — dominant pattern: an Entity class (single instance) plus a Manager
  singleton (`getInstance()` / `get()`) per domain (troops, crates, JTAC, zones…).
- **CoreManager** — the orchestrator: internal pub/sub of ~38 CTLD events, single bridge to DCS
  events, player tracking without MIST, init sequence (INIT-A/B/C).
- **`ctld.gs("param")`** — the only sanctioned config accessor.
- **`ctld.utils`** — in-house replacement for MIST (math/vectors/geometry, scheduler, logging).
- **Legacy API** — thin delegate wrappers (`src/legacy/legacy_api.lua`) keeping v1 missions working.

## Configuration & authoring

- **ctld-tools** — a standalone tool (a Python package) that edits, validates and injects the
  complete CTLD configuration YAML. Distributed to MMs as a **single console `.exe`** that is both
  the CLI (build/CI use it headlessly) and a **local web app**: a bare double-click boots a local
  server and opens the browser (no terminal, no command). It embeds the default-config reference and
  the datamined DCS type set to validate offline. The build/CI invoke the Python package directly.
  See ADR 0011 (supersedes the ADR 0009 ops/diff + TUI tooling model).
- **Config reference (`ctld-config`)** — the engine's default configuration, held as **YAML as the
  single source of truth** (sectioned MM-facing vs advanced), carrying a **version tag**. The build
  **embeds this YAML verbatim** into the deliverable as the `configDefault` string; the runtime
  parses it at load. No hand-edited Lua defaults block and no build-generated Lua defaults table.
- **User config (`user-config`)** — a **complete configuration snapshot** authored by the MM as
  YAML (version-tagged), not a diff: it fully replaces the default catalogue at load
  (`configUser or configDefault`). A **missing element means intentional removal**. Authored via
  ctld-tools and shipped as a YAML string in a mission-start trigger (run before CTLD).
  _Avoid_: describing it as a diff / list of operations — that was the retired ADR 0008/0009 model.
- **Parameters vs Data** — the two-part partition of the catalogue surfaced by ctld-tools as two
  screens. **Parameters** condition *how* CTLD behaves (distances, timers, toggles, feature flags —
  scalar/behavioural settings). **Data** are *what* CTLD operates on: the catalogue objects (crates,
  troop groups, aircraft capabilities, zones, AA systems). Within each, entries are grouped into
  functional families for navigation.
- **Dev build** — a `ctld-tools.exe` produced by CI from a `develop` merge rather than from a
  release tag, versioned `<ctld version>-<commit hash>` so a bug report names the exact build. Not a
  release: it has no documentation of its own and never carries the *Latest* badge.
- **Custom beacon sound** — an `.ogg` a MM supplies in place of a default beacon sound. It travels
  **in the mission**, under a reserved name (ADR 0012); the file name it had on the MM's disk is kept
  as a label only. _Avoid_: calling the reserved name a "renaming" — the MM's own file is untouched.
- **Mod type** — a DCS type name that is not part of the stock game and comes from a mod, declared as
  such in `modTypes` by the configuration or by a plugin. It is a type name, not the mod's identifier:
  one mod can provide several types, under identifiers that may differ from them.
- **Required mod** — a mod the mission lists as needed to play it. The Mission Editor works the list
  out from the objects placed in the mission, so an object created by a script never adds its mod, and
  a hand-added entry is lost at the next save.
- **Config version tag** — a version stamped on the `ctld-config` YAML and its schema. ctld-tools
  compares the version a `user-config` was authored against to the current catalogue; on mismatch it
  warns the MM and surfaces the diffs to review before re-injecting (re-migration is tool-driven; the
  runtime never merges — it is a straight `or` replacement). The tag is the **catalogue** version, independent
  of the CTLD release number: it changes only when the catalogue gains a key or a field, and it is written back
  at every save.
- **Config completion** — what ctld-tools does when it opens an existing `user-config`: it adds the entries the
  catalogue has and the configuration lacks, with the catalogue's default, and reports them. A missing scalar
  **parameter** is always added; a missing field of a list entry is added only when the config's version tag is
  older than the catalogue's and the entry's key is one the catalogue knows. A value already present is never
  changed. Distinct from the runtime, which never merges.

## Gameplay domain

- **Transport pilot recognition** — how CTLD decides a unit gets the CTLD F10 menu. Governed by the
  `addPlayerAircraftByType` flag: **by type** (default, flag `true`) — a player is a transport iff
  their aircraft type has a `capabilitiesByType` entry; **by name** (flag `false`) — only unit names
  listed in `transportPilotNames` get the menu. Independently of the flag, `transportPilotNames`
  **always** designates the AI-controlled transport units (auto pickup/dropoff via AIZ zones).
- **Troop** — an infantry group loaded/unloaded by a transport; state machine
  (loaded → deployed → field-loaded → extracted).
- **Dropped group** — a troop group, or a whole vehicle, once unloaded onto the map (on the ground, by
  fast-rope, by parachute, or spawned by a mission script): a DCS group CTLD keeps track of so it can
  be **extracted** or loaded again. Left to itself it acts on its own — it goes for the nearest enemy
  within `maximumSearchDistance`, and with none in range wanders within `maximumMoveDistance` of where
  it was dropped (CTLD v1 behaviour, restored in CTLD 2). A waypoint zone, or the troop template's mission order
  (below), orders it otherwise. Setting both distances to 0 leaves it where it was dropped.
- **Mission order (after landing)** — what a troop template's dropped group does on its own once on the ground,
  chosen per template (configuration key `dropOrder`; not "drop order", which reads as the order to jump):
  **zone, then enemy, then wander** (the default: the waypoint zone it lands in, else the nearest enemy, else a random
  walk), **nearest zone only** (the nearest waypoint zone of its side, wherever it lands), or **nearest enemy only**.
  With nothing that fits, the group stays where it was dropped.
- **Virtual troops parachute** — CTLD's own troop parachute: the group leaves the hold, nothing is
  visible during the descent, and the group appears on the ground at computed landing points once the
  descent time has run out. It is the fallback whenever the **animated troop parachute** cannot be used.
- **Animated troop parachute** — the troop parachute handed over to the ParaSimNative mod: each soldier
  really jumps and descends under his final unit name, and the group is recreated under its original
  identity where its soldiers landed. _Avoid_: "real parachute", "visual parachute".
- **Logical troop count** — the number of DCS units in a troop group that count toward transport
  capacity, zone stock and player-facing counts. Excludes cosmetic crew (`SVNT_*` mortar servants,
  spawned alongside a mortar unit but never counted as a troop). Distinct from the raw DCS unit
  count (`#group:getUnits()`), which includes those servants.
- **Immobile type** — a unit type that does not follow a route in DCS (today the `2B11 mortar` and the DCS
  `JTAC` type). When CTLD sends a dropped group on a march, such a unit is carried by its servant if it
  has one (**carried mortar**), or walks under a mobile stand-in that keeps its unit name, and gets its
  own type back when the group arrives or stops.
- **Carried mortar** — a mortar taken off the field while its group marches, as if its servant carried
  it: still counted in the **logical troop count** (and on an extraction), never taken for a death, and
  put back beside its servant (or, if the servant fell, beside a surviving unit) when the group arrives or
  stops. _Avoid_: "hidden mortar", "despawned mortar".
- **Crate** — a supply crate that can be spawned, slung, dropped by parachute, and **packed** /
  **unpacked** into a static or vehicle.
- **Crate section** — a named group of crates in the crate catalogue (Combat Vehicles, SAM short range,
  Drone…); each becomes one submenu of the pilot's Request Equipment menu. A section can be **hidden** from
  that menu while its crates stay valid everywhere else (unpacking, AA systems, scripts). _Avoid_:
  "category" (for the menu grouping), "vehicle section".
- **AA element** - one kind of unit of an AA system template (a launcher, a radar...), one DCS type. _Avoid_:
  "part", "component".
- **Crates per set** - how many crates of an element make one of it; 0 = delivered with the site, without a crate.
- **Crate set** - the crates that build a system once: each element's crates per set.
- **Pack / unpack** — the sanctioned verbs for crate assembly/disassembly. The old term
  **"repack" is banned**.
- **Abandoned aircraft** - a transport that no longer exists while CTLD held cargo for it: crashed,
  destroyed, or its slot left by the pilot. A crew member leaving an aircraft that still exists is not an
  abandonment.
- **Vehicle transport** — carrying a whole vehicle (spawn/load/unload/parachute/pack).
- **Virtual carry** — cargo (crate or whole vehicle) held by CTLD through its F10 menu: the DCS
  object is removed and CTLD simulates the weight; loading, unloading and parachuting all go through
  F10. _Avoid_: "menu load", "CTLD load".
- **Native carry** — cargo physically inside the aircraft through DCS's own cargo system: the DCS
  object stays alive, CTLD only observes the load and the unload, and the crew uses the DCS controls.
  A cargo item is in exactly one of the two modes (**virtual carry** or **native carry**) and is
  unloaded the way it was loaded. An item is in native carry exactly while it is on the aircraft's
  **on-board cargo list**. _Avoid_: "DCS-managed", "dynamic cargo" (the DCS feature name, not the
  CTLD concept).
- **On-board cargo list** — the list of cargo items that DCS itself reports as currently inside an
  aircraft. CTLD never infers "inside the aircraft" from positions: an item enters native carry when
  it appears on this list and leaves it when it disappears. Items on the list that CTLD does not
  track (for example cargo created by the loadmaster tablet) are ignored. _Avoid_: "hold box",
  "bounding box" (geometric tests, no longer used to decide what is on board).
- **Hand-over** — the step by which a crate loaded through the DCS cargo UI becomes **virtual carry**: DCS has released it and CTLD takes it
  over, which is what gives an aircraft type with no native parachute CTLD's drop and parachute actions. A crate DCS still holds is not
  handed over and stays in **native carry**, awaiting the hand-over. _Avoid_: "conversion", "migration".
- **Fit parachute** — the pilot's F10 action that asks for the hand-over of a crate DCS still holds; it needs the cargo-bay doors open
  and the aircraft on the ground.
- **Crate spawn clearance** — where the crates requested for (or produced by packing near) a
  native-cargo aircraft appear: a **sector** of the aircraft (rear, side or front) and a **distance** from
  its centre, equal to the real hull's radius at crate height over that sector plus a margin, so the crate
  is just clear of the hull and still within the DCS native loading range. Crates of one wave stand in a
  row, `crate size + 0.5 m` apart. An aircraft type that declares neither keeps the secure-distance rule.
  _Avoid_: "spawn offset", "spawn radius" (the secure distance is a different, box-based rule).
- **Slingload (virtual)** — CTLD's simulated sling-loading, independent of DCS native sling.
- **JTAC** — Joint Terminal Attack Controller: lases targets, may be drone-based (orbit), with
  target deconfliction and a laser pool.
- **Beacon** — radio beacon (VHF/UHF/FM) attached to a deployed asset.
- **Recon** — line-of-sight detection that renders persistent F10-map markers (FARP/FOB layers).
- **FOB / FARP** — Forward Operating Base / Forward Arming and Refuelling Point built via crates.
- **Scene** — a pre-defined multi-step build (FARP, FOB, minefield…) run by the SceneManager. A
  scene's source is **load-position-independent**: the same file works whether merged into `CTLD.lua`
  or loaded from a mission-start trigger after CTLD.
  - **Built-in scene** — a scene merged into the `CTLD.lua` deliverable (via `listToMerge.txt`).
  - **Plugin scene** — a scene distributed by the separate **CTLD_plugins** repo, built to a single
    loadable `.lua` and loaded by a mission-start trigger *after* CTLD. One plugin = one scene
    (plus its optional Lua deps). "Plugin" is a distribution vehicle, not a gameplay concept.
- **AA system** — multi-crate air-defence assembly (HAWK, NASAMS, KUB, BUK, Patriot, S-300).

## Zones

- **Auto-discovered zone** — a DCS trigger zone the CTLD **engine** finds and registers itself by
  parsing its Mission Editor name: **TRZ_** (troop zone), **LGZ_** (logistic zone), **WPZ_**
  (waypoint zone), and — since `FEAT-EXZ-AUTODISCOVERY` — **EXZ_** (extraction,
  `EXZ_<name>_<flag>_<smoke>`, ADR 0016). The prefix and the fields after it are the only wiring a
  Mission Maker needs — no config entry, and `EXZ_`'s own scripted `createExtractZone()` API still
  works identically alongside it (see `CTLD_zone.lua`).
  - **`TRZ_` beyond trigger zones** (`FEAT-TRZ-DYNAMIC-OBJECT-AUTODISCOVERY`) — the same
    `TRZ_<name>_<coalition>_<stock>_<flag>_<target>` name, unchanged, is also recognized on a
    **static, unit, or group** (a bunker, a convoy, a ship) instead of a trigger zone — discovered
    continuously (init scan + `S_EVENT_BIRTH` for anything appearing later), not just at startup.
    Reuses the exact resolution `createTroopZoneAtObject` already does for a scripted call
    (`_resolveTroopZoneObject`), just triggered by the naming convention instead of a script. `LGZ_`/
    `WPZ_`/`EXZ_` stay trigger-zone-only — this widening is `TRZ_`-specific, driven by a concrete
    troop-RV need, not a general "any zone kind can anchor to anything" rule.
- **Config-referenced zone** — a DCS trigger zone CTLD only knows about because an explicit config
  entry names it: **AIZ_** (AI-transport pickup/dropoff, `aiZones`). The **engine** never parses
  an `AIZ_`-prefixed name — see `dev/roadmap.md`, "AIZ_ — pourquoi une config explicite", for why
  its per-template/per-type stock tables don't fit a naming convention the way `EXZ_`'s two scalar
  fields did.
- **Tool-only naming convention** — a naming pattern **`ctld-tools`** (the authoring app)
  recognises to pre-fill or reconcile a config entry it writes, but the CTLD **engine** never
  parses at all — distinct from "auto-discovered" above, where the engine itself does the
  parsing. A zone named this way behaves, from the engine's point of view, exactly like any other
  zone with that same config entry; the pattern is purely a Mission-Maker typing shortcut inside
  the tool. First case: a partial `AIZ_<name>_<coalition>_<P|D>_<cargoType>[_<aaAxis>]` convention `ctld-tools`
  scans a `.miz` for to auto-populate/reconcile `aiZones` entries, leaving the per-template/
  per-type stock tables for the Mission Maker to fill in — deliberately kept out of the engine to
  avoid two sources of truth for the same zone (`dev/roadmap.md`, "`ctld-tools` — lire les zones
  du `.miz`...", Decision 1).
- **Anchored zone** — any CTLD zone whose position is resolved at runtime rather than snapshotted
  at init. Two anchor mechanisms exist: a **DCS Moving Zone** (trigger zone attached to a unit in
  the ME — position retrieved via `trigger.misc.getZone()` each evaluation) and a **linked unit**
  (legacy `logisticUnits` config — position retrieved via `unit:getPoint()` each evaluation).
  A zone without an anchor has a fixed position captured once at init.
- **Anchor** — the DCS object (unit, static, or Moving Zone) to which a CTLD zone is attached for
  dynamic position resolution. Destroying a **unit or static** anchor **removes the zone outright**
  (its name freed for reuse) — both a `linkedUnit`-anchored logistic zone and a `linkedUnit`/
  `_anchorUnitName`-anchored troop zone (ship, ground vehicle, a Mission-Editor Moving-Zone-anchored
  `TRZ_`, or one discovered on a static/unit/group per `FEAT-TRZ-DYNAMIC-OBJECT-AUTODISCOVERY`)
  behave the same way (**ADR 0021**). Detection differs by anchor kind, not by choice but because
  DCS offers no single uniform destruction signal: `S_EVENT_DEAD` (`CTLDZoneManager:onDead`) for a
  unit/group anchor, `CTLDStaticWatcher` polling `isExist()` for a static anchor (`S_EVENT_DEAD` is
  documented unreliable for statics — see `CTLD_core.lua`, `CTLD_crate.lua`). A zone with no live
  unit/static anchor (fixed position, or a Moving Zone's own `dcsName` trigger-zone reference with
  no linked unit) has nothing that can "die" this way.
- **Zone registry key** — the one identifier under which the zone manager files a troop or
  logistic zone, and the only value a lookup or an event consumer may use to designate that zone:
  the full DCS name for an auto-discovered zone, the unit or FOB name otherwise. A zone reports it
  itself (`registryKey()`). The **short name** (the field a naming convention parses out of the
  Mission Editor name, e.g. `log1` in `LGZ_log1_B`) is a display label only and never designates a
  zone. Event payloads that describe a zone carry its registry key as `name`.

## Naming conventions

- **Auto-discovered group** — a DCS **group or unit** (not a zone — see "Auto-discovered zone"
  above) the CTLD engine recognizes by a prefix or substring in its Mission Editor name, with no
  config entry required. Existing cases: the JTAC substring match (any name containing "jtac",
  case-insensitive — `CTLDCoreManager:_isJTACGroup`) and the `SVNT_` prefix marking a mortar's
  cosmetic servant unit (`_isServantUnitName`, excluded from logical troop counts). A candidate
  third case, `EXTR_<name>` for an extractable troop group, is proposed in `dev/roadmap.md` — not
  yet implemented.

## Testing terms

- **Integration test** — a test injecting Lua into a live DCS mission (the practice previously
  called "recette", a banned French term).
- **Test level** — the execution context of a test, L1 to L6:

  | Level | Folder | Who drives |
  |-------|--------|------------|
  | L1 | `tests/ci/unit/` | CI — busted, no DCS |
  | L2 | `tests/ci/functional/` | CI — busted, no DCS |
  | L3 | `tests/dcs/noPlayer/` | script only, no player slot |
  | L4 | `tests/dcs/pilotPassive/` | script drives, player parked in cockpit |
  | L5 | `tests/dcs/pilotActive/` | player executes F10 actions |
  | L6 | `tests/manual_test_sequences.md` | player + manual checklist, no runner |

- **Tier** — a scenario's automation level, declared `-- @tier: <value>` in each scenario file.
  Values:
  - `auto` — single injection returns an immediate verdict; fully headless.
  - `auto-check` — resolves automatically via timers / `waitFor` / re-injection within seconds;
    headless.
  - `auto-slow` — no human needed, but takes minutes (AI-heli flight or long timer chain);
    excluded from the headless sweep, run explicitly with `--tier auto-slow`.
  - `human` — requires a live pilot: `human (fly)` (must fly/land) or `human (menu)` (F10 click
    or visual judgment the code cannot verify). _Avoid_: `ia` (old name, banned).
  - `disabled` — quarantined: code and mission are correct but the scenario cannot reach a
    verdict due to an external blocker (DCS AI pathfinding, missing mod). Never run by default;
    reachable only via `--tier disabled`. See ADR 0006.
- **Headless sweep** — running all `auto` + `auto-check` scenarios via
  `run_scenarios.py --headless --reset-before-each`, player parked in a BLUE slot, no human
  input required. _Avoid_: `--no-ai` (old flag name, banned).
- **Runner** — the Python harness: `run_scenarios.py` (batch, headless/auto-slow) and
  `run_manual_scenario.py` (one `human`-tier scenario at a time, interactive).
  _Avoid_: `run_ia_scenario.py` (old name, banned).
- **dcs-bridge** — VEAF-dcs-bridge: the live Lua injection bridge (`exec_lua`), replacing Witchcraft.

# Changelog

All notable changes to DCS-CTLD Next are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).
Versioning follows [Semantic Versioning](https://semver.org/).

---

## [Unreleased]

### Fixed - script unloading

- `ctld.unloadTransport` and `ctld.unloadInProximityToEnemy` unload vehicles again, as in v1. `unloadTransport`
  takes an optional list of the vehicle types to unload.

### Fixed - script loading

- `ctld.loadTransport` loads vehicles again, and takes back the troops and vehicles standing nearby before creating
  any from a pickup zone, as in v1. It takes an optional list of vehicle types, and loads nothing in flight.
- `ctld.preLoadTransport` loads vehicles again (third argument `false`, or a list of vehicle types as second argument).
- A v1 script calling `ctld.addCallback` no longer stops on an error: a warning says that callbacks are not provided
  and to use the events instead.

### Fixed - v1 script functions

- `ctld.spawnGroupAtTrigger`, `ctld.spawnGroupAtPoint` and `ctld.preLoadTransport` give the number or composition
  asked for, as in v1, instead of the closest troop template (#452).
- `ctld.cratesInZone` counts the cargo placed in the Mission Editor again (#454).
- `ctld.preLoadTransport` without a number loads the aircraft's troop limit, as in v1.

### Fixed - minor defects of the first code review (#464)

- **Troops**: `nbLimitSpawnedTroops` counts the troops aboard too; custom groups keep `civ` and declared roles;
  `ctld.loadTransport` takes the first template enabled for the side (it loads no vehicle, unlike v1); `autoLase`
  waits for a late-activated group.
- **Crates, vehicles, scenes**: crate messages give the configured radius; the first smoke auto-resume toggle no
  longer turns it on; scene crates stay when the scene cannot start; *Parachute Crates* leaves the slung crate;
  a spawn DCS refuses is reported as such and takes no JTAC slot; a second Countryside FARP keeps the first one's
  flags; the *Mine Field* menu only shows for a transport with a field in range.
- **Zones, recon, beacons**: a waypoint zone no longer hides a pickup zone; `logisticUnitTypes` and
  `troopZoneShipTypes` also apply to objects appearing during the mission; an `EXZ_` zone with flag `nil` writes no
  flag; recon layer labels follow below the minimum altitude; a beacon frequency in use is never given again; a
  failed beacon leaves no group behind.
- **JTAC, players**: standby off no longer warns; the death of an infantry JTAC is announced; an AI transport
  logs each warning once per stay; the Fat Cow FARP status ignores the other side; a flight that released its
  Fat Cow gets no new one until another flight has taken it over, or it is gone.
- **Texts**: smoke, disembark, troop list and JTAC status messages are translated; French and Spanish wording.

### Fixed - FOB construction and pickup zone stock

- A second FOB could be built next to one still under construction: the minimum distance now counts it (#449).
- A FOB built from the menu was announced twice, the second time with the slot name; a parachuted one "by
  auto-unpack" (#450).
- A FOB whose aircraft was gone at the end of the construction had no radio beacon, and the refusal inside a logistic
  zone did not say why (#451).
- The stock flag declared as sixth field of a `troopZones` entry was never written, and no stock flag was set before
  the first load (#459). ctld-tools named that field "Map icon ID", and the coalition before it "Group size".

### Fixed - vehicle taken from a group

- Unloading (or parachuting, or losing with its aircraft) a whole vehicle taken from a group of several removed the
  rest of the group. That vehicle now leaves the group for good: same unit name, a new `CTLD_VEH_<n>` group name
  (#457). A JTAC registered on the original group stays with that group. The same holds for a vehicle carried by DCS
  cargo while another stays on the ground: it is re-created in a group of its own when it is released.
- Packing one vehicle of a JTAC group, or losing one with its aircraft, removed the JTAC of the whole group: it now
  stays while the group has a vehicle, and lases from the next one when the one it was lasing from is taken or lost.
  Only the last vehicle carried gives the JTAC back once on the ground. A JTAC whose last vehicle
  is lost with its aircraft is now announced ("JTAC ... KIA!") and publishes `OnJTACDead`, instead of vanishing.
- A vehicle carried by DCS cargo is now destroyed when its aircraft is destroyed or crashes, as a vehicle loaded
  from the F10 menu already was.

### Fixed - messages, spawn side and JTAC targets

- AA assembly failure messages showed "%2" and repeated the system name and the missing parts (#456).
- Mine field and FARP deployment and clearing messages were shown to both sides (#463).
- "No Radio Beacons" was shown to every player: it now goes to the group that asked, with the configured radius (#460).
- A slingload lost by flying too fast left its weight on the helicopter (#455).
- The script spawn functions given `coalition.side.RED` spawned for blue (#453).
- A JTAC lased aircraft in flight (#461), and kept lasing a target that had left its range (#462).

### Changed

- ctld-tools lists AA system templates in one place, yours first, then CTLD's, with a "Mission" tick and a favourite
  star. **Load my templates** and **Save my templates** replace the "My library" window. Your folder now holds your own
  templates only (#416).

### Changed

- The JTAC "Target Selection" entries show the enemy type alone, without the count, in the order the types were first
  seen: an entry no longer changes under the pilot's click (#409).

### Fixed - last defects found by the code review

- Two pilots' aircraft in one group shared a CTLD menu, whose commands acted on the other aircraft: each now has its
  own "CTLD - <unit name>" (#430).
- An AI delivery (vehicle, AA system or scene) is announced only when it is made; otherwise a message says why (unknown vehicle
  type, for which DCS would put a Leopard-2 in its place, or refused by DCS).
- A crew member leaving a multi-crew aircraft of a shared group no longer removes that aircraft's menu.
- A vehicle delivered by an AI transport carried its DCS type as unit name, could not be packed or loaded again, and
  did not act on its own: it is now a CTLD vehicle like the others (#403).
- The end of a march no longer loses the carried mortars when DCS refuses the rebuild: CTLD tries again (#406).
- A JTAC lasing kept its laser spots on a unit the march had replaced: it now lases again from the new one (#407).
- "Refresh Target List" rebuilds only the menu of the group that asked (#409).

### Fixed - small defects found by the code review

- "Deploy the Fat Cow FARP" left in the hold, without a word, the crates DCS still held when at least one CTLD crate
  was aboard: the pilot is now told how many stayed (#402).
- A troop group picked up in the field then parachuted lost its JTAC laser (#410).
- `hiddenCrateSections` could not hide the sections of scene crates (`Both`, `BLUE`, `RED`) and reported them as
  unknown (#413).
- A name that ctld-tools has to quote (apostrophe with `#`, `:`, double quote) was read differently by the mission,
  and an unquoted value ending with a quote lost it (#434).
- API reference of the AA assembly manager: how systems are defined, and what `spawnSystemAt` does with `point` and
  `axis` (#417).

### Fixed - light defects found by the code review

- A parachuted equipment or FOB crate refused because of where it landed said nothing to the pilot who dropped it
  (#404, #400).
- With the animated parachute, troops all killed on the way down were lost without a message (#405).
- `OnTroopZoneUpdated`: each entry of `zones` now says whether the zone is `active`; the `deactivated` reason is
  documented (#411).
- The documented reasons of `OnJTACLaseStop` did not exist (#401); the domain glossary and roadmap no longer describe
  the removed template task (#412).

### Fixed - AA defence axis off by the map's angle to true north

- The main defence axis announced for an AA system differed from the pilot's compass (about 6° on the Caucasus), and
  an AI drop-off zone's `aaAxis` laid the site out with the same error.

### Fixed - defects found by the code review, second batch

- A pickup zone declared in the v1 `troopZones` list counted its limit in soldiers: it counts groups again, as in v1
  (#426).
- A v1 pickup zone of limit `0` was unlimited: it starts empty and fills with the groups brought back, as in v1.
  A zone meant to be unlimited needs `-1`: a zone added in ctld-tools was left at `0`, and new ones now get `-1`.
- `changeRemainingGroups` did not update the zone's `_count` flag, and what it added above the initial limit was lost
  at the next return.
- A disabled AA system still offered its repair crate and the crates of the elements that need none (#415).
- A scene crate declared `side = "blue"` or `"red"` was offered to nobody (#414).
- A target chosen in the menu took over another JTAC's claim, and releasing it let a third JTAC lase the same target
  (#408).

## [2.4.0] — 2026-12-29

### Fixed - defects found by the code review (engine)

- A comment at the end of a configuration line was read as part of the value, so `false   # ...` switched the setting
  on (#419).
- Unloading troops inside an enemy pickup zone gave them to the enemy instead of deploying them (#427).
- "Extract from field" picked up the closest group, not the one chosen (#420).
- "Pack Equipt" offered enemy vehicles and turned them into your own crates (#425).
- A target lased by a JTAC that died or was carried was never lased again (#429).
- `isInFOBTroopZone` answered true anywhere on the map once a FOB stood (#418).
- A parachuted vehicle came back under another country, red ones possibly on the blue side (#424).
- A ground JTAC halted to lase never set off again (#428).
- Troops of a group CTLD did not build (Mission Editor or third-party group) could be picked up but never
  disembarked (#421).
- Crates of the other side could be listed, loaded, hooked and unpacked (#422).
- A parachuted AA system crate was unpacked on its own on landing: the system could never be assembled (#423).
- "Pack Equipt" offered enemy FARPs and turned them into your own crates.
- Troops extracted after losses were disembarked at full strength.
- Neutral FOB crates were counted by the Unpack menu, then refused when building the FOB.

### Fixed - defects found by the code review (ctld-tools)

- Installing CTLD into a mission could rewrite the `[n]` indices inside the mission maker's own DO SCRIPT code when
  renumbering the triggers (#431). A mission already altered this way has its compiled scripts rebuilt by saving it
  once in the Mission Editor.
- Reloading the page, or opening a second tab, replaced the unsaved configuration with the defaults; closing the page
  with unsaved changes now asks first (#432).
- Moving the AA template library into a folder that already held one replaced its templates. A folder can now be used
  as it is, and a move never replaces a file (#433). A folder that cannot be used is refused and not remembered.

### Fixed - ctld-tools: installing keeps a copy of the mission, an emptied number field no longer becomes 0

- Installing into a mission first copies it to `<name>.miz.bak`, and the result message says so.
- Clearing a number field keeps its previous value instead of writing 0.

### Changed - releases carry SHA-256 checksums

- `SHA256SUMS.txt` and `ctld-tools.exe.SHA256SUMS.txt` are attached to each release.

### Changed - ctld-tools: local app internals

- Internal updates to the local web app; no change in how it is used.

### Fixed - a crate parachuted by DCS is followed until it lands (#395)

- A crate dropped in flight through the DCS cargo system was declared landed after 120 s even while still in the air,
  so it was unpacked under its release point. It is now followed until it reaches the ground, or stops descending for 10 s.
- The log says how many crates were found when a parachuted recipe is incomplete.

### Fixed - cargo of an abandoned aircraft (#390)

- When an aircraft crashed or its pilot left the slot, its cargo was not treated consistently: vehicles stayed at the map
  origin, crates were declared landed, F10 cargo was inherited by the next pilot. Crates, vehicles and troops are now
  destroyed at once.
- New setting `keepCargoOnGroundAbandon` (default `false`, catalogue 2.10.0): when a slot is left on the ground, the
  cargo is put down where the aircraft was instead.

### Added

- ctld-tools: the AA template editor manages the crates of a template: crates per set for each element, the crate
  section, the "All crates" entry (also kept up to date for new, duplicated and imported templates), and the deletion
  of a template you created. These crates are read-only in the Crates editor.
- AA system templates (`aaSystemTemplates`, catalogue 2.9.0): every AA system is laid out from a template, ahead of
  the aircraft and turned by its heading, the main defence axis, for a pilot unpack and an AI delivery alike. The
  six shipped templates are laid out with radars near the centre and launchers around them; the S-300 keeps the
  CTLD 2 ring.
- Extra crate sets (`AASystemCrateStacking`): per template or element, "Reinforce the sector", "Cover the opposite
  sector" or "Stagger in depth"; drawn units never move, extra units keep `minSpacing`.
- Per-template `active` flag: an inactive AA system is gone from the mission (no crate, no unpack, no AI delivery).
- Per-template `clearance` between the aircraft and the site.
- ctld-tools: AA template editor (top view, coverage cones, free placement, Propose a layout, Place on the ring,
  new and duplicated templates with their own crates, elements added from a DCS type picker with roles and coverage
  angles from the datamine), and a personal template library with a default set for new configurations.
- ctld-tools refuses to save two crates sharing a weight; CTLD logs a warning at start.
- AI drop-off zones take an optional `aaAxis` (magnetic degrees): an AA system an AI delivers there faces that axis
  instead of the transport's heading. ctld-tools: the field in the AI zones editor, and a fifth field of the AIZ_
  naming convention on a drop-off zone (`AIZ_front_B_D_G_270`).
- The deployment message gives the main defence axis in magnetic degrees (map north when DCS gives no declination).

### Changed

- AA systems no longer ignore the aircraft heading (#391).
- `OnAASystemDeployed` of an AI delivery gives the site centre in `position`, like a pilot unpack (was the landing
  point). ctld-tools refuses two elements of the same DCS type in one AA template.
- With extra crate sets, an AA unpack destroys only the crates of the sets it builds: a crate left over from an
  incomplete set of an element needing several crates stays on the ground (CTLD 2 destroyed it).

### Removed

- `aaLaunchers`: the number of launchers now comes from each template; an older configuration is converted when it
  is opened in ctld-tools or loaded by CTLD.

## [2.3.0] — 2026-12-23

### Fixed — "Parachute All" below the minimum altitude froze the mission (FIX-PARACHUTE-ALL-LOOP, #385)

- Reported in issue #385: with two or more troop groups aboard, "Parachute All" pressed below `parachuteMinAltitudeTroops` tried the drop again and again. The mission's Lua never returned, so the mission stopped and the server stopped responding, whatever the parachute (ParaSimNative, virtual drop, none). It now stops at the first group that cannot leave the hold: the pilot sees the altitude message once, every group stays aboard, and the drop can be pressed again after climbing.

### Added — hide crate sections from the Request Equipment menu (FEAT-CRATE-SECTION-VISIBILITY, #380)

- Requested in issue #380: a single-player mission offering one or two vehicles still showed every crate section (SAM short, mid and long range, Drone…) in the pilots' Request Equipment menu. The new catalogue setting `hiddenCrateSections` (catalogue 2.8.0, empty by default) lists the sections left out of that menu. The crates of a hidden section stay valid everywhere else: unpacking, AA systems, scripts, preloaded crates. The Request JTAC Equipment menu is unchanged. A name that matches no section is ignored, with one line in `dcs.log`.
- ctld-tools: each section of the crate catalogue editor has a **Hide on F10 menu** box, which writes that list (it is not offered as a list to type, so it cannot name a section that does not exist), and a red cross that removes every crate of the section after one confirmation; the section stays, empty, with its add-crate button.
- ctld-tools: an arrow on the title of every Mission data panel and every crate section folds it to its title line. The browser remembers what is folded; nothing is folded at first, and folding never changes the configuration.

### Changed — a crate section with nothing to request is no longer shown (FEAT-CRATE-SECTION-VISIBILITY)

- The Request Equipment menu used to show every section of the crate catalogue, even one that offered the pilot nothing: an empty section, one holding only the other coalition's crates, or one holding only JTAC crates while JTAC drops are off (`JTAC_dropEnabled`). Those empty submenus are gone.

### Changed — ctld-tools offers only aircraft when adding an aircraft type, and knows DCS 2.9.33's types (FEAT-CRATE-SECTION-VISIBILITY)

- The "add an aircraft type" list offered every DCS type: vehicles, ships, statics… It now offers planes and helicopters only. Every other DCS-type field (crate unit, whole vehicles an aircraft carries, AI zone stocks…) keeps the full list, and validation still knows every type. A mod aircraft is still typed by hand, once declared as a mod type.
- The DCS type data comes from a newer datamine (DCS 2.9.33.31054, was 2.9.26.23111): 32 more types, such as the F-100D, the F-104G and new `CHAP_` vehicles; none removed and none moved to another category.

### Fixed — the README's donation link (FEAT-CRATE-SECTION-VISIBILITY, #380)

- Reported in issue #380: the README's "Buy me a coffee" link (`coff.ee/veaf_zip`) answered with a server error. It now points to `buymeacoffee.com/veaf_zip`.

### Added — each troop template chooses what its dropped group does (FEAT-TROOP-DROP-ORDER)

- A troop template (`loadableGroups` entry) takes a `dropOrder`: `zoneThenEnemyThenWander` (the default, today's behaviour: the waypoint zone it lands in, else the nearest enemy within `maximumSearchDistance`, else a random walk within `maximumMoveDistance`), `zoneOnly` (the nearest waypoint zone of its side, wherever it lands) or `enemyOnly` (the nearest enemy within `maximumSearchDistance`). With nothing that fits, the group stays where it was dropped. A template without it behaves as before.
- It applies however the group reaches the ground: unloaded, fast-roped, parachuted (virtual or with ParaSimNative), dropped by an AI transport, spawned by a script, and after an extraction the group keeps its template's order. ctld-tools reports an unknown value; CTLD warns once and applies the default.
- ctld-tools shows it in the troop groups table as a **Mission order after landing** column: the list shows readable labels (English and French), each value and the selected one carry a tooltip saying what the group does and what happens when nothing fits, and the column heading sums the three up. A template without it shows the default.

### Fixed — the waypoint zones page mentions parachuted troops (FEAT-TROOP-DROP-ORDER)

- The mission-maker zones page (English and French) said waypoint zones act on troops unloaded on the ground or fast-roped. They act on every drop: parachuted troops (virtual or animated), AI transports and scripted spawns too. The page now says so, which point is checked on each kind of drop (for a parachuted group, where its first soldier lands), the sequence a dropped group follows by default with its settings and fallbacks, and how a template's mission order changes it.

### Changed — the hidden template task is replaced by the mission order (FEAT-TROOP-DROP-ORDER)

- The template task `specificParams.task`, which no setting, tool or page exposed, is gone. CTLD still reads it, and its names in `dropOrder`, as aliases: `gotoNearestWPZ` = `zoneOnly`, `AttackNearestEnemyOnLos` = `enemyOnly`. `AttackNearestEnemyOnLos` no longer needs a line of sight and now targets enemy ground groups only, as the default order does.

## [2.2.2] — 2026-12-15

### Fixed — a troop zone that appears, goes or changes sides refreshes the grounded players' troop menu (FIX-TROOP-ZONE-UPDATED-EVENT)

- Reported from VMCT: the pilot who built a FOB and stayed landed in it got no « Load from » entry for it until they took off and landed again, and a helicopter on the ground at an airfield whose troop zone a mission moved to the other side kept the old menu.
- `registerFOBAsTroopZone`, `unregisterTroopZone` and `setTroopZoneActive` now publish `OnTroopZoneUpdated`, as their logistic counterparts publish `OnLogisticZoneUpdated`; the troop menu of every grounded player is rebuilt from the zones as they stand. A FARP's troop zone gets the same refresh.

### Changed — parachuted troops are named like landed troops (FIX-PARACHUTE-TROOP-NAMES, #363)

- Reported in issue #363: troops dropped by parachute were named after their raw template name (`2x - Standard Groups-<id>`, units `2x - Standard Groups-<id>-<n>`), while the same troops unloaded on the ground are named `TroopGrp_<sanitised template>-<id>` with units `<ROLE>-<id>`. A tool that recognises CTLD troops by name, such as a server's stats collector, missed the parachuted ones.
- Both troop parachutes, virtual and animated (ParaSimNative), now give the landed names: the group `TroopGrp_<sanitised template>-<id>`, each unit `<ROLE>-<id>` (`INF`, `MG`, `JTAC`, `MORTAR`, `SVNT`…). A script or tool that matched the old parachute names must be adapted.

### Fixed — the objects of a scene face the way their layout says (FIX-SCENE-NORTH-CORRECTION, #369)

- Reported in issue #369: the north correction called `math.atan` with two arguments, which DCS's Lua 5.1 ignores, so it returned up to about 90° instead of a few degrees, and every scene subtracted it from the heading of each object it placed. The tents, crates and other objects of a FARP, a FOB, a countryside FARP, FARP Alpha, a mine field and a Fat Cow's dressing were turned by up to about 90°, by an amount that changed with the map and the place. Their positions were right.
- The correction now uses `math.atan2`, and scenes no longer apply it: the scene's reference heading is already in the map's frame, the frame DCS places objects in, so each object faces the reference heading plus its step's heading. No layout changed.

### Added — ctld-tools warns when a mission does not require a mod it uses (FEAT-CTLD-TOOLS-MOD-REQUIREMENT)

- The Mission Editor lists a mod as required only when one of its objects is placed in the mission, so a mod object created by a script was invisible to players without the mod, with nothing to warn the Mission Maker. ctld-tools now warns about each mod type the configuration uses (declared in `modTypes`), and each script the mission loads that declares `modTypes`, when the mission neither places such an object nor lists the mod; it says to place one in the Mission Editor.
- The warning shows in the validation panel when a mission is known, and under the result of an install. It never blocks, and `requiredModules` is never written. The web app validates again when a mission is chosen and when its window gets the focus back.

### Changed — every link to the animated parachute's mod leads to its own page (DOC-PARASIM-HOME)

- ParaSimNative now lives in the maintainer's workshop and is published in the showcase. The README, the pilot, mission-maker and developer pages (English and French) and the description of `parachuteDescentRateTroops` send a reader to the mod's page there, with its installation steps and its latest download, instead of the old ParaSim repository's releases.
- A test keeps the old address out of the README, the documentation and the settings' descriptions.

---

## [2.2.1] — 2026-12-08

### Fixed — an enemy soldier near a Fat Cow's FARP no longer stops its ground crew (FIX-FATCOW-FARP-NO-SERVICE)

- Reported on the VEAF Campagne server (2026-12-06): a helicopter on a Fat Cow's FARP got no answer from the ground crew. Measured in VMCT on the campaign mission: one enemy ground unit within 1.5 km — a CSAR ejected pilot, invisible and immortal, is enough — makes DCS turn the FARP contested, and a contested FARP's crew does not answer. The FARP's automatic capture is now turned off at every deployment (`Airbase:autoCapture(false)`), so it keeps its side and serves; measured in game with an enemy pilot 600 m away.
- The deployment log line gives the FARP's coalition.

### Fixed — `Request 9-Line` does something, and the JTAC's frequency is back (FIX-JTAC-9LINE)

- `Request 9-Line` only wrote a line in the log. It now shows a sheet to the requesting group only: the JTAC's radio frequency, the target type (flagged when selected), the laser code and the target position; with no target it says the JTAC is searching, in standby that the laser is off, and a dead JTAC gets a short message.
- The sheet is also read on the JTAC's radio through SRS (STTS), without coordinates. `ctld.utils.speakCoalition` does the voice alone; `notifyCoalition` uses it, and an STTS error is now logged instead of raised. The voice can only be heard on a server that runs SRS: if it stays silent there, check the SRS configuration of the server.
- `JTAC Status` shows each JTAC's frequency again, as v1 did (FR, ES, KO translated).

### Fixed — a JTAC's target can be chosen from the F10 menu again (FIX-JTAC-TARGET-SELECTION)

- Reported from VMCT: the JTAC drone bought in the campaign shop "could not be controlled like a CTLD JTAC". The drone is an ordinary CTLD JTAC; what was missing is v1's target selection, which no JTAC of v2 had: the field existed but no menu set it, so a JTAC lased whatever its automatic rules picked.
- Each JTAC's submenu gets **Target Selection**: `Reset TGT Selection`, `Refresh Target List`, and one entry per enemy type the JTAC sees, with its count. A click selects the first visible unit of that type. The JTAC lases it as soon as it sees it (claimed by another JTAC or not); out of sight, it works on its automatic choice and switches when it sees the unit again; once the unit is destroyed it goes back to automatic. The list is rebuilt when the JTAC starts or loses a lase (FR, ES, KO translated).

---

## [2.2.0] — 2026-12-06

### Added — ctld-tools checks every DCS type a mission's configuration names (REFACTOR-REMOVE-ASSET-CHECK-COMPANION)

- Validation already rejected an unknown DCS type in a crate's `unit`, `logisticUnitTypes` and `troopZoneShipTypes`. It now also rejects one in a troop template's custom unit types (`loadableGroups[].componentTypes`), an AI zone's `vehicleTypes`, and an aircraft's `loadableVehiclesRED` / `loadableVehiclesBLUE`, naming the setting and the entry; a type declared in `modTypes` stays accepted.
- A key of an AI zone's `vehicleStock` that is neither a known type nor an AA system of the catalogue gets a warning that does not block the install: it may be the name of a scene, which ctld-tools cannot know.

### Removed — the dev-time asset-check companion (REFACTOR-REMOVE-ASSET-CHECK-COMPANION)

- `CTLD_asset_check.lua`, the optional script a mission maker loaded during development to check the configured DCS types inside DCS, is no longer built nor attached to releases: ctld-tools now makes the same check before DCS starts (above). If a mission still loads it, remove that trigger; `modTypes` keeps declaring mod types. Older releases keep their file. ADR 0007 gains an addendum.

### Removed — the beacon map layer, its five settings and its event (REFACTOR-REMOVE-BEACON-LAYER)

- The beacon manager carried a map layer drawing every beacon on the F10 map, reachable from no menu (CTLD v1 had none), duplicating "List Beacons", and drawing for every coalition — the enemy would have seen a coalition's beacons. It is removed, with its event `OnBeaconLayerToggled` and its two messages. Drop, remove and list beacons are unchanged.
- Its five settings leave the catalogue (2.7.0): `beaconLayerEnabled`, `beaconIconRadius`, `beaconIconColor`, `beaconTextSize`, `beaconAutoRefreshLayer`. A mission whose configuration still sets them loads as before (CTLD ignores them), and ctld-tools lists them as removed when it opens that configuration.

### Added — every setting is described in ctld-tools and in the mission maker's guide (DOC-SETTING-DESCRIPTIONS)

- 31 settings showed only their label in ctld-tools: 21 simple ones (JTAC timings and menus, beacon refresh and map layer, hover pickup, smoke auto-resume and refresh, crate spacing, logistic zone radius, unload circle, ground test, on-screen log) and 10 lists (aircraft capabilities, crate catalogue and crate models, troop templates, extractable groups, logistic units, vehicle weights, transport pilot names, legacy troop and waypoint zones). Each now has a description in English and French, written from the code that reads it, and the settings table of the mission maker's guide lists them.
- The beacon map layer settings (`beaconLayerEnabled`, `beaconIconRadius`, `beaconTextSize`, `beaconAutoRefreshLayer`) are described as they are: no F10 entry turns the layer on today, only a script call to `CTLDBeaconManager:toggleLayer`.

### Fixed — a FARP still being laid out is no longer packed (FIX-FARP-PACK-DURING-LAYOUT)

- A Countryside FARP takes about thirty seconds to lay itself out, and was offered in **Pack Equipt** from its first second. A redeployed FARP gets its warehouse stock back only at the last step of its layout, so a pack a few seconds after the deployment gave crates carrying an empty warehouse, with "FARP packed successfully!": its fuel and weapons were lost at the next deployment.
  The pack is now refused while the FARP is being laid out, with the time left: "The FARP is still being laid out: try again in N s." (FR, ES, KO translated). The FARP goes on laying out, and the pack works as before once it is complete. A scene that stopped by itself stays packable; the Fat Cow's own FARP is unchanged.

### Added — ctld-tools checks how the mission loads CTLD before installing (FEAT-CTLD-TOOLS-ENGINE-LOADER-CHECK)

- After you pick the mission, and before anything is written, ctld-tools looks for triggers of the mission that already load a CTLD engine themselves: a DO SCRIPT that mentions `CTLD.lua`, or a DO SCRIPT FILE that includes a file named `CTLD.lua` (its own triggers excepted). With "Configuration only" unticked and such a trigger found, a full install would load the engine twice: a window names the triggers and offers "Configuration only" (the default), "Install anyway" or "Cancel". Nothing is written before your answer, and the box then shows the mode that was written.
- The reverse mistake is caught too: with "Configuration only" ticked and no such trigger, CTLD would not start in that mission; the window offers "Full install" (the default), "Configuration only anyway" or "Cancel". The ctld-tools page of the mission maker's guide now explains the mode and both warnings.

### Added — the skill of CTLD's troops is a setting (FEAT-TROOP-SKILL)

- `troopSkill` (catalogue 2.6.0) sets the AI skill of every troop unit CTLD spawns — unloaded from a helicopter or a vehicle, fast-roped, parachuted (virtual or animated, handed per soldier to ParaSimNative), redeployed after an extraction, or spawned by a script: `Average`, `Good`, `High`, `Excellent`, or `Random` (DCS draws a level for each soldier). ctld-tools offers it among the troop settings; a configuration written before it gets the default. Vehicles, AA systems, JTAC drones and the Fat Cow keep their own levels.
- `CTLDTroopManager.getInstance():setTroopSkill(skill)` changes it during the mission for the troop groups that appear after the call; it returns `true` with an INFO line, or `false` with a WARN line for an unknown value (nothing changed). It lasts until the mission restarts.
- A troop group keeps the skill it was given for its whole life: the march rebuild (ADR 0031) recreates its units with it instead of a fixed `High`, and a group extracted and dropped again keeps it.

### Changed — CTLD's troops are Excellent by default, as in CTLD v1 (FEAT-TROOP-SKILL)

- Troops spawned through the object registry were `High`; parachuted troops got no skill at all, so DCS drew a random level for each soldier. With the default `troopSkill`, all of them are now `Excellent`, the level CTLD v1 gave its troops.

### Added — a dropped group marches with its mortar and its JTAC (FEAT-IMMOBILE-TYPES-MARCH, ADR 0031)

- A `2B11 mortar` cannot move in DCS, and a unit of the DCS `JTAC` type does not follow a route either: a dropped group sent on a march left them behind (seen in game on 2026-11-30, a mortar left alone on Batumi's runway).
  During a march CTLD orders (the dropped-group order, a waypoint zone, a template task), the mortar is now carried by its servant: it leaves the field when the group sets off, still counts as a troop (an extraction on the way takes it aboard), and comes back beside its servant — or another soldier if the servant fell — where the group arrives (within 50 m of its destination) or stops (60 s without moving: a fight, a JTAC lasing, an obstacle). A JTAC of the DCS `JTAC` type walks as a rifleman under the same unit name and gets its type back at the end of the march; its laser keeps working.
- A route given by another script still leaves the mortar behind, and a group stopped by a fight does not resume its march (both in the mission maker's guide).

### Fixed — a crate in DCS-native carry is never lost in silence (FIX-NATIVE-GROUND-UNLOAD-LOST, #332)

- On the VMCT server, crates loaded into a C-130J-30 through the loadmaster tablet and unloaded on the ground stayed loaded in CTLD and could not be unpacked: 28 of 32 crates over two days never produced another log line, and on a crash only some got the "transport lost" line. CTLD only looked at a native crate whose DCS object it held still existed.
  Now, when its aircraft is gone (destroyed, crashed, or its pilot left the slot), every crate it held goes back to the ground where its object lies, or leaves CTLD's tracking when no object of its name exists, always with a log line. When a crate has left the aircraft's on-board list but the object CTLD held is gone, CTLD looks for an object of the crate's name (DCS may re-create it): found, the crate is unloaded as usual and offered in Unpack; not found, it stays loaded and one warning names it after 10 s.
- Measured in single player on a C-130J-30 (15 crates, a flight, a ground unload through the tablet, a slot exit): everything was followed, so the server case is not reproduced; these lines will show its cause there. The crates catalogue's native cargo table now says what is verified for a ground unload.

### Fixed — a JTAC stopped by script then started again lases again (FIX-JTAC-STOP-AUTOLASE, #333)

- VMCT spawns a JTAC from a map marker by stopping, then starting, a JTAC named after its laser code (`JTAC 1 6 8 8`). The stop only put the JTAC in standby and kept it registered, so the start returned it unchanged and it never lased again: about two hours without that JTAC on the VMCT server (2026-11-23), while the player read "JTAC spawned, lasing on 1688".
  `CTLDJTACManager:stopAutoLase` (and the v1 `ctld.JTACAutoLaseStop`) now deregisters the JTAC, as documented and as in v1: laser off, target claims released, a non-imposed code back in the pool, the JTAC gone from the menus, no JTAC death event. A following `autoLase` registers it afresh with its code and radio.
- A JTAC now runs a single auto-lase loop whatever the stops and starts: a loop stops as soon as its JTAC is no longer the one registered under its name.
- The developer API reference said `resumeJTAC` leaves standby; it resumes a JTAC after its vehicle was unloaded, and only the F10 "Standby Mode" toggle leaves standby.

### Added — the animated troop parachute, through the ParaSimNative mod (FEAT-PARASIM-PARADROP, ADR 0030)

- When a pilot parachutes troops and the [ParaSimNative mod](https://github.com/FullGas1/ParaSim/releases) (0.3.0 or later) is installed on the server, the soldiers really jump from the aircraft and descend under canopy, already under their final unit names, and the group is recreated under its own name where they landed, with its real unit types and the mortar's servant beside its mortar. CTLD then does on the ground what it did before: the dropped group is registered, the JTAC lases, the group gets its order (ADR 0029) and `OnTroopsParachuteLanded` is published, with the real landing points. The announced descent time uses the mod's descent rate.
- Without the mod, with an older version, or when it is not ready, the virtual troops parachute runs exactly as before, and one log line per mission says why. A soldier who could not jump (the aircraft was destroyed) is lost; when no soldier reaches the ground, the pilot reads "Parachute drop failed: troops lost.".

---

## [2.1.1] — 2026-11-24

### Fixed — an AI Fat Cow no longer hovers until it runs dry (FIX-FAT-COW-STRANDED)

- Campagne server, 2026-11-22: an AI cow packed its FARP on an F10 order, then flew on for 5 h 20 min until it ran out of fuel and vanished, and the log had no line in between. Three changes:
  **Bingo fuel**: an AI cow in the air with less than 25 % of its internal fuel (`Unit.getFuel`) goes home whatever it was told (holding, following or released; one that is landing lands), and its flight reads "The Fat Cow is low on fuel and returns home." (new text, four dictionaries). Logged as a `WARN` with the fuel fraction. The pilot guide says so, in English and French.
  **Orphan check in the loop**: a cow whose flight is gone was sent home by a single check 2 s after the event, a race against DCS removing the client unit. The 10 s loop now runs the same check, so the cow goes home even when the one-shot ran too early.
  **A readable log**: every F10 order given to an AI cow (Land here, Take off, Hold here, Join us, RTB, Release, Take over: cow, order, requesting unit) and every change of its phase writes one `INFO` line, none per loop tick.

---

## [2.1.0] — 2026-11-23

### Fixed — five defects found by the VMCT review of `develop` (FIX-VMCT-REVIEW-FINDINGS, issues #322 to #326)

- **Parachuted troops keep their template** (#322): every parachuted group landed as "Soldier AK", blue or red, whatever its roles (a Mortar Squad landed as riflemen), because the drop read a unit field the troop templates do not have. The drop now builds the group from the template's own units, with the types of the group's coalition and its `componentTypes`, as the same group unloaded on the ground: same types, same order, mortar servants included. A group re-embarked from the field after losses lands its first surviving-count slots of the template, not the survivors' own types. A servant and a JTAC carry the `SVNT` / `JTAC` name prefix of the landed ones, so a field pickup does not count the servants as troops and still recognises the JTAC; a JTAC behind a mortar still lases. "Soldier AK" remains only as a logged fallback for an unknown template.
- **Inactive zones stay inactive** (#323): a `troopZones` or `wpZones` entry marked `"no"` was active from the start of the mission, because the zone's constructor turned `active = false` into `true`. It now loads inactive, as in v1, until `ctld.activatePickupZone` / `ctld.activateWaypointZone` (or `CTLDZoneManager:setTroopZoneActive`) opens it. As in v1, only `yes` (or `1`) in the active field opens a zone at load: any other value, a hand-written `true` included, now loads it inactive. The logistic zone's constructor had the same expression (no caller passed `false` yet) and is fixed too.
- **Repair crates can be requested from the menu** (#324): the six "… Repair" crates (HAWK, NASAMS, BUK, KUB, Patriot, S-300) answered "Request failed: the equipment could not be brought out.", so a SAM could not be repaired with a crate from **Request Equipment**. A single crate was looked up by its unit type, which a repair crate does not have; every single crate is now looked up by its weight, as the crate sets already were. The other single crates of the default catalogue resolve to the same entry as before.
- **Each AA group gets a unique name** (#325): an AA system's group was named `<type>_CTLD_AA_<second>`, so two systems of the same type spawned in the same second (two pilots, or two AI deliveries) shared it, and DCS silently replaced the first one with the second. The group name now carries the same uid as its unit names: `<type>_CTLD_AA_<id>`.
- **Coalition messages name the player** (#326): "%1 started building a FOB" and the AA "successfully deployed / rearmed / repaired a full %2" messages showed the unit name of the slot (`UH-1H-Slot-7`). They now show the player's name, or the aircraft type for an AI unit (or an empty player name), with the rule of v1's `ctld.getPlayerNameOrType`, implemented as `ctld.utils.getPlayerNameOrType` (v1's global is not provided). The event payloads are unchanged: `OnFOBDeployed.player` is still the unit name.

### Added — the events link a crate and the group it became (FEAT-VMCT-V1-PARITY, issue #328)

- CTLD v1's callbacks gave both the crate and the spawned group for every unpack, rearm and repair. In CTLD 2, `OnCrateUnpacked` gave the crate without the group, and the AA system events the group without the crates, so a layer had to rebuild the link by proximity, and two simultaneous unpacks could be crossed (reported by VMCT).
  `OnCrateUnpacked` now carries `groupName`, the DCS group the unpack created (a vehicle, a JTAC; one event per consumed crate, all with the same group; absent for a scene). `OnAASystemDeployed`, `OnAASystemRearmed` and `OnAASystemRepaired` carry `crateNames`, the list of the crates consumed; an AA system delivered by an AI has no crate and no `crateNames`. Nothing is renamed or removed. The event reference (English and French) describes both fields.

### Changed — the units of a gesture can be driven again, behind `spawnedUnitsPlayerCanDrive` (FEAT-VMCT-V1-PARITY, issue #327)

- CTLD v1 created the units of a player gesture with `playerCanDrive = true`, so a Combined Arms player or a game master could take control of what the helicopters delivered. CTLD 2 created them non-drivable, with no setting to bring it back (reported by VMCT, which wrapped `ctld.utils.spawnAs` to restore it).
  The new setting `spawnedUnitsPlayerCanDrive` (default `true`, the v1 behaviour) is read by every ground spawn of a gesture: troops dropped from a template (JTAC team included) or by parachute, the vehicle spawned for a transport and unloaded from it, a vehicle landed by parachute or delivered by an AI transport, the unpacked crate and the AA system (assembled, rearmed, repaired or delivered by an AI). `false` creates them non-drivable, as CTLD 2.0.0 did. The support trucks and guards of a FARP scene keep their own `playerCanDrive = false`: a template that sets the field keeps it over the setting. The radio beacon stays drivable.
  The catalogue is now 2.5.0 (shape and oracle recorded); a configuration written for 2.4.0 gets `true`. ctld-tools and the mission maker's settings table (English and French) describe the setting.

### Fixed — the Fat Cow no longer takes a landed CH-47 for an airborne one (FIX-FAT-COW-GROUND-TEST, issue #295)

- DCS's own `inAir()` can answer "in the air" for a high-chassis helicopter such as the CH-47, the cow of the whole feature, while it is landed and at rest. CTLD has `ctld.utils.inAir` for exactly that case, and the rest of the code uses it; the Fat Cow called the raw `inAir()` at three places. A landed cow was therefore refused by the FARP deployment as "airborne" (an AI cow's FARP never opened, and a piloted cow's pilot, on the ground with his crates in the hold, read "The Fat Cow FARP could not be deployed."), the "The Fat Cow is already on the ground." guard of **Land here** never fired, and **Release the Fat Cow** gave a landed cow an orbit task, so it lifted off from its open FARP and left it behind.
  The three places now ask the shared helper. A cow really in the air is treated as before: refused by the deployment as airborne, sent to land by **Land here**, orbiting where it stands when released. The two raw calls of the mine field scene are untouched. DCS's behaviour for the CH-47 was not re-measured: the shared helper's own documentation is the premise.

### Fixed — an AI cow that cannot open its FARP says so (FIX-FAT-COW-DEPLOY-REFUSALS, issue #296)

- When an AI cow lands, a timer waits for `fatCowDeployDelay` and then asks it to open its FARP. The answer can be a refusal with a reason (empty, in the air, its scene did not start, already deployed, no such cow), and the timer threw it away: neither the flight nor the log heard of it. The piloted cow's own path already told its pilot. The simplest way to meet it needs no DCS failure: a flight empties its cow, orders **Take off** (the cow folds its FARP and stays, empty, as a player flight's cow does nothing on its own), then **Land here**; it reads "FARP open 60 s after touchdown" and waits for a FARP that never comes.
  The timer now reads the answer. An empty cow tells the flight so ("The Fat Cow is empty: send it home with RTB."); a cow that cannot be deployed for any other reason says "The Fat Cow FARP could not be deployed."; a FARP that could not be added is still told once, by the scene. Each refusal is also logged as a warning with the cow's name and the reason, and a cow already deployed when its delay ran out as an information line. Nothing else changes: **Land here** still lands an empty cow, and an empty cow is not sent home on its own. The pilot guide (English and French) says that a cow with nothing left opens no FARP.

### Fixed — an empty `fatCowAIType` removes only "Request a Fat Cow" (FIX-FAT-COW-EMPTY-AI-TYPE, issue #297)

- The guide, the schema and the editor say that an empty `fatCowAIType` removes the **Request a Fat Cow** command. The code returned before the Fat Cow submenu was even created, so the whole branch disappeared for the helicopter pilots a cow serves (Apache, Ka-50, Mi-24P): Land here, Take off, Hold here, Join us, Fat Cow status, RTB, Release the Fat Cow, Take over a Fat Cow, and **FARP status**, which needs no AI cow at all. An empty type is the documented way to open only piloted cows, so those pilots had no menu to read what the FARP of a piloted cow still held; and a server that only uses cows placed in the mission (`fatCowAICows`, which need no type) could not command them.
  The menu now leaves out only **Request a Fat Cow** and its loadouts; the other commands stay, and a flight with no cow still gets "Your flight has no Fat Cow.". The mission maker's guide and the description of the setting in the editor (English and French) now say so and say why.

### Fixed — the "Take over a Fat Cow" list no longer changes under the pilot's finger (FIX-FAT-COW-TAKEOVER-LABELS, issue #298)

- Each entry of *Fat Cow → Take over a Fat Cow* carried its cow's distance, rounded to the kilometre, in its label, and a timer rebuilt the list every 30 s. Since the stable F10 entries (ADR 0027) a label is an entry's identity, so an entry whose distance changed was recreated: a click from a screen left open fired nothing, without any message, and a cow flying home at 65 m/s changed its kilometre at almost every refresh. Two cows at the same kilometre also shared a label, and could swap places between two refreshes, so a click took the other one.
  Every AI cow now has a number (the one already in the group name of a requested cow; a cow placed by the mission takes the next one). The entry reads "Fat Cow #3 — going home to Akrotiri", "Fat Cow #3 — going home" or "Fat Cow #3 — waiting", with no distance, in the order of the numbers, and nothing rebuilds the list on a timer any more: it changes only when a cow is released, taken over, arrives or is lost. The messages sent to the flights that could take a cow over name the same cow ("Fat Cow #3 lost its flight and is going home to Akrotiri: 12.4 km at 270° from you, …") and keep its distance and bearing, as does the confirmation of the take-over. "Nearest first" is gone, on purpose: an order that followed the distance would recreate the entries as the cows move.
  The pilot guide (English and French) describes the new list.

### Fixed — the AI Fat Cow's clearing search no longer fails without a trace (FIX-FAT-COW-CLEARING-LOG, issue #299)

- The AI cow lands in a clearing found with `Disposition.getSimpleZones`, an undocumented DCS function; when it could not be used the cow landed on the raw point 120 m to the left of its leader, the very case of the trees it struck on 2026-10-30, and nothing was written in the log. A DCS patch could have brought the defect back without a clue.
  The log now tells apart the failures of the search from the ordinary "nothing usable here". A `WARN`, once per mission for each cause, says that the function is not available, that it raised an error (the error is quoted), or that it returned something that is not a list of points (what it returned is named: a list of entries that are no point counts as such). An `INFO` at every landing says that no clearing was found within 300 m of the asked point. The point the cow lands on is unchanged.
  A candidate whose coordinates are not numbers is now counted as no point, instead of raising an error in the landing.

### Changed — dropped groups act on their own again, and the unpack guard returns as an option (FIX-LEGACY-MOVE-AND-DEPLOY-SETTINGS, issue #309)

- Two CTLD v1 settings had no key in CTLD 2 (reported by VMCT): `maximumMoveDistance` and `minimumDeployDistance`. Their behaviour had gone with them — a snapshot carrying them was ignored without a word.
  **Default behaviour change.** A dropped group — troops dropped by a pilot (ground or fast-rope), by parachute or by an AI transport, a whole vehicle unloaded from a transport (menu, DCS native release, parachute; a JTAC vehicle included), or a group spawned by `CTLDTroopManager:spawnGroupAtTrigger` / `spawnGroupAtPoint` — acts on its own, as in v1: it goes for the nearest enemy ground group within `maximumSearchDistance`, otherwise it walks to a random point within the new `maximumMoveDistance` (2000 m) of where it was dropped. A waypoint zone, or a task declared by the troop template, keeps priority; a vehicle that comes out of an unpacked crate is not concerned. `maximumSearchDistance` goes back to its v1 default of `4000` (it was `3000`). **To keep groups where they are dropped, set both `maximumSearchDistance` and `maximumMoveDistance` to `0`.**
  The deprecated `ctld.spawnGroupAtTrigger` / `ctld.spawnGroupAtPoint` keep the v1 meaning of their last argument, the enemy search distance (a negative value counts as `0`), through a new optional last parameter of the v2 methods; their units sit on the 30 m circle of v1.
- New option `forbidUnpackInLogisticZone` (`false` by default: nothing is blocked, as in CTLD 2). When `true`, an ordinary crate (a vehicle, an AA system) is refused by the *Unpack Crate* menu inside a friendly logistic zone, with the v1 message "You can't unpack that here! Take it to where it's needed!", and a parachuted equipment crate that lands there is not unpacked by itself. FOB and FARP crates keep their own rules. It replaces the v1 `minimumDeployDistance` (a distance); a snapshot that still carries that key gets a startup notice naming the new option.
- The catalogue is now `configVersion` 2.4.0 (two keys added). The settings tables and the v1 → v2 migration guide (EN and FR) describe both.

### Fixed — the labels of the configuration follow the configuration's own `i18n_lang` (FIX-CONFIG-LABELS-I18N-LANG, issue #310)

- Loading a configuration translated every `desc` and `name` label (crate and group descriptions, aircraft names) before it filled the settings, so the translation could not see the snapshot's `i18n_lang` and used the global language, the one a host script aligns on the mission. A mission in English with `i18n_lang: fr` in its `ctld-config.yaml` got a French menu and English labels (reported by VMCT).
  The labels are now translated once the settings are in place: the snapshot's `i18n_lang` wins, as for every other CTLD text. A snapshot that sets no `i18n_lang` still uses the global language, and the default configuration is unchanged.

### Fixed — `ctld.unloadTransport` and `ctld.unloadInProximityToEnemy` work again (FIX-TROOP-UNLOAD-TRANSPORT)

- Both scripted troop drops ended by calling a troop manager method that no longer exists (the drop was renamed in the rewrite), so a mission script that called either raised "attempt to call method 'deploy' (a nil value)" and nothing was dropped.
  They now follow the v1 rules, for every troop group on board. `ctld.unloadTransport`: in an extraction zone the troops are dropped to the objective; otherwise in a pickup zone they go back to its stock; otherwise they are dropped; with no troops it does nothing. `ctld.unloadInProximityToEnemy` (AI transports only): drops the troops when an enemy is in sight, and leaves a player-controlled transport alone. The drop and the return publish `OnTroopsUnloaded` and `OnTroopsReturned`.

### Added — four troop gestures now publish an event (FEAT-TROOP-GESTURE-EVENTS, issue #308)

- Dropping a troop group, loading troops in a pickup zone, extracting a dropped group in the field and returning troops to the zone published nothing: only the parachute drop did. A layer that followed these gestures through the v1 callbacks (`dropped_troops`, `load_troops`, `extract_troops`, `unload_troops_zone`) lost four of its twelve gestures on CTLD 2 (reported by VMCT).
  Four events now announce them, on the model of the vehicle ones: `OnTroopsUnloaded` (with the `method`, ground or fast-rope, and the `destination`, combat or extraction zone), `OnTroopsLoaded` and `OnTroopsReturned` (with the pickup `zone`), and `OnTroopsExtracted`. Each carries the troop group, the carrier unit, the `player` (the slot unit name; empty for an AI transport) and a timestamp, and is published only when the gesture really happened. "Unload All" and "Return" publish one event per group.
  `OnTroopsDeployed` is unchanged (the parachute drop). The migration guide now says so, and maps the four v1 callbacks to the four events.

### Fixed — a parachuted equipment crate that cannot be unpacked is no longer silent, and no longer logged as a success (FIX-AUTO-UNPACK-SILENT-FAILURE, issue #294)

- When a parachuted equipment crate (a vehicle, a static, a JTAC drone) landed and its equipment could not be created — the coalition's JTAC limit reached, or the group refused by DCS — nobody was told, and the log line "auto-unpack (parachute) EQUIPMENT" read as a success.
  CTLD now notes on each crate the unit that parachuted it, and that pilot reads the same message as on the menu path (the DCS refusal, or the JTAC limit). The log line is written only when the equipment was created; otherwise a warning gives the cause and says the crates were kept (they stay on the ground since FIX-CREATE-BEFORE-DESTROY). A crate released by the DCS cargo system itself has no recorded dropper: the warning is then the only trace.

### Fixed — packing a FARP before it has finished laying out no longer leaves orphan objects (FIX-SCENE-PACK-WHILE-LAYING-OUT)

- A FARP scene takes about thirty seconds to lay itself out but is in the *Pack* list from its first tick. Packed during that window, the objects already in place were destroyed while the steps not yet run (repair truck, tent, guards, lights, windsock) went on spawning after the pack, with nothing left to track or destroy them (measured in game: six orphan objects when packed three seconds in).
  Packing a scene now stops it first when it has not finished, so nothing is spawned after the pack. A FARP packed once finished, and the Fat Cow's own FARP, are unchanged.

### Fixed — a repaired or rearmed AA system no longer leaves its crate behind as a ghost (FIX-AA-CRATE-REGISTRY)

- Repairing or rearming an AA system destroyed the repair or launcher crate's object but left the crate in CTLD's registry, where a crate with no object still counted as on the ground: the consumed crate could be found again by the crate counts and the unpack menu, and no `OnCrateCleared` announced it (found on the live check of FIX-CREATE-BEFORE-DESTROY, 2026-11-09).
  Both now consume the crate through the crate manager, as the assembly does: the object goes, the registry entry is removed and `OnCrateCleared` (reason `destroyed`) is published, so the unpack menu of the pilots nearby refreshes.

### Fixed — an action that replaces one thing by another no longer destroys the original when DCS refuses the replacement (FIX-CREATE-BEFORE-DESTROY, issue #293)

- **Pack Vehicle** destroyed the vehicle first, then announced the crates it *asked* for ("Humvee MG packed into 1 crate(s).") whether DCS created them or not.
  The crates are now created first, all of them or none; only then is the vehicle destroyed (and its JTAC deregistered). If DCS refuses, the vehicle stays where it was and the pilot reads "Pack failed: the crates could not be created.".
  `OnVehiclePacked` now publishes the number of crates actually created as `cratesSpawned`, and is not published for a pack that did not happen. See ADR 0028.
- **Pack <FARP>** destroyed the FARP's objects, then created the crates, so a refusal from DCS lost the FARP and its warehouse stock (since #268 the pilot was at least told). The warehouse snapshot is now read first, the crates are created all or nothing, and the FARP is destroyed only once they exist; otherwise it stays deployed, stock included, and can be packed again. The "FARP packed: X of Y crates created." message is gone, a partial pack no longer exists.
- **Pack the Fat Cow FARP** closed the FARP and emptied it before setting the cow crates down, so a refusal from DCS, or a stock no `fatCowCrates` entry could carry, lost the fuel and ammunition (it only logged "lost"). The stock is now read back first, the crates are set down all or nothing, and the FARP closes only once they exist; otherwise it stays open with its stock and the pilot reads "Pack failed: the crates could not be created.".
- **Unpack Crate** (a vehicle, a static, a JTAC), and the automatic unpack of a parachuted load, consumed the crates before asking DCS for the equipment, so a refusal, a JTAC limit or a missing spawn position cost the crates for nothing. The equipment is now created first and the crates are consumed only once it exists; otherwise they stay on the ground and `OnCrateUnpacked` is not published. An unpack that starts a stepped scene (FOB, FARP) is unchanged (ADR 0028).
- **AA systems**: assembling a system from its crates, rearming it and repairing it destroyed the crates, or the old group, before spawning the new group, so a refusal from DCS lost them (a repair left no defence at all). The new group is now spawned first; the crates and the old group go only once it exists, and a refusal keeps them and tells the pilot "Unpack failed: the equipment could not be created.". A refused rearm no longer falls through to assembling a second system from the same crates. The new group is created over the old one for the instant before it is destroyed, so each AA group now gets its own unit names (`CTLD_AA_<type>_<n>_<id>`).

---

## [2.0.0] — 2026-11-07

### Added — the JTAC logs its laser code and its spot (FEAT-JTAC-LOG-REAL-LASER-CODE)

- An A-10C's LSS on 1511 found no spot while Reaper 1 (`jtac: 1511`) claimed target after target (Sinai Open Training, 2026-10-12), and the log, which held only claims and releases, could not say why.
  A JTAC now logs at `INFO` its code (imposed or from the pool) and its radio when it registers, and, each time it starts lasing, the code the spot carries, the target, the slant range, its own altitude, and whether DCS returned a spot.

### Fixed — an aeroplane no longer gets the Fat Cow menu (FIX-FAT-COW-HELICOPTERS-ONLY)

- Every player who was not a cow pilot got the AI Fat Cow menu, so an A-10 could request a cow (Zip, Open Training, 2026-11-01).
  The cow refuels and rearms helicopters: the menu is now a helicopter's only, as taking a cow over already was, and a request from any other aircraft sends nothing.

### Changed — a piloted Fat Cow leaves its FARP open, and packs it into crates on the ground (FEAT-FAT-COW-LEAVE-FARP)

- **Load** > a loadout sets its crates down next to the CH-47, for the pilot to load like any CTLD crate, instead of putting them straight into the hold; the last crate of each kind holds and weighs only what the loadout puts in it.
- **Deploy the Fat Cow FARP** takes the cow crates out of the hold: their content is the FARP's stock, and the helicopter is lighter.
- Taking off no longer packs the FARP: it stays open, and the pilot is told its name on the F10 map and what it holds. It also stays open when the CH-47 is shot down, its pilot leaves, or another pilot takes the slot, until a CH-47 packs it.
- **Pack the Fat Cow FARP**, from any piloted CH-47 of the coalition landed within 150 m, sets what is left down as Fat Cow crates next to it (an empty FARP gives none), to load and deploy elsewhere.
- Each open FARP has its own name, so a pilot can open several; a packed FARP's name goes to the next one. **Fat Cow stock** now reports the crates in the hold only (**FARP status** reports an open FARP).
- AI Fat Cows are unchanged.

### Fixed — an AI Fat Cow no longer lands into trees, and one gone without an event is forgotten (FIX-FAT-COW-AI-LANDING)

- An AI cow sent to land 120 m left of its leader (or of the requester of **Land here**) went there whatever stood there: on the 2026-10-30 live check it struck a tree at 10 m, twice at the same spot. It now lands in the nearest clearing within 300 m of that point, with the widest clearance from scenery that offers one (100 m, else 50, else 30), on land and at least 60 m from the leader (`Disposition.getSimpleZones`, the DCS search VMCT lands its helicopters with); without one, at the point as before.
- That cow's death fired no `S_EVENT_DEAD`, `S_EVENT_CRASH` nor `S_EVENT_UNIT_LOST`, and CTLD kept it: its FARP never opened and its flight was refused another cow. Every 10 s, an AI cow whose unit is no longer in the world is now forgotten as dead.

### Added — Fat Cow: a cow going home can be taken over by another flight (FEAT-FAT-COW-TAKEOVER)

- An AI Fat Cow whose flight is shot down, or whose last player leaves, still packs and flies home, and every helicopter flight of its coalition without a cow is told where it is, where it goes and what it holds.
- **Release the Fat Cow** (F10, next to **RTB**): the cow leaves the flight and stays where it is, FARP open on the ground or orbiting in the air, and those helicopter flights are told.
- Any cow flying home, after losing its flight or an **RTB**, empty or not, or released, is listed in those flights' F10 **Fat Cow → Take over a Fat Cow**, nearest first with its distance (updated every 30 s), until it is taken over, has landed at its base, or is dead (a released cow on the ground packs its FARP before it moves).
  The cow picked follows the flight and obeys it as if it had requested it.

### Fixed — an AI Fat Cow sent home from the ground no longer vanishes on the spot (FEAT-FAT-COW-TAKEOVER)

- A cow re-tasked to go home while on the ground gets an `S_EVENT_LAND` from DCS right away, which CTLD took for its arrival home and despawned it where it stood (Marteau du Golan, 2026-10-29: the cow at MASADA vanished a second after its flight was found lost).
  A returning cow is now despawned only when it lands within 2 km of its home point.

### Fixed — a mission configuration written before the Fat Cow gets its crates and loadouts (FIX-CONFIG-NEW-LISTS)

- A mission configuration omits a list on purpose to remove it (ADR 0011), but a configuration written before
  catalogue `2.3.0` never had the Fat Cow lists: CTLD read `fatCowTypes`, `fatCowCrates`, `fatCowLoadouts` and
  `fatCowAICows` as removed, and the Fat Cow was on with no aircraft, crate or loadout (seen on the VEAF Open
  Trainings, whose configurations date from `2.2.0`). The build now dates every list from the pinned catalogue
  shapes (`ctld.configListSince`, `ctld-tools since`): a list newer than the configuration's `configVersion` takes
  its default and is named in the startup notice, and `ctld-tools` adds it when it opens the configuration. A list
  omitted at or after its own version is still a removal (ADR 0011 Addendum 3).

### Added — Fat Cow: a CH-47 that lands in the field and becomes a forward refuel and rearm point (FEAT-FAT-COW)

ED announced a native Fat Cow on 2024-04-19, and again on 2024-08-23; DCS 2.9.30.28738 still has none, so CTLD brings its own while the Chinooks wait.

- A **player-flown CH-47F** loads a loadout in a logistic zone (**Load**, `fatCowLoadouts`, split into crates straight into the hold) or one crate at a time (**Request a crate**: an 800 gal ERFS tank of 2 400 kg of jet fuel, 20 laser Hellfires, 20 radar Hellfires, 1 200 rounds of 30 mm), lands, and **Deploy the Fat Cow FARP** from F10 → CTLD → Fat Cow.
  The default loadouts all carry two tanks (4 800 kg): at the top, for the Apache, 40 Hellfires (25 laser, 15 radar) and 2 400 rounds, 60 Hellfires (38 laser, 22 radar) and 1 200 rounds, 40 laser Hellfires and 2 400 rounds, or 60 laser Hellfires and 1 200 rounds; under **Russian**, Vikhr and 2A42 rounds for the Ka-50, Ataka or Shturm and GSh-30 rounds for the Mi-24P; under **Mixed**, two Apache and Russian mixes (`menu` field of a loadout).
  6 400 to 8 200 kg, what a CH-47F lifts with 80 % of its internal fuel; the cow is a CH-47 for everyone, whatever they fly.
  The crates stay in the hold; **Pack the Fat Cow FARP**, or taking off, puts what was not used back into them, lightens the hold and removes the emptied crates. **Unload the Fat Cow crates** empties the hold.
- Any other player can **Request a Fat Cow** from anywhere, picking one of the same loadouts: an AI CH-47 comes from the nearest friendly logistic zone on land, with its distance and an estimated joining time, and follows the flight.
  The flight commands it from F10 and it does nothing on its own: **Land here** (FARP open 60 s after touchdown, `fatCowDeployDelay`), **Take off**, **Hold here**, **Join us**, **RTB** (back to base, despawn). **Fat Cow status** gives its phase, distance, bearing, joining time and stock.
  It flies with 80 % of its internal fuel.
- **FARP status** tells what the Fat Cow FARP you are at still holds, whoever it belongs to.
- A cow placed in the mission (a late-activated helicopter group) escorts a named flight when declared in `fatCowAICows` (`{ group, escort, loadout }`): the contract the VEAF Mission Creation Tools rely on. With an AI flight it lands and takes off with the leader on its own; a client flight commands it like a requested one.
- The FARP is an Invisible FARP, a FARP Fuel Depot, a few crates and three soldiers: no vehicle, no tent, no ammo dump.
  A FARP left open by a pilot who left the slot stays until a pilot takes that slot again, then closes, emptied; a deployment whose FARP or fuel depot cannot be added stows the cow and says so.
  Its warehouse holds the cow's stock and nothing else, and DCS serves it until it runs out ("Unable to comply" once a request outruns it).
  Each cow has one FARP (`CTLD_FatCow_FARP_<n>`), emptied when packed and added again at the next deployment, never destroyed: a destroyed heliport stayed on the F10 map, and an AI cow blew up when its FARP was destroyed under it (server run, 2026-10-26).
  All of this was measured in DCS first (FEAT-FAT-COW ticket 01): a FARP spawned mid-mission serves a player already in game, enforces a finite stock, and needs a supplier in range, which the FARP Fuel Depot alone is.
- The warehouse is written again every 10 s and whenever a player joins, at once and two seconds later, with what the server holds: whether DCS shares a scripted warehouse with clients was not measured.
  A quantity that went up was refilled by another script (VMCT refills every FARP on each player birth, which made a cow unlimited): CTLD keeps the cow's count and removes any weapon the cow does not carry.
- New settings `fatCowEnabled`, `fatCowTypes`, `fatCowCrates`, `fatCowLoadouts`, `fatCowDeployDelay`, `fatCowAIType`, `fatCowAICows`; catalogue version 2.3.0.
- A part-used Fat Cow crate weighs what it still holds (`getLoadedCrateWeight` reads `metadata.massKg`), and Fat Cow crates are never offered to Unpack Crate.
- The countryside FARP scene's comment claiming an Invisible FARP has no warehouse is corrected: it has one, measured.
- FR/ES/KO texts are a proposal for review. Docs: pilot and mission-maker **Fat Cow** pages, EN + FR.

### Fixed — the JTAC radio messages are translated, and the guard sees the `ctld.i18n_translate` alias (FIX-I18N-TRANSLATE-ALIAS)

- The JTAC radio messages were written through `ctld.i18n_translate`, an alias of `ctld.tr` that the dictionary generator, the `i18n-guard`
  job and the `pre-push` hook do not scan for: 16 JTAC keys were in no English dictionary and 13 in none at all, so every JTAC radio call came
  out in English on a French, Spanish or Korean server (with `lasing` / `standing by on` in the middle of a translated sentence). The JTAC
  module now calls `ctld.tr`, the 16 keys are in the four dictionaries (FR/ES/KO texts are a proposal for review), and the generator also
  recognises the alias, which stays defined for scripts outside the repository. A new spec checks that every literal key used in `src/` is a
  key of the English dictionary (issue #265).

### Fixed — Packing a FARP reports how many crates were created (FIX-FARP-PACK-FALSE-SUCCESS)

- Packing a FARP destroys the scene first, then creates its crates, and always announced "FARP packed successfully!" whatever the creation
  produced: a FARP could disappear with no crate (DCS refused the objects) and the warehouse share of the missing crates was lost without a
  word. The pack now reads how many crates were created: none gives "Pack failed: the crates could not be created." and an ERROR in the log,
  only some gives "FARP packed: N of M crates created." and a WARNING, all of them keeps the existing message. The order of the operations
  is unchanged (issue #263). FR/ES/KO texts are a proposal for review.

### Fixed — Unpack Crate no longer announces a success when nothing was created (FIX-UNPACK-FALSE-SUCCESS)

- The Unpack Crate click announced "<equipment> unpacked successfully!" whenever the creation did not answer "refused", so a JTAC unpack blocked
  by the coalition's JTAC limit (and any unpack that could not even be attempted) read as a success right after its refusal message, with the
  crates already consumed. The success is now announced only when the group was created; the refusal is still reported once, and an unpack
  with no descriptor, unit type or spawn position is logged at WARNING (issue #264).

### Fixed — an F10 click no longer fires another command after a menu refresh (FIX-MENU-STABLE-ENTRIES)

Reported by players after ADR 0015 (#257): a click on a CTLD F10 entry could still fire another command, sometimes another group's.

- DCS identifies each F10 entry by an id it hands to the next entry created once the entry is removed, for any group on the server, and an F10 screen left open keeps the ids it was drawn with.
  CTLD removed and recreated its whole menu on every refresh, so a screen opened before a refresh pointed at ids now held by other commands.
- A refresh now only creates and removes the entries that changed; an unchanged entry keeps its id and fires itself.
- Every removed entry's id is taken at once by an inert command no player can see, so a click on an entry that disappeared does nothing (an INFO line is logged) instead of firing another command.
- The 4-second blank menu after a background refresh (ADR 0015) is gone: every refresh is applied 0.15 s after it is requested.
- Entries sharing the same `order` now keep their insertion order on every refresh; Lua's sort could shuffle them.
- Developer: ADR 0027 supersedes ADR 0015; `ctld.MenuManager:runUrgent` and the `{ urgent = true }` option of `refresh()` are removed, `ctld.utils.protectedCall` keeps their error isolation, and `ctld.MenuManager:teardownGroup` tears a group's menu down.

### Fixed — scene packing places its crates like every other crate, sling crates keep the radial rule, cancelled timers leave the scheduler (FIX-REVIEW-HYGIENE-B)

- **Packing a FARP places its crates by the common rule** (#253). The crates of a packed scene appeared at a random bearing around the aircraft, at the generic distance and possibly inside a neighbouring aircraft, so a native-cargo pilot could not load them back through the DCS cargo window without repositioning. They now stand where Request Equipment, Drop Crate(s) and Pack Vehicle put theirs: in a row just clear of the hull for a type that declares a crate spawn plan, the radial rule with the anti-collision otherwise (ADR 0024). Packing a FARP no longer shows a `[PackCallback] ENTER` debug line to every player of the mission.
- **A crate model without `size` keeps the radial rule** (#255). The row was computed for a 1.5 m crate when the model declared no size, which is the case of the default `sling` container: every crate of a `slingLoad: true` mission was laid out for a crate smaller than the container. No size is invented any more: such a crate, requested or dropped, takes the radial rule, as sling missions did before ADR 0024. Declaring a `size` on the model brings the row back.
- **A timer cancelled by id leaves the scheduler registry** (#254). Menu rebuilds and recon refreshes cancelled through `timer.removeFunction` stayed recorded as pending for the rest of the mission, so the registry grew with every menu action and recon pass and `cancelAll()` "cancelled" thousands of dead timers. `ctld.scheduler.remove(id)` is now the only way to cancel a timer by id, and a guard spec forbids a direct `timer.removeFunction` in `src/`.

### Fixed — objects are created under a country of their coalition, and a refused creation is reported (FIX-SPAWN-COUNTRY-FALLBACK)

- In a mission whose coalitions hold neither USA nor Russia (a VEAF campaign mission holds only CJTF Blue and CJTF Red), a crate requested through *Request Equipment* never appeared.
  Every spawn without an explicit country defaulted to USA for blue and Russia for red, countries that are in no coalition there, and DCS refuses an object created under them.
  CTLD now takes the country of the requesting aircraft, else a country the coalition holds (`coalition.getCountryCoalition`), and USA / Russia only when the coalition holds none.
  This covers requested and dropped crates, crate sets, mission-maker crates, unpacked vehicles, air JTACs, `spawnGroupAtPoint` troops and zone beacons.
- A static DCS refused was reported as created: the DCS error was dropped without a trace.
  It is now logged at `WARNING` with the error and the country, and an unpack whose group DCS refuses tells the unpacking group instead of announcing success.
- The warnings of the crate manager carried their message in place of their level (`[CTLD][<message>] WARNING`); they now read `[CTLD][WARNING] <message>`.

### Fixed — an imposed laser code is reserved, a supplied JTAC radio is kept (FIX-JTAC-IMPOSED-CODE-AND-RADIO)

Reported by VMCT from the Syria Open Training v6: a drone imposed on 1688 shared the code with another JTAC, and announced itself on the code-derived frequency instead of the one passed to it.

- **An imposed laser code is reserved.** A code imposed through `CTLDJTACManager:autoLase(group, code, ...)` (or `ctld.JTACAutoLase`) leaves the automatic pool for good, even after the JTAC dies. A JTAC already holding it automatically gets a new code, and announces it to its coalition on the radio it was using ("<name>, laser code changed to <code>, now on <freq> FM."); if it was lasing, it stops and lases again with the new code. Two JTACs imposed on the same code keep it, with a `WARN` in the log. Automatic codes still go back to the pool on death.
- **A supplied radio is kept.** The `radio` passed to `autoLase` (`{ freq, mod, name }`) was dropped and replaced by the frequency derived from the laser code. It is now used as given, as in CTLD 1.x; `name` defaults to the group name, `freq` is turned into a string. Without a radio, the code-derived frequency is used, as before.
- **The automatic pool leaves out codes with a 0 or a 9** (384 codes in the default 1111–1688 range, instead of 578): the digits after the first run 1–8 in DCS, as CTLD 1.x already assumed. To be confirmed in game (is 1199 refused?).
- **A late-activated JTAC group is no longer coded at mission start.** The startup detection of pre-placed JTAC groups asked the group whether it was active, a method DCS groups do not have; the error fell back to "active", so every late-activated group whose name contains `jtac` — a spawn template included — took a laser code at start. Activation is now read on the group's first unit, and such a group is registered when it activates, as documented.

### Fixed — the logistics poller no longer blanks the F10 menu on its first pass (FIX-LGZ-POLL-FIRST-OBSERVATION)

- The 10 s ground poller rebuilt a player's *Request Equipment* section whenever the logistics zones at the aircraft differed from its last
  record, and that record was empty when the player entered the aircraft: its first pass saw a change that had not happened. The rebuild is
  ambient (the CTLD menu is wiped for 4 s, ADR 0015), so a click in the first seconds after entering an aircraft did nothing. The section now
  records the zones it was built for, and the poller rebuilds only when they really change (a zone entered or left). The 4 s ambient delay and
  the other ambient refreshes are unchanged.

### Fixed — a DCS cargo-UI load is handed over to CTLD only once DCS has released it (FIX-NATIVE-CONVERSION-DOORS)

- On a type with `convertNativeLoadToCTLD` (UH-1H, CH-47Fbl1), CTLD asked DCS to release a crate loaded through the cargo UI, waited
  0.5 s and destroyed its static object. Measured live on the UH-1H: DCS releases a cargo only with the **cargo-bay doors open and the
  aircraft on the ground**; with the doors closed (the usual case when loading) or in flight, the request returns success and does
  nothing. CTLD destroyed the crate anyway, leaving DCS with an entry for a cargo that no longer existed: its cargo window kept listing
  the crate, the displayed weight stayed above the maximum, and the single cargo slot stayed taken, so the next load was refused with
  "FAILED TO LOAD CARGO". CTLD now checks that the cargo has left the on-board list before taking the crate over (an unreadable list
  counts as "still on board"). If DCS did not release it, the crate stays in DCS-native carry and the pilot is told "Crate loaded. To fit
  it with a parachute: open the doors, then use F10 > CTLD > Crate Commands > Fit parachute." (translated FR, ES, KO).
- **New F10 action *Fit parachute*** (types with `convertNativeLoadToCTLD`): offered only while such a crate waits and the aircraft is
  on the ground, it asks DCS for the release and hands the crate over to CTLD once DCS has released it; with the doors closed it asks
  the pilot to open them and can be used again. Opening the doors alone does nothing, so a crate can still be unloaded from the DCS
  cargo UI. See ADR 0026 (and ADR 0025 for the rule that CTLD's actions apply to virtual carry only).
### Fixed — a failed equipment request tells the pilot and the log (FIX-REQUEST-EQUIPMENT-SILENT-FAILURE)

- A *Request Equipment* click that produced nothing did nothing at all: no message to the pilot and no log line, so a failed
  request could not be told from one never made (a crate with no descriptor, a crate or a set whose creation failed), and a
  whole vehicle whose creation failed still announced "Vehicle ready for loading". Such a request now tells the pilot "Request
  failed: the equipment could not be brought out." (translated in FR, ES and KO) and logs an `ERROR` line naming the item, the
  unit, the zone and the reason; a set of which only some crates were created logs a `WARNING`; a vehicle no longer reports
  success when it was not created. Successful requests are unchanged. This makes the next failure diagnosable: the cause of the
  failed request seen on 2026-10-03, which logged nothing, is not determined.

### Fixed — crates stand parallel to the aircraft that spawned or dropped them (FIX-CRATE-ORIENTATION)

- Every crate CTLD created was oriented due north: the heading was written as zero when the static object was created, and
  again when a crate was dropped, whatever the aircraft's heading. A crate created for an aircraft now takes the aircraft's
  geographic heading, so it stands parallel to it, for every type: crates requested (single or as a set, with or without a
  declared spawn plan), crates produced by packing a vehicle or a scene, crates dropped from the menu or released below a
  slingload. Crates with no aircraft (placed by the mission maker, landing from a parachute descent) keep their heading. No
  position, distance or size changes.

### Fixed — Drop Crate(s) places crates by the same rule as Request Equipment (FIX-CRATE-DROP-PLACEMENT)

- Crates requested for a native-cargo aircraft stand in a row just clear of its hull, within DCS's loading range (ADR
  0024), but **Drop Crate(s)** still used the older radial rule (the aircraft's secure distance plus 5 m, no
  anti-collision): on a UH-1H or Mi-8MT a dropped crate landed 20 m or more away, too far to be loaded again through the
  DCS cargo UI, and could land inside the volume of a parked aircraft. Request Equipment, packing and Drop Crate(s) now
  share one placement rule: a row at the declared distance for a type that declares a crate spawn plan, the radial rule
  otherwise, both with the anti-collision, one crate size per crate. Requested and packed waves are unchanged. For a type
  with no plan the radial axis now follows the same "native-cargo-capable" test as a requested wave.
- **New setting `crateDropExtraDistance`** (metres, default `2`, catalogue version 2.2.0): a dropped row stands that much
  farther than the declared distance, so the aircraft can taxi away or lift off without touching the crates it has just
  dropped. `0` gives exactly the requested position; the value must stay within DCS's loading range. The default is not
  yet confirmed in game.

### Fixed — CTLD unload, parachute and weight apply to virtual-carry crates only (FIX-NATIVE-CRATE-CTLD-ACTIONS)

- A crate loaded through the DCS cargo UI (native carry) is unloaded and parachuted through the DCS cargo UI, and DCS
  accounts for its weight itself — as it already did for whole vehicles. The crate code did not follow that rule:
  *Drop Crate(s)* dropped native crates (creating a duplicate object on the ground while the original stayed in the
  hold), *Parachute Crates* was enabled by them and destroyed their DCS object, and CTLD added their weight on top of
  DCS's own. `CTLDCrate:isLoadedByCTLD()`, which had the same body as `isLoaded()`, now means "loaded in virtual carry"
  (loaded through the CTLD menu, or handed over to CTLD by `convertNativeLoadToCTLD`); the Drop, Parachute and weight
  code use it. Measured in a live C-130J-30: with a native crate on board CTLD used to push its 1000 kg to
  `setUnitInternalCargo`, raising the displayed total by a further 2205 lb; it now pushes 0 and the display no longer
  moves.
- Loading a crate now clears `loadedByDCSNative`, so a crate released natively and later loaded through the menu is
  not hidden from CTLD's actions by a stale flag. The parachute branch that destroyed a native crate's DCS object is
  removed. Virtual-carry crates, whole vehicles, troops, slingload and native release detection are unchanged.

### Fixed — the four native-crate player messages are translated (FIX-NATIVE-CRATE-MESSAGES-I18N)

- When a crate is loaded into or released from an aircraft through DCS's own cargo UI, CTLD's on-screen messages
  ("Crate loaded (parachute-ready)", "Crate loaded (DCS native)", "Crate falling (DCS native parachute)", "Crate unloaded
  (DCS native)") were hard-coded English `string.format` strings, so they were never translated and escaped the i18n
  dictionary checks. They now go through `ctld.tr` with the crate label as `%1`, with new keys translated in FR, ES and
  KO. The English text is unchanged.

### Fixed — troop-zone queries skip a zone whose anchor is gone (FIX-TROOP-ZONE-ISALIVE-FILTER)

- A troop zone anchored to a ship, convoy or unit is removed when its anchor dies, but an anchor can vanish without a
  death event (a script removing the group, for instance) and the zone then stayed registered at its last position.
  The logistic-zone queries already ignored such a zone; the troop-zone ones did not, so players could still board, drop or
  extract troops there and AI transports could still be sent to it. The eight position/coalition/unit queries (list by
  coalition, zone at a point and of a unit, waypoint zone at / nearest, drop-off zone, AI pickup and AI drop-off zone,
  unit-in-zone) now apply the same "anchor still exists" condition. Un-anchored zones and the lookup by registry key are
  unchanged.

### Fixed — `ctld.scheduler.cancelAll()` now cancels every timer (FIX-SCHEDULER-SINGLE-ENTRY)

- Only 2 of ~15 perpetual loops registered with `ctld.scheduler`, so the documented shutdown before a CTLD
  re-injection left the others running; they woke up through `getInstance()` and ran on top of the new instance
  (hover pickup at twice the rate after one re-injection, doubled smoke, recon and JTAC lasing). Every timer now goes
  through one entry point, `ctld.scheduler.schedule(fn, arg, t)`, which records each pending id; `cancelAll()` cancels
  all of them and logs the real count. A busted guard spec fails if `timer.scheduleFunction` is called anywhere else in
  `src/`, so a future loop cannot opt out (#234). No change to any loop's period or behaviour in a normal mission.
- The beacon refresh loop could not restart after `cancelAll()`: its double-start guard was a private flag the shutdown
  never cleared. The guard now reads the scheduler registry (found by the live scenario check `F-139.4`).
- `tests/dcs/util/shutdown_ctld.lua`, which the scheduler comment already referred to, now exists; a live scenario
  (`scenario_scheduler_shutdown`, tier `disabled`, run alone, reload the mission afterwards) checks against the real DCS
  timer that both kinds of chain and two real loops stop.

### Fixed — DCS objects compared by name, crates on board counted one way (FIX-DCS-OBJECT-NAME-COMPARISON)

- **Crates on board (#236):** "is this crate on board this transport?" was answered by name in four places and by DCS
  object identity (`==`) in four others, which disagree when the stored carrier and the transport re-resolved by name
  are not the same object. All eight sites now share one by-name predicate (`CTLDCrateManager:isCarriedBy` /
  `cratesOnboard`). Effects: the "Parachute Crates" action drops the crates its menu entry counted, the slingload
  overspeed penalty applies again, and the cargo status, loaded weight and menus agree.
- **`maxCratesOnboard` is a total:** the hover hook-up counted only slung crates, so an aircraft at capacity after an
  F10 menu load could hook one more in hover and carry twice its declared capacity. It now counts every crate on board,
  like the menu load and like the legacy script.
- **Troop zone of a dead anchor (#238):** the removal compared the stored DCS object with `event.initiator` by identity,
  the only such comparison in `src/`; it now compares names, so the troop zone of a sunk ship or destroyed convoy is
  removed even if DCS does not hand back the same object.

### Fixed — a failed troop parachute spawn is no longer silent (FIX-PARACHUTE-TROOPS-SPAWN-FAILURE)

- When the ground spawn of parachuted troops fails (unknown unit type, country inconsistent with the coalition…),
  the troops were already removed from the transport and the menu but nothing was logged or shown, and
  `OnTroopsParachuteLanded` was published with the error message in its `spawnedGroup` field. The failure is now
  logged at `ERROR` level, the player is told "Parachute drop failed: troops lost.", the drop effect is closed, and
  `OnTroopsParachuteLanded` is not published (#235). New i18n key, translated in FR/ES/KO.

### Fixed — EXTR_ group scan no longer catches names that merely start with `EXTR` (FIX-REVIEW-HYGIENE-A)

- A pre-placed group named `EXTRACTION Alpha`, `EXTRA Fuel Trucks` or `EXTREME Recon 1` (no underscore) was silently
  registered as extractable by the `EXTR_` naming-convention scan, because the prefix was matched without its
  underscore. Only `EXTR_<name>` groups are registered now, as documented (#237).
- The comment justifying the `aiZones` name-collision check described the parsed-name registration key removed by
  ADR 0020; it now states the full-name key and that the check is a deliberate defensive guard. No code change (#239).

### Docs — what ctld-tools does when it opens a configuration (FEAT-CTLD-TOOLS-CONFIG-COMPLETION, ticket 05)

- The ctld-tools Mission Maker page (English and French) describes the completion on opening, the summary and its
  Undo, the two versions shown in the header, and why a field removed after saving stays removed; the crate
  catalogue page replaces its "enter the fields by hand" warning with the real behaviour; the developer build
  page describes the completion in the core. ADR 0011 gains an Addendum 2 (completion on opening, always shown).

### Added — a guard that a catalogue change increments the version (FEAT-CTLD-TOOLS-CONFIG-COMPLETION, ticket 04)

- The shape of the catalogue (its keys and the scalar fields of its list entries) is pinned per version under
  `tests/ci/data/catalogue_shapes/`, and a `python-quality` test fails, naming what changed, when
  `src/CTLD_config.yaml` gained or lost a key or an entry field without `configVersion` moving. The new
  `ctld-tools shape` command writes the snapshot of a version. The rule is written in `CLAUDE.md` and in the
  developer build page (English and French).

### Changed — the configuration and catalogue versions are visible (FEAT-CTLD-TOOLS-CONFIG-COMPLETION, ticket 03)

- The engine's start-up notice for settings absent from the mission config now names the version the snapshot
  was written against and the version of the CTLD catalogue ("… absent from the mission config (version
  2.0.0, CTLD catalogue 2.1.0) …"), so a screenshot of it is enough to see why settings are absent. The
  message text changed, so it goes through the dictionaries again (translated in French, Spanish and Korean).
- ctld-tools shows both versions: the header's former "CTLD version" readout, which actually showed the
  configuration's version, is now "Config version" and is followed by the tool's catalogue version (flagged when
  they differ), the opening summary repeats both, and `ctld-tools validate` prints both when they differ.

### Added — ctld-tools completes the fields of list entries of an older configuration (FEAT-CTLD-TOOLS-CONFIG-COMPLETION, ticket 02)

- The catalogue version moves from `2.0.0` to `2.1.0`. Opening a configuration written against an older version
  now also adds, with their catalogue default, the fields the catalogue gave to the entries the configuration
  already has: the crate spawn sector and distance of an aircraft type, the size of a crate model. An aircraft
  type or a crate the Mission Maker added is left alone, an entry or a list the configuration removed is not
  re-created, and a configuration already at the current version keeps a field it lacks (a deliberate removal).
  A value already present is never changed; where the catalogue's default differs from it, the version-gap
  dialog lists it for information. The opening summary groups the added fields by entry, each with an Undo,
  and saving writes `2.1.0` so the next opening adds nothing.

### Added — ctld-tools completes the scalar parameters a configuration lacks (FEAT-CTLD-TOOLS-CONFIG-COMPLETION, ticket 01)

- Opening a configuration (a mission or a YAML file) now adds every scalar parameter it lacks, with the
  catalogue default, instead of loading it as stored. A mission exported before `crateSpawnGap` or
  `enableParachuteDrop` existed gets both when it is opened, so the engine no longer shows the
  "settings absent from the mission config" notice for it. A value already entered is never changed, and
  lists and list entries are left alone (an absent one can be a deliberate removal).
- The web app lists what was added in a non-blocking summary, each addition with an Undo, and the opened
  configuration counts as unsaved until it is saved. Saving or installing writes the catalogue's version tag
  into the configuration.

### Changed — crates for a native-cargo aircraft appear just clear of its hull, in a row (FEAT-NATIVE-CRATE-SPAWN-NEAR, ticket 02)

- Crates requested as a set, and the crates produced by packing a vehicle, used to appear at the secure
  distance of the aircraft (its model box, rotor disc included) plus 5 m, each further crate another 5 m out:
  23 m and more for a Mi-8MT, far beyond the range from which DCS loads a crate through its native cargo UI.
  For an aircraft type that declares a `crateSpawnSector` and a `crateSpawnDistance` (the UH-1H, Mi-8MT,
  CH-47Fbl1, Mi-24P and C-130J-30 by default) the crates now stand in a row at that distance, perpendicular to
  the sector axis and centred on the aircraft, neighbours `crate size + crateSpawnGap` apart (1.81 m for the
  default `ammo_cargo` crate), so every crate of a wave is as close as the first. A row holds as many crates as
  fit along the aircraft's own box; the next row is one step further out. The side sector picks left or right
  for the whole wave and uses the other side when the first is inside another aircraft's volume. A type that
  declares nothing keeps the previous layout exactly. The single crate chosen in Request Equipment follows the
  same rule, as a set of one.

### Added — where an aircraft's crates spawn is declared in its capabilities (FEAT-NATIVE-CRATE-SPAWN-NEAR, ticket 01)

- `capabilitiesByType` entries accept two optional fields, `crateSpawnSector` (`side`, `rear` or `front`) and
  `crateSpawnDistance` (metres from the aircraft centre to the first crate), declared together. The five
  native-cargo types carry defaults taken from the hull in each model's collision shell at crate height plus a
  1.5 m margin: UH-1H side 3.0 m, Mi-8MT side 4.0 m, CH-47Fbl1 side 3.7 m, Mi-24P side 5.1 m, C-130J-30 rear
  11.3 m. Every other type, and any type that declares nothing usable, keeps the current secure-distance rule.
  A crate model entry in `spawnableCratesModels` accepts a `size` (largest horizontal extent in metres, 1.31 for
  `ammo_cargo`; 1.5 when absent) and a new setting `crateSpawnGap` (0.5 m) leaves room between neighbouring
  crates. `ctld-tools` knows the new fields: the editor writes and clears them, and `validate` reports an unknown
  sector or a negative distance as an error and a half-declared plan as a warning. The layout that uses these
  values is described in the entry above.
- `tools/dcs-data/derive_crate_spawn.py` recomputes the declared distances from the collision shells of an
  installed DCS (hull radius at crate height plus 1.5 m, per type), so a model update can be re-measured.

### Docs — where a native-cargo aircraft's crates spawn (FEAT-NATIVE-CRATE-SPAWN-NEAR, ticket 05)

- Mission-maker, pilot and developer pages (English and French) describe `crateSpawnSector`,
  `crateSpawnDistance`, the crate model `size` and `crateSpawnGap`, the fallback for a type that declares
  nothing, and the per-type defaults, marking what was measured in game (UH-1H, Mi-8MT, C-130J-30) and what
  comes from the collision shell only (CH-47F, Mi-24P). A mission embeds a snapshot of its configuration:
  one exported before this lot keeps the older spawn distance until it is opened and saved in a `ctld-tools`
  that completes missing keys (see the ctld-tools entries of this section).

### Docs — native cargo documented as it actually works (FIX-NATIVE-CARRY-DETECTION, ticket 08)

- The pilot, mission-maker and developer pages (English and French) no longer describe native cargo as a
  bounding-box detection or its exit as a no-op: they describe the on-board cargo list, the release on the
  ground and in flight, the `FALLING` state, and the rule that a cargo item is unloaded the way it was loaded.
  The Il-76 is documented as AI-flown only, with no native cargo, and the C-130J-30 as the only fixed-wing
  native-carry aircraft. A per-type table (C-130J-30, Mi-8MT, UH-1H, CH-47F, Mi-24P) gives what each does
  natively, with the result of the live validation; the CH-47F and the Mi-24P are marked unverified in game.
  Cargo created with the loadmaster tablet is documented as ignored by CTLD. The equipment transport diagram and
  the code comments that promised the old mechanism are corrected. The roadmap closes the native exit entry and
  records the follow-ups (adopting untracked cargo, converting vehicles, native crate F10 lists, manual weight
  limit, the pack spawn distance for the Mi-8MT, a stale waiting vehicle, unverified types).

### Changed — native crate load and release are read from the DCS on-board cargo list (FIX-NATIVE-CARRY-DETECTION, ticket 06)

- Crates carried through the DCS cargo system were detected by testing their position against the aircraft's
  bounding box (far larger than a cargo bay), with a ground-speed guard for entry and a local-frame drift of
  more than 1 m for release. They now follow the same rule as native vehicles: a tracked crate is in native
  carry exactly while it is on the `unit:getCargosOnBoard()` list of a player aircraft CTLD watches. It enters
  when it appears there (`OnCrateLoaded`, method `dcs_native`, payload unchanged) and is released when it leaves:
  `LANDED` on the ground, `FALLING` then ground when the aircraft is airborne (`OnCrateUnloaded`, method
  `dcs_native`). The bounding-box test, speed guard, drift reference and native link table are removed; the
  spawn-time check that keeps a fresh crate out of a neighbouring aircraft's volume is unchanged.
- Types with `convertNativeLoadToCTLD` (UH-1H, CH-47Fbl1 by default) keep the conversion to a CTLD load, triggered
  by the crate appearing on the list; the crate stays listed until DCS processes the release, so it is marked as
  being converted and handled once. Entries CTLD does not track (loadmaster-tablet cargo, editor crates of an
  unknown type) are ignored with one debug line, and a type whose list cannot be read is warned about once and
  no longer watched (ADR 0022). An on-board entry whose name cannot be read is skipped by both native scans
  (vehicles and crates) instead of stopping their periodic timer.

### Fixed — a native-carry vehicle is dropped when its transport vanishes without a death event (FIX-NATIVE-CARRY-DETECTION, ticket 05)

- CTLD already dropped the vehicles loaded on a transport destroyed by a death event. A transport can also
  vanish with no such event (slot change, despawn), which left its native-carry vehicles `LOADED` forever,
  and their JTAC claim and laser code held. The native tick now notices that the recorded transport no longer
  exists and applies the same handling: removed from tracking, JTAC deregistered silently, `OnVehicleDead`
  published once (a later death event does not process it again). A vehicle already falling after an in-flight
  release is not affected, and virtual-carry vehicles keep their current behavior.

### Fixed — a native-carry vehicle released by DCS is detected when it leaves the on-board cargo list (FIX-NATIVE-CARRY-DETECTION, ticket 04)

- The exit detection of a vehicle carried through the DCS cargo system was never built (an empty, commented
  branch). CTLD now notices, on the next tick, that the vehicle's `CRG:<unit name>` entry has left its
  transport's on-board cargo list. Released on the ground, the vehicle is `WAITING` again at once with its live
  unit recovered (never respawned) and its JTAC resumes lasing; `OnVehicleUnloaded` carries method `dcs_native`.
  Released in flight (the DCS native parachute), it is published as method `parachute` and enters a new
  `FALLING` state, is not offered for loading, and becomes `WAITING` once landed (the AGL criterion the
  parachuted crates use, now shared as `ctld.utils.hasLanded`); its JTAC resumes then. A vehicle destroyed or
  lost while falling is dropped like any lost vehicle (JTAC deregistered, `OnVehicleDead`). Virtual-carry
  unloads (menu, AI dropoff) and CTLD's own virtual parachute still respawn the vehicle as before. A vehicle
  released on the ground when DCS has already removed its unit is dropped like a lost vehicle, rather than left
  `WAITING` with no unit.

### Changed — the CH-47F carries whole vehicles by default (FIX-NATIVE-CARRY-DETECTION, ticket 02)

- The default aircraft capabilities mark the `CH-47Fbl1` as `canTransportWholeVehicle: true`; its loadable
  vehicle types, `maxVehicleWeight` and `maxWholeVehiclesOnboard` were already declared and are unchanged. A
  CH-47F pilot now gets the *Vehicle Commands* F10 menu (virtual-carry load, unload, parachute). No other
  aircraft entry changes. Covered by busted only: not yet checked in a live DCS CH-47F.

### Fixed — native whole-vehicle loading is read from the DCS on-board cargo list (FIX-NATIVE-CARRY-DETECTION, ticket 03)

- A vehicle waiting for a native-cargo aircraft was loaded when it merely stood inside the aircraft's
  bounding box, a box DCS reports far larger than any cargo bay (41 m wide for the C-130J-30, the whole rotor
  disc for the Mi-8MT). CTLD now reads `unit:getCargosOnBoard()` of every player aircraft whose type carries
  whole vehicles through the DCS cargo system, and loads a waiting vehicle exactly when its `CRG:<unit name>`
  companion entry appears on that list; no position, ground, speed or coalition test remains. AI-flown aircraft
  are never scanned, entries that are not a waiting vehicle are ignored (one debug line each), and a type whose
  list cannot be read is warned about once and no longer watched, with no geometric fallback (ADR 0022).

### Fixed — F10 *Unload Vehicles* and *Parachute Vehicle* no longer offer native-carry vehicles (FIX-NATIVE-CARRY-DETECTION, ticket 01)

- A whole vehicle loaded through the DCS cargo system (native carry) is still held by DCS as a live
  unit, yet the two F10 entries listed it like a vehicle loaded through the F10 menu. Unloading or
  parachuting it would have spawned a duplicate. Both entries now consider virtual-carry vehicles
  only: with only a native-carry vehicle aboard, the unload submenu is hidden and *Parachute
  Vehicle* stays disabled, exactly as if nothing were loaded. Weight accounting, the onboard cargo
  report and the AI dropoff are unchanged.

### Fixed — two more zone identity mix-ups found by the registry-key audit (FIX-ZONE-REGISTRY-KEY, ticket 03)

- The crate manager's "did the player's logistic zones change?" check (which decides when to rebuild the
  Request Equipment menu) compared zones by their short name, so two zones sharing a short name
  (`LGZ_depot_B` / `LGZ_depot_R`) could be mistaken for each other and leave a stale menu. It now compares
  registry keys.
- A troop zone created by `createTroopZoneAtObject(object, "TRZ_...")` reports the `TRZ_` name as its registry
  key (its DCS name is the anchor object's), so the Load from <zone> menu finds it again.

### Changed — zone event payloads identify a zone by its registry key (FIX-ZONE-REGISTRY-KEY, ticket 02) — BREAKING

- `OnZoneSmokeRefreshed`, `OnTroopZoneUpdated` and `OnLogisticZoneUpdated` now carry the zone's **registry key**
  as `name` in every zone entry, troop and logistic alike (the full DCS name for an auto-discovered zone,
  the unit or FOB name otherwise) instead of the short name parsed out of `TRZ_` / `LGZ_`. The `unitsAdded` /
  `unitsRemoved` entries use `name` too (they used `unitName` or `zoneName` depending on the zone kind). The
  `fullName` and troop-zone `zoneName` fields of `OnZoneSmokeRefreshed` are removed; no short-name field
  replaces them. A mission script reading those fields must switch to `name`. Accepted at the release-candidate
  stage, with no compatibility field (ADR 0023). `docs/developer/events.md` now also documents
  `OnTroopZoneUpdated`.

### Fixed — crate requests and troop loads from auto-discovered zones work again (FIX-ZONE-REGISTRY-KEY, ticket 01)

- Regression of `FIX-AUTODISCOVERED-ZONE-FULLNAME-KEY` (PR #210, ADR 0020): the **Request Equipment** F10 menu
  answered "You are not close enough to friendly logistics to get a crate!" for every crate, and the
  **Load from <zone>** troop menu answered "Zone not found.", because both handed the zone's short name to a
  registry now keyed by the full DCS name. A troop or logistic zone now reports its own registry key
  (`registryKey()`: the DCS name when it has one, otherwise its own name — FOB, ship, logistic unit) and both
  menus pass it to their callbacks. The Request Equipment zone submenu and the troop "Load from" entry are now labelled with the full
  name too (two zones sharing a short name used to merge into one submenu, with duplicated crates for
  Request Equipment); the FOB-only `displayName` zone field is gone, a FOB's name being its key. See ADR 0023.

### Fixed — `onUnitDead` no longer floods the log for deaths CTLD has no business with (FIX-ONUNITDEAD-LOG-LEVEL)

- `CTLDTroopManager:onUnitDead` logged `no group found for unit '…' — skipping` at `INFO`, yet that
  is the normal outcome for almost every death DCS reports (scenery, debris, units owned by other
  scripts) — 1264 lines in one multiplayer session. It now logs at `DEBUG`, like its sibling
  early-exit branches. Behaviour is unchanged; genuine troop/JTAC death lines stay at `INFO`.
  Closes [#212](https://github.com/VEAF/CTLD/issues/212).

### Added — `TRZ_` naming convention recognized on a static, unit, or group, not just a trigger zone (FEAT-TRZ-DYNAMIC-OBJECT-AUTODISCOVERY, ticket 03)

- A mission maker can now name a **bunker (static), an isolated vehicle or ship (unit), or a
  convoy (group)** `TRZ_<name>_<coalition>_<stock>_<flag>_<target>` — the exact convention already
  used for a Mission-Editor trigger zone — and get a working troop pickup/extract zone there, with
  no script and no config setting. Detected continuously: present at mission start, or appearing
  later (a late-activated convoy, a scripted spawn).
- Reuses `createTroopZoneAtObject`'s own object resolution and zone construction unchanged — a
  zone discovered this way is indistinguishable from one placed in the editor or created by
  script. A Mission-Editor trigger zone always wins a name collision (refused with a `WARN`, never
  overwritten). `LGZ_`/`WPZ_`/`EXZ_` are unaffected — this widening is `TRZ_`-specific.

### Fixed — a troop zone anchored to a unit/group/static is now actually removed when its anchor dies (FEAT-TRZ-DYNAMIC-OBJECT-AUTODISCOVERY, ticket 02)

- **Behavior change for an existing zone**: a `linkedUnit`-anchored troop zone (a ship or ground
  vehicle created via `createTroopZoneAtObject`) previously froze at its last known position when
  its anchor died and stayed fully usable there forever — unlike the equivalent logistic zone,
  which was already removed outright. Troop zones now match that behavior: the zone is removed and
  its name freed for reuse.
- `CTLDZoneManager:onDead` (the existing `S_EVENT_DEAD` handler) now also matches a troop zone by
  its `_linkedUnit`/`_anchorUnitName`, not just a logistic zone by its direct unit-name key — this
  covers every unit/group-anchored troop zone, including a Mission-Editor Moving-Zone-anchored
  `TRZ_`, not only zones created by the scripted API.
- A **static**-anchored troop zone is instead watched via `CTLDStaticWatcher` (`isExist()`
  polling), wired directly into `createTroopZoneAtObject` — `S_EVENT_DEAD` is documented unreliable
  for static objects elsewhere in this codebase, so it can't be the removal signal for that case.
  See **ADR 0021** for why the mechanism differs by anchor kind.

### Added — dynamic troop/logistic zone changes refresh a grounded player's F10 menu immediately (FEAT-TRZ-DYNAMIC-OBJECT-AUTODISCOVERY, ticket 01)

- A troop zone (`createTroopZoneAtObject`, `createExtractZone`) or logistic zone
  (`registerFOBAsLogistic`, the existing dynamic-death removal) that appears or disappears while a
  player is already standing on the ground where it changed now updates that player's F10 menu
  right away — previously nothing refreshed until the player's next takeoff or landing.
- New `OnTroopZoneUpdated` event (`CTLDZoneManager`), mirroring the existing
  `OnLogisticZoneUpdated`, published on every dynamic troop-zone create/remove. `CTLDPlayerManager`
  subscribes to both and refreshes `refreshMenuSection`/`refreshRequestEquipmentSection` for every
  currently on-ground tracked transport player — no new proximity/geometry calculation, both
  functions already recompute the calling player's own zone membership internally.

### Changed — shared `CTLDAnchoredZone` base class removes anchor-logic duplication (FIX-ZONE-ANCHOR-DUPLICATION)

- Internal-only refactor, no behavior change: `getCenter()`/`isDynamic()`/`isAlive()` — previously
  implemented near-identically in both `CTLDTroopZone` and `CTLDLogisticZone` — now live once, in a
  new shared base class `CTLDAnchoredZone`, which both entity classes inherit from.
- `CTLDLogisticZone`'s internal fields `_dcsZoneName`/`_center` are renamed to `dcsName`/`center`,
  matching `CTLDTroopZone`'s existing naming — including the constructor's accepted key, now
  `dcsName` (was `dcsZoneName`; the one internal call site passing it was updated to match).

### Fixed — `TRZ_`/`LGZ_`/`WPZ_` zones register under their full name, closing an `aiZones` collision class (FIX-AUTODISCOVERED-ZONE-FULLNAME-KEY)

- **`TRZ_`/`LGZ_`/`WPZ_` zones (and the scripted `createTroopZoneAtObject` API) now register
  under their full name**, matching `EXZ_`'s existing convention — instead of a short name
  extracted by parsing (`TRZ_dropzone1_B_0_nil_0` used to occupy the key `dropzone1`). This closes,
  rather than merely detects (`FIX-AIZONE-NAME-COLLISION`, PR #88), the class of bug where an
  `aiZones` entry whose `dcsZoneName` happened to match that short key silently lost to it.
- **Breaking change, deliberate (see ADR 0020):** the seven public `CTLDZoneManager` accessors
  (`getTroopZone`, `setTroopZoneActive`, `changeRemainingGroups`, `activateWaypointZone`,
  `deactivateWaypointZone`, etc.) and their legacy wrapper equivalents
  (`ctld.activatePickupZone`, `ctld.changeRemainingGroupsForPickupZone`, etc.) now expect the
  zone's **full** name. A mission script calling one of these with the old short name will no
  longer find the zone. No backward-compatible fallback is provided — accepted because CTLD has
  not yet shipped a public stable release.

### Changed — the last 30 `luacheck` warnings resolved, CI ratchet reaches 0 (FIX-LUACHECK-REMAINING-WARNINGS)

- Internal-only cleanup, no behavior change: unused-variable removals (each verified
  side-effect-free before deletion), misleadingly-`_`-prefixed-but-actually-used parameter
  renames, shadowing fixes, line-wraps, a simplifiable negation, and a trivial empty-`if`
  inversion, across 9 `src/` files. One case (`CTLD_vehicle.lua`'s native-cargo bbox-exit
  detection, never implemented) is deliberately left as-is — suppressed inline, tracked as a real
  feature gap in `dev/roadmap.md` instead of silently deleted. `luacheck` reports 0 warnings for
  the first time; the CI ratchet ceiling drops accordingly (31 → 0).

### Changed — `legacy_api.lua` parameter names no longer carry a misleading `_` prefix (FIX-LEGACY-API-PARAM-PREFIX)

- Internal-only cleanup, no behavior change: every one of the 22 legacy wrapper functions'
  parameters is renamed to drop the codebase's "deliberately unused" `_` prefix, since every one of
  them is actually used (forwarded verbatim to the corresponding v2 manager call). Fixes 58 of the
  89 `luacheck` warnings quantified by `TOOLING-LUACHECK-CI-RATCHET`; its CI ratchet ceiling is
  lowered accordingly (89 → 31).

### Added — `EXTR_<name>` Mission Editor naming convention for extractable groups (FEAT-EXTR-GROUP-NAMING-CONVENTION)

- **A pre-placed group can now be made extractable by naming it `EXTR_<name>` in the Mission
  Editor**, with no `extractableGroups` config entry needed — the same authoring pattern already
  used for `TRZ_…` troop pickup zones. The existing explicit `extractableGroups` list keeps working
  unchanged; a group named both ways registers once (deduplicated union), so it never appears
  twice in the "Extract from field" F10 submenu. Scans RED, BLUE and NEUTRAL (covers a civilian
  group). Init-only, same as the explicit list — a group activated after mission start is not
  picked up.

### Added — `enableParachuteDrop`, a global switch ahead of `canParachuteDrop` (FEAT-PARACHUTE-DROP-GATE)

- **A new setting disables parachute dropping mission-wide** instead of requiring `canParachuteDrop`
  to be turned off on every aircraft type individually. `enableParachuteDrop` (default `true` — no
  behavior change for any existing mission) acts as a first-rank gate: when `false`, "Parachute
  Crates", "Parachute Troops"/"Parachute All" and "Parachute Vehicle" all disappear from the F10
  menu for every aircraft, regardless of that aircraft's own `canParachuteDrop`. See **ADR 0019**
  for why the gate is checked inline at the 5 existing call sites rather than through a new
  centralized mechanism.

### Fixed — a reoccupied unit no longer inherits the previous occupant's flight state (FIX-INAIR-DEBOUNCE-LEAK)

- **`CTLDPlayerManager`'s flight-state poller kept a per-unit debounce record after the player left
  it.** DCS reuses unit names across a mission; a new occupant of a slot whose previous occupant
  had taken off inherited that `confirmed` flight state, and the poller read the mismatch against
  the new occupant's real (ground) state as a genuine transition — debouncing it, then firing an
  unsolicited F10 menu rebuild about a second into the new occupant's slot. Closes
  [GitHub issue #156](https://github.com/VEAF/CTLD/issues/156). `_forgetPlayer` now clears the
  debounce record alongside the player registry entry it already clears, the same shared teardown
  path used by both the leave handler and the recovery sweep.

### Added — `ctld-tools` gains an `integer` field type for whole-number settings (FIX-CTLD-TOOLS-INTEGER-FIELDS)

- **A whole-number-only field can no longer be given a fractional value in `ctld-tools`.** Closes
  GitHub issue #157 (screenshot: `loadableGroups`' infantry-count field holding `6.01`). A real
  `integer` field type (ticket 01) enforces a whole-number step and rounds a typed decimal on
  edit, instead of the previous blanket `step="0.01"`/`step="any"` that accepted any decimal:
  - Scalar settings (ticket 01): `numberOfTroops`, `JTAC_LIMIT_BLUE`/`RED`, `AASystemLimitBLUE`/`RED`,
    `aaLaunchers`, `jtacLaserCodeMin`/`Max`, `JTAC_smokeColour_BLUE`/`RED`, `beaconTextSize`.
  - `loadableGroups`' per-template soldier/launcher counts (`inf`/`mg`/`at`/`aa`/`mortar`/`jtac`),
    `capabilitiesByType`'s onboard-capacity limits (`maxCratesOnboard`/`maxTroopsOnboard`/
    `maxWholeVehiclesOnboard`), `spawnableCrates.cratesRequired`, and `aiZones`' `troopStock`/
    `vehicleStock` counts (ticket 02).
  - Every legitimately continuous field (weights, distances/altitudes/radii, durations, the two
    multiplier factors) is unaffected and keeps accepting a decimal exactly as before.
  - `ctld-tools validate` now reports a `WARNING` for any of the above fields that already carries
    a fractional value — the safety net for a value that bypassed the editor entirely (a
    hand-edited YAML, or a config/catalogue predating this fix), not just fresh edits (ticket 03).
  - A `spawnableCrates` mixed-set entry's coalition (`side`) now uses the same RED/BLUE dropdown an
    ordinary crate already had, instead of a free-typed number (ticket 04).
  No engine (`src/CTLD_*.lua`) behaviour change — `CTLD_config_schema.yaml` only guides the
  authoring tool.

### Added — `EXZ_` extraction zones can be created by naming convention (FEAT-EXZ-AUTODISCOVERY)

- **A Mission Maker can create an extraction zone by naming a trigger zone**
  `EXZ_<name>_<flag>_<smoke>` in the Mission Editor, the same way `TRZ_`/`LGZ_`/`WPZ_` already
  work — no scripted trigger needed. `<flag>` (a DCS flag to increment) and `<smoke>` (a smoke
  colour) each accept the reserved word `nil` to mean "none", mirroring `TRZ_`'s own convention.
  The existing scripted `ctld.createExtractZone(...)` API is unaffected; the new discovery path
  converges on it, so a naming-convention zone and a scripted one are indistinguishable once
  created. See ADR 0016.

### Added — `ctld-tools` reads a mission's zones back and pre-fills AI-zone entries (FEAT-CTLD-TOOLS-AIZ-SYNC)

- **Every `dcsZoneName` field now autocompletes from the mission's real DCS trigger-zone names**,
  tracked via the same mission path the tool already uses for injection — killing the class of bug
  where a typo in a zone name only surfaced once DCS refused to start.
- **AI transport zones (`AIZ_`) get a recognised naming convention**
  (`AIZ_<name>_<coalition>_<P|D>_<cargoType-or-aiDropMode>`), scanned for on demand and on mission
  re-open: a matching zone with no `aiZones` entry yet gets one, pre-filled from its name; an entry
  whose zone has since been removed is proposed for removal, always with a confirmation recap,
  never silently. `troopStock`/`vehicleStock` are never part of the convention and stay yours to
  fill in either way. Tool-side only, never engine-level — see ADR 0017.
- **A pickup zone missing its stock table is now flagged in the editor** (⚠ on the zone heading and
  the field itself when troop pickup is disabled for want of `troopStock`; a calmer ⓘ when a
  vehicle zone has no `vehicleStock` and falls back to a physically-placed vehicle instead) — both
  zone-creation paths now also default `troopStock` to unlimited when cargo includes troops, and a
  matching `validate` `WARNING` catches a hand-edited config that bypasses the editor
  (FIX-CTLD-TOOLS-AIZ-STOCK-GAP).

### Added — a "configuration only" install mode avoids a double engine load (FEAT-CTLD-TOOLS-CONFIG-ONLY-INSTALL)

- A mission that already loads CTLD another way (a dev/CI setup, or a custom loader) can now ask
  `ctld-tools`' installer to write just the configuration — engine and beacon sounds left untouched
  — via a new checkbox next to **Install into mission…**.

### Changed — UH-1H realism fix; Mi-8MT whole-vehicle transport completed (FIX-UH1H-CAPABILITIES-REALISM)

- **UH-1H no longer claims whole-vehicle transport.** `capabilitiesByType.UH-1H.canTransportWholeVehicle`
  was `true`, contradicting the published documentation, which already states a Huey moves vehicles
  the crate way instead (no internal cargo bay for a whole ground vehicle). Requested by **a.lingo**
  for realism; a deliberate legacy-parity deviation, not a bug fix. `maxTroopsOnboard` raised from
  `8` to `10` to match the airframe's real troop capacity (legacy monolith hardcodes `8`).
- **Mi-8MT's own `canTransportWholeVehicle: true` was not actually functional** — `maxWholeVehiclesOnboard: 0`
  and no `maxVehicleWeight`/loadable-vehicle lists meant it could never load a vehicle in practice.
  Completed with a realistic external sling-load rating (`maxVehicleWeight: 3000` kg — not the
  13000 kg MTOW, which is the airframe's total takeoff weight, not its cargo lift capacity),
  matching `UH-1H`'s loadable-vehicle lists, and `maxWholeVehiclesOnboard` raised to `1`.
- The two live DCS regression scenarios that exercised AI whole-vehicle pickup/dropoff on the
  UH-1H (MT-08, MT-08B, MT-09) are migrated to Mi-8MT — the only other helicopter-category type
  with this capability (the other three survivors are fixed-wing).

### Fixed — a cancelled menu rebuild could still land on the next occupant (FIX-CANCELPENDING-URGENT-TIMER)

- **`ctld.MenuManager:cancelPending` cancelled the ambient rebuild but not the urgent one.** The
  ambient path stores its timer id and removes it; the urgent (debounced) path stored only a flag,
  so clearing the flag left the timer scheduled and it fired anyway. DCS reuses a numeric group id
  for the next occupant of a slot, so the rebuild could land on a **different player** 0.15 s into
  his flight — one unsolicited wipe-and-rebuild, which is the misfire ADR 0015 and the ambient/urgent
  split exist to prevent. Reported as [#152](https://github.com/VEAF/CTLD/issues/152).
- The urgent entry now carries its timer id, symmetrically with the ambient one, **and** doubles as
  the callback's claim on the group: the callback refuses to rebuild if the entry it finds is not
  its own. Either alone would cover the common case; together they hold even if
  `timer.removeFunction` misses.
- Worth noting for anyone reading the history: `cancelPending` only started being *reached* with
  the fix in #151 — before it, the player-leave handler raised before getting there on every slot
  and coalition change, which is exactly where a recycled group id comes from.
### Changed — a fighter pilot now gets the CTLD functions that concern him (FEAT-NON-TRANSPORT-PILOTS)

- **Recon works for any pilot, aircraft included — but with `addPlayerAircraftByType = false` a
  pilot absent from `transportPilotNames` had no CTLD menu at all**, so no recon either. A setting
  whose purpose is to reserve the *transport* menus for a named list was cutting every function
  that has nothing to do with transport. The whitelist now decides `isTransport` instead of
  deciding registration: such a pilot is tracked, gets a menu, and is built with
  `isTransport = false` **whatever his aircraft type** — a transport type off the list does not
  recover the transport menus through capability detection. The seventeen `isTransport` guards
  already inside the sections do the rest; no section needed a new gate. Closes
  [#150](https://github.com/VEAF/CTLD/issues/150).
- **Smoke opens to every pilot.** It drops at the player's own position and reads no cargo — marking
  a position from a fighter is exactly what it is for.
- **`List Beacons` opens to every pilot**, while `Drop Beacon` and `Remove Closest Beacon` stay
  transport-only. A beacon's frequency is navigation information.
- **`Check Cargo` is hidden from non-transport pilots**, since it could only ever report an empty
  hold. `JTAC Status`, `List active FOBs` and the minefield demining were already open and are
  unchanged.
- `CTLDPlayerManager` now subscribes to `S_EVENT_BIRTH` as a safety net: DCS can fire it before the
  event handler is registered, and a missed `PLAYER_ENTER_UNIT` left a player without a CTLD menu
  until the 30 s scan caught up.

### Removed

- `CTLDPlayerTracker` (~150 lines). It had never been instantiated since `CTLD_core.lua` was written
  on 2026-04-02: step 2 of the initialisation order documented in its own file was never wired, none
  of its four accessors was ever called, and the one comment claiming to consult it
  (`CTLDVehicleSpawner:_checkNativeLoading`) was corrected in #151. Its `S_EVENT_BIRTH` net — the one
  part worth keeping — moved into `CTLDPlayerManager`.

### Fixed — leaving a slot raised an error and left the player's F10 menu behind (FIX-PLAYER-EVENT-GUARDS)

- **Changing slot or coalition raised `attempt to call method 'getName' (a nil value)` and left
  the departing player's CTLD menu in place.** Reported from a live multiplayer session: DCS
  delivers `S_EVENT_PLAYER_LEAVE_UNIT` about a millisecond after releasing the unit, so
  `event.initiator` is present but carries no methods at all — a `if not unit` guard does not
  cover that. The handler aborted on its third line, so the player was never removed from the
  registry, the group's F10 menu was never torn down, and the pending-rebuild cancellation that
  protects the **next** occupant of a recycled group id never ran. Multi-crew aircraft were the
  visible casualty: the "is anyone left in this group?" count included players who had long since
  gone, so the menu was never torn down at all.
- Fixed with a new `ctld.utils.safeObjectName()` used by the **seven** handlers that read a name
  straight off `event.initiator` (`onPlayerEnterUnit`, `onPlayerLeaveUnit`, `onLand`, `onTakeoff`,
  `CTLDZoneManager:onDead`, `CTLDFOBManager:onDead`, `CTLDCoreManager:onAILand`) — enumerated from
  the event bridge's registration list, not sampled. The other six handlers already guarded
  correctly and are untouched. A released object comes in two shapes — one with no methods at all,
  one that still answers `getName()` and fails on everything else — and `onPlayerEnterUnit` and
  `onAILand` read `isExist()`/`getPlayerName()` outright, so those reads are now protected too.
- The player scan itself can no longer die: its pass runs under a protected call, so a raise inside
  one sweep no longer takes the 30 s reschedule with it and silently end the recovery for the rest
  of the mission.
- A guard alone would only have turned the error into a silent leak, so the 30 s player scan —
  which until now could only ever *add* — gained a reverse pass that forgets players whose slot no
  longer exists, is dead, or has gone back to AI, applying the same multi-crew rule as a clean
  departure. The event stays the fast path; the scan is the backstop.

### Fixed — a HAWK/Patriot crate could linger in the Unpack menu forever (FIX-AASYSTEM-NOCRATE-LINGERS)

- **After successfully assembling a HAWK or Patriot AA system, the F10 Unpack Crate menu could
  keep showing a crate as still available**, even though the system was already built. Root
  cause: `Hawk pcp`/`Hawk cwar` and `Patriot AMG` are marked `NoCrate = true` in their assembly
  templates ("always present, not a standalone crate") but deliberately still get an ordinary,
  individually-loadable `spawnableCrates` catalogue entry each (per
  `docs/developer/subsystems/aa.md`). `_assemble()`'s crate-collection loop counted a real ground
  crate found for one of these parts toward completeness, but its destruction loop unconditionally
  skipped every `NoCrate` part — so a real crate a mission maker or a confused pilot loaded for
  one of these parts was never destroyed and lingered forever, permanently listed as
  "assembleable" and permanently failing with "Cannot build … Missing …" if clicked again.
- Fixed generically in `CTLDCrateAssemblyManager:_assemble()`: a `NoCrate` part's destruction now
  destroys every real crate the collection loop actually found for it, bypassing the non-`NoCrate`
  "how many crates per system" arithmetic (which assumes a real per-system requirement that
  doesn't apply to an always-satisfied part). One change fixes both HAWK and Patriot; S-300's own
  `NoCrate` part ("TEL D") has no catalogue entry and was never affected.

### Fixed — a background menu refresh could fire the wrong F10 command (FIX-MENU-AMBIENT-REFRESH-RACE)

- **A transport parked on a pickup zone could ask for one thing on F10 and get another** —
  reported live: a C-130 on a TRZ requested "Load Standard Group" and instead triggered
  `Smoke > Red` at its own position. Reproduced twice against a live mission: `refreshMenuForGroup`
  wipes and rebuilds a group's whole F10 menu atomically on every call (by design), and a
  background refresh landing while the player is mid-navigation resolves their next click against
  the freshly rebuilt tree instead of the stale screen they're looking at. DCS exposes no way to
  know a player's menu is open, so the race can't be detected directly.
- Any refresh that isn't a direct, synchronous consequence of the group's own action (a background
  poll, a cross-player event fan-out) is now **ambient** by default: it wipes the menu immediately
  — so a click landing in the gap now resolves to nothing instead of the wrong command — then
  rebuilds it 4 seconds later. Refreshes reached synchronously from the group's own click, or from
  `onTakeoff`/`onLand`/the flight-state poller, remain immediate, detected automatically with no
  per-call-site tagging needed.
- Self-review before merge caught and fixed three more regressions the ambient default silently
  introduced: a freshly-joined player's first F10 menu appearance was itself delayed up to 4s
  (`buildMenu` is now wrapped so it always renders immediately — nothing was on screen yet, so
  there was never a race to protect against there); the same delay hit a player's own menu right
  after a successful hover-slingload or losing a crate to overspeed (now immediate — their own
  action, their own menu, no bystander risk); and a group leaving mid-ambient-wait could leave a
  stale pending-rebuild entry that DCS could later apply to an unrelated occupant reusing the same
  numeric group id (now cleared on last-crew-leave). Also hardened `runUrgent` itself: it now
  saves/restores the previous urgent group (instead of unconditionally clearing it) so a nested
  call can't demote an outer one back to ambient, and logs a raising callback instead of
  re-raising it — `onTakeoff`/`onLand`/the flight-state poller call it from inside their own
  unprotected `timer.scheduleFunction` callback, where an uncaught raise would have silently
  killed that recurring poller for every player.
- See **ADR 0015** for the full investigation, the two live reproductions, and the alternatives
  considered (and rejected) before this design.

### Fixed — CTLD.lua 2.0.0-rc8 did not load at all (FIX-BUILT-FILE-DOES-NOT-LOAD)

- **The released `CTLD.lua` aborted while loading**, two thirds of the way through its own main
  chunk. Reported against VEAF Tools 6.22.0, the first release to vendor rc8
  ([VEAF-Mission-Creation-Tools issue #957](https://github.com/VEAF/VEAF-Mission-Creation-Tools/issues/957)).
- Cause: the five scene files self-register during the main chunk, long before
  `ctld.initialize()`. `CTLDSceneManager:_init` logs as it does so, and `ctld.utils.log` read
  `ctld.gs("debugScreenLog")` unguarded — which the new `getSetting` guard (see below) rightly
  refuses at that point. The error, raised from the logger, killed the whole file.
- `ctld.utils.log` now guards that read with `pcall`, exactly as `CTLD_i18n.lua`'s `_activeLang()`
  already guarded its own very-early read. Logging is infrastructure: it is called *from*
  initialization, so it cannot require initialization to have finished. The `getSetting` guard is
  unchanged — it found a real defect. Screen-logging behaviour after init is unchanged.
- **For mission makers using VEAF Tools:** the symptom was much wider than CTLD. VEAF emits its
  loading trigger as one concatenated Lua chunk with CTLD ahead of the VEAF framework, so the
  raise took the framework down with it — a mission that booted, was playable, and had **no F10
  radio menu at all**. One `Mission script error` line naming CTLD was the only clue.
- Also added: a CI job that **loads the built `CTLD.lua`** under Lua 5.1 with the repository's DCS
  stubs and fails if it raises or comes up incomplete. Nothing executed the deliverable before —
  `lua-lint` checks `src/` syntax per module, `busted` loads a config first and never loads
  `src/scenes/`, and the build job only checked the file was non-empty. rc8 passed all three.

### Fixed — reading config before ctld.initialize() now fails clearly, not on arithmetic (FIX-CONFIG-NOT-LOADED-GUARD)

- **A CTLD manager touched before `ctld.initialize()` used to crash on an unreadable arithmetic
  error deep inside `src/`**, with a stack trace naming neither CTLD nor the missing
  initialization ([GitHub issue #125](https://github.com/VEAF/CTLD/issues/125)). Every setting
  read before init silently resolved to `nil`, and the first manager to do arithmetic on that
  `nil` (e.g. a refresh interval) is the one that crashed.
- `CTLDConfig:getSetting` — the sole real read path, everything in `src/` reads config through
  `ctld.gs`, which delegates straight to it — now refuses immediately with a message naming
  `ctld.initialize()`. `CTLD_i18n.lua`'s pre-init `tr()` tolerance (it already wraps its read in
  `pcall`, falling back to a default language) is unaffected — it catches the new explicit error
  exactly as it caught the old implicit crash.
- Fixed two review findings before merge: `CTLDConfig:load()` used to mark itself loaded before
  validating a malformed `ctld.configUser`, which could leave the new guard silently bypassed on
  an aborted load; and `tools/companion/asset_check.lua` now reports (instead of crashing on) the
  guard firing when the companion is loaded before `ctld.initialize()`.

### Fixed — the FM beacon pool was missing a third of its band (FIX-BEACON-FM-POOL-GAP)

- **`_buildFreqPools` capped the FM pool's tens digit at `0..5` instead of `0..9`**, leaving four
  gaps — `36.0–39.9`, `46.0–49.9`, `56.0–59.9`, `66.0–69.9` MHz — unreachable, including ordinary
  frequencies like 38.00 MHz. Inherited verbatim from legacy
  ([GitHub issue #127](https://github.com/VEAF/CTLD/issues/127)); confirmed as an artefact (a
  dead loop and a comment describing a never-implemented finer scheme sit right above the legacy
  generator), not a deliberate exclusion like VHF's real-world NDB skip list.
- The FM pool now holds all 460 steps from 30.0 to 75.9 MHz — 300 → 460 — with no gap. A
  frequency previously refused by `opts.frequencies` for landing in one of the four gaps is now
  granted normally.

### Added — troops can now be picked up at a built FARP (FEAT-FARP-TROOP-PICKUP)

- **New `troopPickupAtFARP`** (default `true`) and **`farpTroopPickupRadius`** (default `150` m,
  independent of the FOB's own radius). A built FARP — any of the three built-in scenes:
  `farpScene`, `FARP Alpha`, `Countryside FARP` — now registers a troop pickup zone the moment its
  scene completes, discovered through the same `CTLDZoneManager` machinery as a Mission-Editor
  `TRZ_…` zone or a built FOB. Follows directly from `FIX-FOB-TROOP-PICKUP`: reuses
  `registerFOBAsTroopZone`/`unregisterTroopZone` as-is.
- Unlike a FOB, a FARP registers as a real DCS airbase, so its destruction is detected natively
  (`Airbase:isExist()`) via the existing `CTLDStaticWatcher` — already used for this exact object
  class by the recon FARP-detection code — rather than a new bespoke manager. The zone disappears
  the moment DCS considers the FARP destroyed.
- Found in review: packing a `Countryside FARP` back into crates (`enableFARPRepack`) now removes
  its troop pickup zone explicitly, before the pack destroys the FARP's objects, instead of
  depending on an unverified DCS behavior to eventually notice.

### Fixed — troops can now actually be picked up at a built FOB (FIX-FOB-TROOP-PICKUP)

- **`troopPickupAtFOB` (default `true`) had no effect in-game.** It set a per-FOB flag read only
  by `CTLDFOBManager:isInFOBTroopZone`, which nothing in the F10 "Load Troops" menu or pickup
  logic ever called — that path only consults `TRZ_…` zones. Legacy fully wired the equivalent
  check; this was an undeclared parity regression, invisible to every test level.
- A deployed FOB now also registers a real troop pickup zone, discovered through the same
  `CTLDZoneManager` machinery as any Mission-Editor-placed `TRZ_…` zone — no new menu code, no
  new config. Radius reuses the existing `fobTroopPickupRadius` (150 m default, matching legacy),
  stock is unlimited (matching legacy). The zone is removed when the FOB is destroyed, same as
  its logistic zone.
- Found in review: `registerFOBAsLogistic`/`registerFOBAsTroopZone` now refuse (with a `WARN` log)
  to overwrite an existing zone sharing the FOB's name, matching the collision guard
  `createExtractZone`/`createTroopZoneAtObject` already had — a Mission-Editor zone can no longer
  be silently clobbered by a same-named FOB. The F10 "Load from …" entry for a FOB-sourced zone
  also shows the FOB's own name instead of a fabricated `TRZ_…` prefix.

### Added — a scripted way to add a pickup troop zone on any named object (FEAT-TROOP-ZONE-SCRIPTED-API)

- **The only script-callable troop-zone constructor, `createExtractZone`, never set a pickup
  stock** — it could count an extraction but could never produce a "Load Troops" F10 entry. There
  was no way to add a `TRZ_…`-equivalent pickup zone at runtime on something that doesn't exist yet
  when CTLD initializes (a scene-built FOB, a spawned FARP, a ship).
- **`CTLDZoneManager:createTroopZoneAtObject(objectName, trzName)`** adds one, on any named DCS
  object: a Mission Editor trigger zone, a unit, a static, a group, or an airbase/FARP. `trzName`
  is a full `TRZ_<name>_<coalition>_<stock>_<flag>_<target>` string, parsed by the same convention
  already used for editor-placed zones — coalition, pickup stock, extraction flag and win-target
  all come from it, no new syntax. The new zone anchors to the resolved object when it can move (a
  Moving Zone via `dcsName`, a unit/static/group via `linkedUnit`); an airbase/FARP match stays
  fixed. Removing it needs no new function: the existing `removeExtractZone` already clears any
  troop zone by name.
- `CTLDZoneManager._parseTRZ` promoted to public `parseTRZ` — no behavior change, just reused by
  the new entry point.

### Added — a scripted beacon can be placed on a requested frequency (FEAT-BEACON-REQUESTED-FREQS)

- **`CTLDBeaconManager:createAtPoint` drew all three frequencies at random**, with no way for the
  caller to ask for one. A mission that *briefs* a frequency — an FM channel given to a helicopter
  crew, a NDB printed on a kneeboard — could only read back whatever the pool picked and tell the
  pilots afterwards.
- **`opts.frequencies`** now takes any subset of `{ vhfKHz = 250, uhfMHz = 251, fmMHz = 40.5 }`.
  Bands left out keep drawing at random, so every existing call — `dropBeacon`, `createAtZone`, and
  a caller passing only `name` / `isFOB` / `batteryMinutes` — behaves exactly as before. An absent or
  empty table is today's behaviour.
- **The unit is in the key name.** A mission maker reads VHF off a kneeboard in kHz and UHF/FM in MHz
  — which is also what `CTLDBeacon:freqText()` prints — while the module stores Hz. Each band's range
  (`200–1250` kHz, `220–398.5` MHz, `30–75.9` MHz) is narrow enough that no value expressed in Hz,
  nor in kHz where MHz was meant or the reverse, falls inside any band, so the range check *is* the
  unit check. A fractional request is rounded to the nearest Hz, because `45.2 MHz` has no exact
  double and the pool holds `45200000` exactly.
- **A request that cannot be granted refuses the whole call** — `nil` plus a reason string, nothing
  spawned, no frequency consumed, no beacon counter bumped. Falling back to a random pick with a
  warning was rejected: a beacon answering on a frequency other than the briefed one is invisible to
  the mission maker (the kneeboard still says 250 kHz) and inaudible to the pilot who tuned it.
  Four cases:
  - an **unknown key** (`vhf = 250` instead of `vhfKHz = 250`) — otherwise a typo quietly gets a
    random frequency, the exact failure this option exists to remove;
  - a value **outside the band** — the shape a unit mistake takes;
  - a value in range but **absent from the pool**: off its step grid, or one of the real-world NDB
    frequencies `_ndbSkip` withholds because a map beacon already occupies it. Granting it would
    break the pool's one invariant — every frequency in circulation came out of the pool, and
    `_freeFrequencies` puts all three back — so an off-grid frequency would be *added* to the pool on
    removal and later drawn at random for another beacon;
  - a value the pool holds but a **live beacon already uses** — the collision the pool exists to
    prevent, which also corrupts the bookkeeping: removing the first of two beacons sharing a
    frequency returns to the free pool a frequency the second is still transmitting on.
- Validated before anything is consumed: `_resolveFreqRequest` checks the whole request and returns
  the granted entries with their index in the free pool without mutating it, so a refusal on the
  third band cannot leave the first two consumed. `_pickFreq` and the new `_takeFreq` share the one
  place a frequency leaves the free pool.
- `createAtZone`, `dropBeacon` and the legacy `ctld.*` wrappers are untouched — nobody on those paths
  is holding a briefed frequency.

### Fixed — a failed beacon spawn no longer keeps its three frequencies (FEAT-BEACON-REQUESTED-FREQS)

- `createAtPoint` drew the three frequencies before spawning and, when the spawn failed, returned
  without giving them back — they stayed in the used pools until the recycle threshold. Invisible
  while every frequency was random; with a requested frequency it would tell a caller retrying the
  same request that its own frequency is already used by a beacon that does not exist. The three are
  now returned to their free pools on that path, which also gains a reason string
  (`nil, "beacon spawn failed"`). The orphaned DCS groups a partially-failed spawn leaves behind are
  a separate, pre-existing problem and are untouched.

### Fixed — 225 superseded `-- STALE:` lines purged from the dictionaries (FIX-I18N-PURGE-SUPERSEDED)

- **A revived key kept its dead line**: `FIX-I18N-STALE-COMMENT-PARSING` brought 56 keys back by
  appending fresh live lines at end of file, leaving the `-- STALE:` lines they supersede in place.
  225 keys across the four dictionaries existed twice — `"HAWK Launcher"` was both
  `CTLD_i18n_en.lua:78` (commented, inert) and `:596` (live). Inert at runtime, but a translator
  who opens the file, finds the first occurrence and edits it never sees their work render.
- **`generate_i18n_dicts.ps1` gains a third category** next to `MISSING` and `STALE`:
  **`SUPERSEDED`** — a key carried by both a commented and a live line. Reported in dry-run,
  the commented line deleted under `-Apply`. Fixed in the generator rather than by a one-shot
  script, so the duplicates cannot come back the next time a key is revived.
- Applied: **66 EN + 66 FR + 59 ES + 34 KO lines removed**, 303 live keys per dictionary unchanged.
  Audited first — 218 of the 225 pairs held an identical value, 7 an older wording the live line
  had already replaced, and **none** had an empty live value against a translated commented one, so
  no translation was lost.
- **The 582 genuinely dead commented lines stay** (keys with no live counterpart): that archive is
  what let PR #119 recover the FR/ES/KO translations of the 56 revived keys instead of
  re-translating them from scratch.
- No `translation_version` bump for a purge — the version signals a dictionary lagging behind EN in
  *content*, and removing inert comments moves no translation.
- See `.backlog/FIX-I18N-PURGE-SUPERSEDED/`. No ADR — cleanup plus a generator rule, not a design
  trade-off.

### Fixed — remaining KO/ES i18n debt from the revived stale keys repaid (FIX-I18N-DEBT-REPAYMENT-2)

- **22 KO + 7 ES entries translated**: genuine debt among the 56 keys `FIX-I18N-STALE-COMMENT-PARSING`
  revived — never translated even before that bug, not part of it. `CTLD_i18n_en.lua` and
  `CTLD_i18n_fr.lua` were already complete after that fix.
- `FARP / FOB` added to KO's and ES's `__keep_en` block (acronym, no translatable content) —
  the same mechanism already used for `JTAC`, `CTLD`, etc.
- No tooling changed, translation content only. `pytest tools/build/` 24/24 green (unchanged);
  `generate_i18n_dicts.ps1` dry-run reports `OK` on all four dictionaries.

### Fixed — 56 i18n keys wrongly marked stale, losing their FR/ES/KO translations (FIX-I18N-STALE-COMMENT-PARSING)

- **The i18n tooling's dictionary parser matched a `-- STALE:`-commented line the same as a live
  one** (`tools/build/i18n_dict_utils.py`'s `parse_dict`/`parse_keep_en`, `generate_i18n_dicts.ps1`'s
  `Get-DictKeys`, and `translate_i18n.py`'s `_apply_translations` all shared the same comment-blind
  regex). Fixed: all three now skip any line starting with `--`.
- **Consequence discovered while fixing it**: 56 keys — every HAWK/BUK/KUB/NASAMS/Patriot/S-300 AA
  system component label, several crate/smoke/vehicle F10 menu labels, and the `Infantry`/`Air
  Defense (AA)`/`Ground Vehicles`/`Helicopters`/`Aircraft`/`Ships`/`FARP / FOB` category labels —
  were incorrectly marked `-- STALE:` in **every dictionary including English**, most likely predating
  `generate_i18n_dicts.ps1`'s config-YAML `desc:`/`name:` scan (these keys are referenced there, not
  via a `ctld.tr()` call, so an older version of the script would never have seen them as in use).
- **In-game symptom**: those labels rendered **in English instead of the active language** in FR, ES
  and KO — the AA system component names, several crate/smoke/vehicle F10 entries and the category
  headers. **English itself was unaffected.** `ctld.i18n["en"]["HAWK Launcher"]` and 55 others were
  indeed `nil`, but `ctld.tr()` falls back *active language → EN → the key itself*, and the key **is**
  the English text, so a missing entry renders as correct English rather than as blank or broken
  text (and nothing reads `ctld.i18n[...]` directly outside the i18n module to bypass that chain).
  This is exactly the symptom originally reported: F10 entries staying untranslated in Korean.
- **Fixed for real**: `generate_i18n_dicts.ps1 -Apply` re-run with the corrected parser revives all
  56 keys (EN gets its own text back automatically). The FR/ES/KO translations that were sitting
  inert in the old commented lines were manually recovered into the freshly-revived entries rather
  than lost or re-translated from scratch. Genuinely new stubs (7 category labels in KO/ES, and 15
  labels in KO that were never translated even before this bug) are left empty, ready for a future
  translation pass.
- No change to `MISSING`/`STALE` classification rules — only to how "present in a dictionary" is
  determined. `check_i18n_diff.py` needed no code change (inherits the fix via the shared parser).
- See `.backlog/FIX-I18N-STALE-COMMENT-PARSING/`. No ADR — a bug fix, not a design trade-off.

### Added — Claude Code CLI as a local i18n auto-translate fallback (TOOLING-I18N-CLAUDE-CODE-TRANSLATE)

- **`translate_i18n.py` no longer requires `ANTHROPIC_API_KEY`** to auto-translate empty i18n
  stubs during a local `merge_CTLD.ps1` build. When the key is absent, it now falls back to the
  Claude Code CLI (`claude -p`), authenticating via a Claude Code subscription instead — the
  existing API-key path is unchanged and stays first-priority whenever the key is set.
- Model pinned to `claude-haiku-4-5-20251001` on the CLI call too, matching the API path's
  deliberate cheap/fast choice rather than inheriting the session's default model.
- No pre-flight check for CLI/session availability — a failure is caught by the same non-blocking
  handling already used for API errors, with a combined warning naming both ways to enable
  auto-translation when neither is available.
- Two Windows-specific bugs fixed during manual verification: `subprocess` does not resolve
  `claude`'s `.cmd` shim via `PATHEXT` without `shell=True` (now resolved via `shutil.which`
  first), and the prompt is now passed via stdin rather than as a CLI argument (a `.cmd` shim's
  argument handling mangled the multi-line, JSON-punctuated prompt otherwise). Also strips the
  markdown code fence Claude sometimes wraps its JSON response in despite being asked not to.
- No change to `merge_CTLD.ps1`, `generate_i18n_dicts.ps1`, `check_i18n_diff.py`, or the
  `i18n-guard` CI job — CI never auto-translates (ADR 0013), and the guard only inspects
  dictionary content, never the mechanism that produced it.
- See ADR 0014.

### Fixed — pre-existing KO/ES i18n translation debt repaid (FIX-I18N-DEBT-REPAYMENT)

- **`CTLD_i18n_ko.lua` and `CTLD_i18n_es.lua` had 93 and 78 empty entries** respectively on
  `develop` — F10 menu entries silently falling back to English for Korean/Spanish Mission Makers.
  Follow-up repayment lot promised by `FIX-I18N-DICT-GUARD` (ADR 0013).
- **70 live entries translated per language** (the same set for both — every key still referenced
  by a current `ctld.tr()`/config-YAML call). The remaining 23/8 empty entries counted at
  `FIX-I18N-DICT-GUARD`'s merge were `-- STALE:` in `CTLD_i18n_en.lua` (no longer referenced
  anywhere in `src/`) — repaying dead keys would help no one, so they were left alone.
- **`JTAC` and `%1 [%2] %3.` added to each dictionary's `__keep_en` block**: a sigil and a
  placeholder-only string respectively, neither translatable — the existing sanctioned mechanism
  for "intentionally kept as English", already used for `CTLD`, `MLRS`, etc.
- No tooling changed: `translate_i18n.py`, `i18n_dict_utils.py`, `check_i18n_diff.py` and the
  `i18n-guard` CI job are untouched. Translation content only.

### Fixed — CI now catches untranslated i18n menu entries before merge (FIX-I18N-DICT-GUARD)

- **`translate_i18n.py`'s stub detection was broken since it shipped**: it only recognised a
  non-EN dictionary value identical to the English text as "untranslated" — never an empty
  string, which is exactly what `generate_i18n_dicts.ps1 -Apply` writes for a freshly-added key.
  So a new `ctld.tr()` string was never picked up for translation, with or without
  `ANTHROPIC_API_KEY` set locally. Fixed: an empty value is now also treated as a stub.
- **New CI job `i18n-guard`** (diff-scoped against the PR base, same shape as `changelog-guard`):
  fails a PR that introduces an i18n key missing from any of the four dictionaries
  (`CTLD_i18n_en/fr/es/ko.lua`, unconditional — no bypass), or that leaves a *newly introduced*
  non-EN entry empty (bypassable via the `skip-i18n` label, for contributors without local
  `ANTHROPIC_API_KEY` access). Does not retroactively block on pre-existing untranslated entries.
- **New `tools/build/check_i18n_diff.py`** + shared parser `tools/build/i18n_dict_utils.py`
  (extracted from `translate_i18n.py`, now reused by both scripts).
- Out of scope here: the 91 `CTLD_i18n_ko.lua` and 76 `CTLD_i18n_es.lua` entries already empty on
  `develop` — a follow-up lot repays that debt; this guard only prevents it from growing further.
- See ADR 0013.

### Fixed — field-extracted troop count now reflects casualties (FIX-FIELD-EXTRACT-CASUALTIES)

- **Extracting a dropped troop group from the field now counts live survivors**, not the
  headcount frozen at deploy time. Ten troops dropped, three killed, seven re-embarked —
  matching the legacy monolith's live-unit-count behavior instead of the undeclared deviation
  where the original deploy count was returned regardless of losses. Cosmetic mortar-servant
  units (`SVNT_*`) stay excluded from the count; the mortar unit itself is always counted.
- **A dropped group reduced to zero real troops** (mortar operator dead, servant still
  standing) is no longer offered for field extraction.
- **The "Extract from field" F10 menu now shows each group's current troop count**, e.g.
  `Extract: Bravo (7 troops)` or `Bravo (7 troops, 25m)` in the multi-group submenu — letting a
  pilot choose which group to extract based on what it will actually cost in capacity.
- **`onUnitDead` now actually fires.** It was registered on the DCS event bridge as a raw
  `S_EVENT_DEAD` handler but written to expect a plain unit name, so it never matched a real
  dead unit in a live mission — silently disabling both its own bookkeeping and JTAC
  deregistration-on-death, which depends on it. Fixed to unwrap `event.initiator`, matching
  every other bridge-registered death handler in the codebase. A group that loses its last real
  trooper while a mortar servant survives is now despawned reactively at that moment.

### Added — beacon sounds a Mission Maker can choose (FEAT-CUSTOM-BEACON-SOUNDS)

- **`ctld-tools` can install your own beacon sound.** The two sound settings (`radioSound`,
  `radioSoundFC3`) are no longer free-text boxes naming a file the tool never installed: each gets
  a **Default / Custom** picker, and a chosen `.ogg` is written into the `.miz` with its resource
  key and preload trigger, exactly like the bundled ones. The file is checked for an `OggS`
  signature when picked — a renamed `.mp3` would play nothing in DCS.
- **A custom sound travels in the mission.** Reopening an installed `.miz` recovers it, so the
  mission can be reconfigured and reinstalled on another machine after the original file is gone.
  A configuration saved as `.yaml` carries only the name, so reopening one asks for the file again
  and blocks installation until it is supplied (unless the target mission already holds it).
- **Schema:** a sound chosen through the tool enters the mission under a reserved name
  (`CTLD_beacon_custom.ogg` / `CTLD_beaconsilent_custom.ogg`) — see ADR 0012 — with the name it had
  on disk kept as a label (`radioSoundOriginalName`, `radioSoundFC3OriginalName`, schema-only, so no
  existing configuration reports a missing setting). Typing a file name by hand is unchanged and
  still supported for a sound added through the Mission Editor.

### Fixed — F10 menu duplication and multi-crew menu loss (FIX-MENU-DOUBLE-MULTICREW)

- **F10 menu no longer duplicates** when a second crew member joins a multi-crew aircraft
  (e.g. CH-47 copilot entering after the pilot). `ctld.Menu` now tracks live top-level DCS
  handles in a dedicated `_activeHandles` list independent of the logical tree. The cleanup
  pass in `refreshMenuForGroup` uses this list, so it is never disrupted by a `buildMenu`
  tree reset.
- **CTLD menu survives a crew-member leave** in multi-crew groups. `onPlayerLeaveUnit` now
  defers the full DCS menu teardown until the last tracked player in the group leaves;
  remaining crew members keep their menu.

### Changed — FOB "All crates" and crate-count indicator in Request Equipment (UX-FOB-ALLCRATES-CRATE-COUNT)

- **FOB scene now exposes an "All crates" entry** in Request Equipment. The `showSets = false`
  flag was removed from `fobScene.crate`; with `cratesRequired = 3` and `enableAllCrates = true`
  (default), the auto-generated "FOB Crate (x3) - All crates" entry now appears, letting the
  pilot request all 3 crates in one click — consistent with every other multi-crate equipment.
- **Every Request Equipment entry now shows `(xN)`** where N is the number of crates required.
  The suffix is always displayed (including `(x1)` for single-crate items) so pilots can plan
  their sortie without consulting external documentation.

### Fixed — parachuted troop groups no longer collide on name (FIX-PARACHUTE-GROUP-NAME-COLLISION)

- **Two troop groups loaded from the same template no longer destroy each other on parachute
  landing.** `parachuteTroops` spawned the DCS ground group and its units under the raw config
  template name (e.g. "Standard Infantry"), so a second group from the same template landed under
  an identical name — and DCS's `coalition.addGroup` destroys/replaces any existing group spawned
  under an already-used name, silently deleting the first group the instant the second one landed.
  Group and unit names are now suffixed with the project's existing unique-id generator (the same
  pattern already used by every other spawn path), and the internal tracking that lets a dropped
  group be field-loaded back onto a transport is now keyed off the resolved unique name instead of
  the colliding template name. Player-facing messages are unaffected.

### Fixed — AA system unpack bugs: stale menu and overlapping units (FIX-AASYSTEM-UNPACK-BUGS)

- **F10 unpack menu now refreshes after assembly.** `_assemble()` previously called `CTLDCrate:destroy()` directly,
  bypassing `CTLDCrateManager`, so `OnCrateCleared` was never published and the unpack submenu stayed visible for
  nearby pilots even after the system had spawned. Crates are now consumed via `CTLDCrateManager:destroyCrate()`,
  which publishes the event and triggers the existing `_refreshNearbyPlayers` mechanism.
- **AA system parts no longer overlap when spawned.** For template parts with `amount > 2`, the arc-step formula
  distributed units across the full circle instead of within their reserved arc segment, causing the S-300 TEL D
  (NoCrate, amount=2) to spawn on top of the Big Bird SR. The step is now `arcSegment / partAmount` where
  `arcSegment = 2π / partCount`.

### Tooling — the sound preload is silent, and the README matches the product (FIX-PRELOAD-AND-INSTALL-DOCS)

- **The beacon-sound preload no longer plays to everyone.** The trigger `FIX-INSTALL-SOUND-ORPHANS`
  added used `a_out_sound`, so every player connected at mission start heard a beacon tone. It now
  uses `a_out_sound_c` addressed to a country the **mission does not declare** — the idiom this
  repository's README has always documented for a hand-made install ("pick an unused country like
  Australia so no player hears them"), and which 1274 actions across 491 real missions use. The
  country is chosen per mission rather than fixed, because addressing it to one the mission *does*
  use brings the noise straight back.
- **Windows unblock instructions**, in the README, the mission-maker guide (EN + FR) and the release
  skill: `ctld-tools.exe` is unsigned, so SmartScreen stops it on a first run and the way past it
  (**More info** → **Run anyway**, or **Properties** → **Unblock**) is not discoverable.
- **The README is back in sync.** It documented `ctld.yamlConfigDatas` — a name absent from the whole
  repository — and `_cfg.settings[...]`, the configuration model ADR 0011 replaced, and its
  installation section predated `ctld-tools` entirely. Rewritten as an entry point that links the
  published guides instead of duplicating them.

### Tooling — installed beacon sounds survive the Mission Editor, and a mission can be opened (FIX-INSTALL-SOUND-ORPHANS)

Two defects reported by **Zip** while using the `2.0.0-rc4` exe on a real mission. In both cases the
capability shipped and the mission never saw it.

- **The beacon sounds vanished.** The installer wrote both `.ogg` files into `l10n/DEFAULT/` and
  declared neither, because a `.ogg` needs no resource key to be *played* — the engine passes a name
  to `radioTransmission`. It needs one to *survive*: the Mission Editor rebuilds the archive from its
  own model when it saves and drops any file no trigger refers to, leaving silent beacons and nothing
  to explain them. Each sound now gets a stable resource key and a MISSION START `a_out_sound`
  reference — the preload idiom of the VEAF mission set (646 occurrences across 491 missions,
  including this repo's own test mission), copied verbatim rather than invented. It runs before anyone
  is in a cockpit, so nobody hears it.
- **No way to open a `.miz`.** Reading a configuration back out of a mission shipped in rc4, but the
  open dialog filtered on `*.yaml *.yml` and the button read "Open a config **file**…", so no mission
  was ever listed — reachable only by switching the picker to "All files", which nothing announced.
  The dialog now defaults to a filter covering both, and the button says **Open config or mission…**

### Tooling — the unit suite no longer depends on the order its specs run in (FIX-SPEC-ISOLATION)

Running `tests/ci/unit/` in reverse filename order failed **29 tests**; it now passes in both
directions (1064 / 1064). That mattered because busted takes the order the filesystem gives — a
directory hash on Linux, not stable between runs — so "which spec ran first" was luck, and a suite
that is green today could fail tomorrow without a line changing.

Three distinct leaks, only one of which was a missing `after_each`:

- `troop_manager_spec` set `capabilitiesByType` to nil and walked away — all 29 failures were specs
  reading it afterwards. New helper `tests/ci/helpers/settings.lua`: `borrow` a setting for the
  duration of a spec and get the previous value back, absent keys included.
- `jtac_drone_globals_spec` **did** restore its setting, but had already fed it to
  `_processSpawnableCrates`, leaving `CTLDCrateManager` holding a catalogue built from test data.
  Restoring a value is not enough once a singleton has consumed it.
- The local runner (`tools/lua-test/`) ran `after_each` outermost-first, where busted runs it
  innermost-first. Nested borrow/restore only nests correctly that way round, and the reverse run is
  what exposed it — a bug in the tool that checks the tests.

The runner's README now carries the reverse-order command as the way to check isolation, and both
traps above, since neither is guessable from the symptom.

### Tooling — the tool knows its version and links the matching documentation (FEAT-TOOL-VERSION-AND-DOCS)

**One source of truth.** `ctld-tools` reports `ctld.VERSION` — read from the engine it bundles, or
from `src/CTLD_config.lua` in a checkout — instead of a number maintained by hand. `pyproject.toml`
still said `0.1.0` and the API declared `version="2.0"` as a literal, while CTLD was at 2.0.0-rc3.
`ctld-tools --version` prints it, `payloads` shows it, `/api/version` serves it, and the release
smoke-check asserts the exe prints the version being released.

**The documentation is now published per version.** A `published-v*` tag deploys that version's pages
with `mike`: a **stable** also moves the `latest` alias, a **pre-release does not** — the same
discipline `release.yml` applies to the `published-latest` download pointer, for the same reason (an
rc must not become what a newcomer reads by default). The two deploy paths are serialised, because
`mike` rewrites `gh-pages` and a tag push can land while a `develop` push is still writing.

**The help panel links to the documentation of the version you are running**, deep-linked to the
pages that matter — getting started, every setting, zones, and the v1 migration guide — and shows the
CTLD version, which is what a Mission Maker quotes when reporting a problem. Until a stable is
tagged, any `-rc` resolves to the `dev` pages: honest today, correct by itself the day versioned
documentation exists, with no code change.

If the version cannot be read the tool still starts: the panel hides it and the links fall back to
`dev`. A tool that refused to boot because it could not name itself would be worse than one that says
less.

### Tooling — every release will say how to install CTLD (CHORE-RELEASE-INSTALL-NOTES)

A release page lists several assets and says nothing about what to do with them; someone arriving
from a forum link has to guess which file matters. The `release` skill now requires the notes to
**open** with an installation section — download `ctld-tools.exe`, run it, install into your `.miz` —
and carries the wording as a template so a release cannot ship without it by forgetting to think
about it.

Two rules travel with the template: the exe is named as the **only** file needed, the other assets
belonging to the manual path one sentence lower; and it links to the documentation rather than
duplicating it, since a section that grows becomes a second copy that will contradict the first.

Written last of the three install lots, on purpose: it describes the journey the other two built.

### Added — one button installs CTLD into a mission (FEAT-ONE-CLICK-INSTALL ticket 04)

**Download `ctld-tools.exe`, run it, pick your `.miz`.** That is now the whole installation: the
tool carries the engine and the beacon sounds, and writes them, the configuration and the two
MISSION START triggers into the mission. What used to be five manual steps — fetch `CTLD.lua`, fetch
two `.ogg` from the repository, drop them in the archive, add a trigger, then run the tool for the
configuration — is one action.

The action is called **Install into mission…** rather than *Inject the configuration*, because it
does more than it used to and a Mission Maker who reads "configuration" will not believe their engine
got installed. It reports what landed in the archive — engine version, files, triggers, how many
settings differ from the defaults, and whether a previous install was replaced — so the result is
verifiable without opening the `.miz`.

The mission-maker guide leads with that journey in both languages. The manual path is documented too,
as the alternative rather than the default, and it is the one that keeps the warning about adding the
`.ogg` by hand — a requirement that had been stated on the `radioSound` setting, where someone using
the tool had no way to know it no longer applied to them.

### Fixed — CTLD's interface language can be set from the tool (FIX-TOOL-I18N-LANG)

Reported by **FullGas**: there was no way to choose CTLD's language in `ctld-tools`. Neither the
engine nor the schema was at fault — `CTLD_i18n` resolves it through `ctld.gs("i18n_lang")`, and the
schema declares it with `default: en` and `choices: [en, fr, es, ko]`. The app never showed it because
it lists **catalogue** keys, and this is the only setting of ~150 deliberately absent from the
catalogue: a scalar there would make it a *parameter* under ADR 0011 Addendum 1, so the completeness
rule would demand it and every configuration written for rc1–rc3 would report a missing setting at
mission start.

A regression from the TUI → web app move: the TUI listed schema keys, and the schema comment still
says its default is there to "surface it in the TUI picker". Fixed by offering the settings the schema
declares with a default that the catalogue does not carry — exactly one today — rather than by
cataloguing this one. Setting it writes it to `mm_facing`, where a Mission-Maker-facing setting
belongs.

### Tooling — the tool opens a mission and edits the configuration it carries (FEAT-ONE-CLICK-INSTALL ticket 03)

Once a mission is installed, the `.miz` is where its configuration lives. `ctld-tools` can now read
it back: opening a `.miz` works like opening a `.yaml`, and the tool remembers which mission it came
from.

**Both storage shapes are read**, which matters more than it sounds. Missions installed by rc1–rc3
carry the whole snapshot inside a trigger, not as a file; without that path a Mission Maker opening
last month's mission would be told there is no configuration in it — while their settings sit right
there, unreachable — and would have to redo them by hand.

The extraction is the inverse of the embed, deliberately: `wrap` picks the Lua long-bracket level
from the content (`[[`, `[=[`, `[==[`…), so a fixed pattern would read `[[` correctly and then
truncate a `[==[` snapshot at the first `]]` inside its own YAML. Pinned by tests on the payloads
that break a naive regex — `]]`, `]==]`, `]=]` and `--` inside the configuration.

A mission with no CTLD configuration is not an error: it is what a first install looks like.

### Tooling — the tool installs CTLD into a mission, not just its configuration (FEAT-ONE-CLICK-INSTALL ticket 02)

`ctld_tools.install.install()` writes everything a mission needs into the `.miz`: the engine, both
beacon sounds, the configuration, and the two MISSION START triggers that load them —
**configuration first**, because the engine reads `ctld.configUser` as it loads.

The plumbing was read out of VMCT's mission builder rather than guessed at, and it settled the
question the ticket left open. A **script** needs an entry in `l10n/DEFAULT/mapResource` mapping a
resource *key* to its file name, because `DO SCRIPT FILE` names a key and never a path. A **sound**
needs no entry at all: the engine plays it by name through `radioTransmission`, so presence in
`l10n/DEFAULT/` is the whole requirement.

Re-installing replaces: triggers (matched by comment), resource-map entries and files are all
overwritten, and a `.miz` installed twice holds one member per name — a zip may legally carry
duplicates and DCS reads whichever it finds first, which would make a re-install look like a no-op.
A mission's own resource map survives: we add our two keys, we do not own the file.

The trigger machinery `inject_userconfig` had is now shared (`rebuild_triggers`), and the inline path
stays for the missions rc1–rc3 injected in that shape.

Not wired to the tool's button yet — that is ticket 04, with the documentation.

### Tooling — the exe carries the engine and the beacon sounds (FEAT-ONE-CLICK-INSTALL ticket 01)

Groundwork for the new install journey — download `ctld-tools.exe`, run it, done. The exe now bundles
`CTLD.lua` and both `.ogg` alongside the catalogue and the schema it already carried (three more
`--add-data` entries; the exe grows about 7%). Bundled rather than downloaded on purpose: an exe then
installs the engine of *its own* release and nothing else, and it works with no network.

**`beacon.ogg` and `beaconsilent.ogg` are now release assets.** They were repo-only, under `assets/`,
while the documentation states a mission needs them or its beacons are silent — so the manual install
could not be completed from the release page alone. That gap is closed for the manual path too,
independently of the tool.

One resolver for all four payloads (`ctld_tools/resources.py`, moved out of `ctld_tools/web/` since
the CLI was already importing it from there), and a new `ctld-tools payloads` command that lists them
with their sizes and exits non-zero if one is missing. The release smoke-check runs it: a bundle that
silently loses an `--add-data` entry now fails the release instead of shipping and surfacing in DCS.


### Changed — "Disembark Troops" now visible in flight when fast-rope is enabled (UX-FASTROPE-INFLIGHT)

The F10 menu entry "Disembark Troops" was only rendered when the helicopter was on the ground,
making the fast-rope feature (deploy troops from a low hover without landing) impossible to trigger
from the menu in flight. The entry now appears in flight whenever `enableFastRopeInsertion = true`
and troops are onboard. Clicking it while the conditions are not met (too high or too fast) now
shows two distinct messages — one for altitude, one for speed — instead of a single combined message.

### Fixed — an AI zone dropped for a name clash now says so (FIX-AIZONE-NAME-COLLISION)

`_loadAIZonesFromConfig` skips any entry whose `dcsZoneName` is already a registered troop zone.
The skip is right — a discovered zone wins, as everywhere else in the manager — but it was
**completely silent**: the mission maker got an AI zone that did nothing, and nothing said why.

It is reachable by accident, because the key is the *registered* name, not the Mission Editor one:
a `TRZ_` zone registers under its parsed name, so `TRZ_dropzone1_B_0_nil_0` occupies `dropzone1`
and an `aiZones` entry pointing at a genuinely different ME zone called `dropzone1` collides with
it. The obvious way in is the workaround `FIX-DROPOFFZONES-PARITY` documents — superimposing an
inert `TRZ_` marker on an AI drop-off zone, which is never smoked — where naming the marker after
the AI zone silently disabled it.

The startup report now carries `AIZ[i] ERROR '<name>': name already taken by zone '<holder>' —
entry ignored`, matching the four `entry ignored` messages `_validateZoneNames` already emits. It
is reported at the skip site rather than in `_validateZoneNames`, which runs *before* discovery and
would have to predict what discovery is going to claim — and would be wrong about `WPZ_`, which is
discovered after the AI zones and loses the race rather than winning it.

Documented where zones are named, not only in a migration note: the zone pages now state that
`TRZ_`, `WPZ_`, AI zones and the legacy `troopZones` share **one** name space, that a `TRZ_` zone
occupies its parsed name, and that the registration order is `TRZ_` → AI → `WPZ_` → legacy.

### Fixed — `validate` accepts the modded types `modTypes` exists to declare (FIX-VALIDATE-MODTYPES)

The `modTypes` setting has one job, and the schema states it: listing a type there "is what stops
validation rejecting it as unknown to DCS". `ctld-tools validate` did not honour it — crate units
were compared against the datamine alone, so **a modded crate was an ERROR that blocked export**,
precisely what declaring it was supposed to prevent. The Lua type lint had it right all along,
excusing the same declaration, so the two layers disagreed and the blocking one was wrong.

The known-type set is now resolved **once**, in `validate()`, as the datamine union the catalogue's
`modTypes`, and handed to every type-aware rule — instead of each rule deciding for itself, which is
how the inconsistency arose (`FEAT-VMCT-INTEGRATION` added a correct local union for its new type
lists rather than widen the bug, and said so at the time).

Recorded while fixing: the tool stays knowingly narrower than the Lua lint, which also excuses each
scene's `modTypes`. A scene's crates are injected at runtime and never appear in a config, so the
gap is theoretical — the assumption is written in the module docstring, where it will be found if it
ever stops holding.

### Added — capability entries for the Gazelles and the Yak-52 (FEAT-AIRCRAFT-CAPABILITIES)

`capabilitiesByType` held nine aircraft. Five **stock DCS modules** were absent — `SA342L`,
`SA342M`, `SA342Minigun`, `SA342Mistral`, `Yak-52` — so their pilots got no crates, no troops, no
beacons and no smoke. They now carry what v1 declared for them: **one soldier, no crates**, and
nothing else (no slingload, no whole vehicle, no parachute drop, no native DCS cargo).

With a one-soldier limit the embark menu offers exactly one stock template, `Single JTAC`, because
it filters templates on `total <= maxTroopsOnboard`. That is the light-scout insertion these
airframes actually fly; a mission wanting more can raise the limit or add a smaller template.

**The `Ka-50` is deliberately left out**, and this is a departure from v1 worth stating. v1 let it
sling crates and carry `numberOfTroops` soldiers — not by decision but by absence: it had no entry
in v1's tables either, and `getUnitActions` / `getTransportLimit` fell through to their defaults. An
entry with every transport field `false` would add exactly one capability, dropping a radio beacon,
while advertising a transport that is not one; recon and JTAC status already work with no entry at
all. The migration guide records the reasoning, and a mission that wants it can add the entry.

Documentation correction, both languages: the configuration page claimed that **only** listed
aircraft receive CTLD F10 menus. They do get a menu — the root, `Check Cargo`, `RECON` and JTAC
status are ungated; what an unlisted aircraft loses is the transport half. "The menu is there but
empty" is now a documented symptom with a named cause.

### Fixed — a v1 config's `dropOffZones` no longer disappears in silence (FIX-DROPOFFZONES-PARITY)

`dropOffZones` is a v1 setting the legacy monolith really reads: an AI transport carrying troops or
a vehicle auto-unloaded when it landed inside one, and the zone was smoked on the periodic refresh.
**Nothing in `src/` reads it.** A mission migrating from v1 therefore lost that behaviour with no
error, no warning and no log line — its AI transports simply stopped unloading.

Nothing else caught it either: `validate` checks unit types, crate weights, mixedSets and schema
choices, never unknown keys, and a hand-written mission config never passes through `ctld-tools` at
all. So the fix is the missing signal, not a second implementation:

- **One startup NOTICE**, on screen, naming the replacement — an `aiZones` entry with
  `isDropoff: true`. One message for the key, not one per zone.
- **The v1 → v2 migration guide gains a `dropOffZones` section** (EN + FR), which had zero mentions
  of it: what it did, what replaces it, and a before-and-after example. A `ctld-tools` test reads
  that example out of the guide and validates it, so the documentation cannot drift from the engine.

The setting is **not** reimplemented: `aiZones` supersedes it — and is richer, since a drop-off
unloads troops, virtual vehicles and physical vehicles, with `aiDropMode` choosing ground,
parachute or either. A second spelling for one concept is what the last four lots removed.

**The v1 smoke colour has no equivalent, and that is now a recorded decision.** An AI zone is never
marked: `_loadAIZonesFromConfig` passes no `smoke`, the schema has no such field, and the global
`troopZoneSmokeColor` is read only by `_discoverTRZ`. Rather than add a field to `aiZones`, the
guide documents the workaround — a superimposed inert `TRZ_` zone, smoked in the coalition colour —
together with its trap: give the marker a **different** logical name, because an `aiZones` entry
whose `dcsZoneName` matches an already-discovered troop zone is skipped, which would silently
disable the AI zone.

### Tooling — the unit suite runs locally without busted

`tools/lua-test/` replays all of `tests/ci/unit/` with a plain **Lua 5.1** interpreter — the
version DCS runs — in about a second, for developers who cannot install `busted` (luarocks needs
Lua ≤ 5.4, which a Windows box often cannot provide). `run_specs.ps1` finds the interpreter,
accepts a name filter, and refuses anything newer than 5.1 rather than reporting failures DCS
would never see.

It is a pre-commit check, not a second gate: it implements only the busted subset the specs use,
so a spec reaching for `spy` / `mock` / `stub` fails there and passes in CI. A bundled minimal
JSON decoder stands in for the `dkjson` rock so `config_spec` runs too — that is the spec
comparing `parseYAML` to the committed defaults oracle, i.e. the one that catches a setting added
to `CTLD_config.yaml` without regenerating `tests/ci/data/config_defaults.json`. Skipping it
locally would hide exactly the failure it exists to catch.

### Added — a beacon can be created by a caller that is not a pilot (FEAT-VMCT-INTEGRATION ticket 03)

New public API **`CTLDBeaconManager:createAtPoint(point, coalitionId, countryId, opts)`** and
**`:removeBeacon(name)`**. Until now every way into the beacon subsystem went through
`dropBeacon(transport, player, …)`, which reads the coalition and the country off the transport
and publishes an event carrying a `player` — so a script building a FARP or a FOB could not place
a beacon at all, even though `dropBeacon` already accepted an `overridePosition` and an `isFOB`.

`createAtPoint` returns the `CTLDBeacon`, whose `vhf` / `uhf` / `fm` fields are the caller's answer
(`beacon:freqText()` formats them). `opts` carries `name`, `batteryMinutes` (`-1` = never expires)
and `isFOB`.

- **`dropBeacon` and `createAtZone` now delegate to it**, so spawn, frequency assignment, battery
  and map layers exist once instead of three times. Their pilot-facing behaviour is unchanged —
  same offset behind a grounded aircraft, same coalition message, same `OnBeaconDropped`.
- **`createAtPoint` is silent**: no coalition message and no `OnBeaconDropped`, whose payload's
  `player` field would be meaningless. A dedicated `OnBeaconCreated` is not added until something
  needs it.
- **`enabledRadioBeaconDrop` does not gate it** — that setting governs the pilot's F10 action, and
  a beacon placed by a mission's own logic is not a player drop. The refresh loop, which `init()`
  only starts when that setting is on, is now started on demand so a scripted beacon still
  transmits and still expires on its battery.
- Side effect of the shared engine: `createAtZone(..., batteryLife = -1, ...)` now means "never
  expires" instead of producing a beacon whose battery was already flat.

### Fixed — a troop pickup zone backed by a ship no longer stays behind (FIX-SHIP-ZONE-ANCHOR-PARITY)

A `troopZones` entry whose name matches no trigger zone falls back to a unit lookup — the
documented way to make a carrier a pickup point. CTLD 2 snapshotted the ship's position at init,
so the carrier steamed away and its pickup point stayed in the water, silently.

This was an **undeclared parity deviation**, not a design choice: v1 (`ctld.inPickupZone`)
re-resolves the position on **every** check — `trigger.misc.getZone(name)` first, and when that
misses, `getTransportUnit(name):getPoint()`. `FEAT-MOVING-ZONE` established the same principle for
CTLD 2 (a zone resolves its position lazily) and unified `getCenter()` across zone types; this path
was missed. Nothing for a mission maker to change — the old behaviour was the bug.

- `CTLDTroopZone:getCenter()` gains the `linkedUnit` branch it lacked, in `CTLDLogisticZone`'s
  order: linked unit → trigger zone → stored centre. `isDynamic()` / `isAlive()` follow.
- `_loadLegacyZones` passes the resolved ship as `linkedUnit` instead of freezing its point. The
  captured point survives as the last-known position, so a sunk carrier leaves the zone where it
  went down rather than erroring.
- The radius of a ship-backed zone is **200 m**, v1's hardcoded value, replacing
  `maximumDistancePackableUnitsSearch` — a second, separate deviation. Fixing the anchor while
  keeping a different radius would only have traded one for the other.

### Added — troop pickup points on ships, declared by type (FEAT-VMCT-INTEGRATION ticket 02)

New setting **`troopZoneShipTypes`**, the sibling of `logisticUnitTypes` for the troop side: a
list of DCS type names, empty by default. Every mission ship of a listed type becomes a troop
pickup point with unlimited stock, anchored to the vessel — no unit name anywhere.

It reuses the anchoring restored by `FIX-SHIP-ZONE-ANCHOR-PARITY` and that fix's 200 m radius
rather than introducing a second mechanism, so a discovered zone and a `troopZones` entry naming
the same ship behave identically. An explicitly configured zone of the same name always wins;
discovered zones carry no smoke and no stock limit, which is what naming the ship in `troopZones`
is for. Type names are checked in the same two places as ticket 01 — the offline `CTLDTypeCollector`
lint and the blocking `ctld-tools validate`.

### Added — a logistic point can be declared by unit type (FEAT-VMCT-INTEGRATION ticket 01)

New setting **`logisticUnitTypes`**: a list of DCS type names. Every mission unit **and static**
whose type is listed becomes a logistic zone anchored to that object, so a carrier keeps its
logistic point as it steams. Empty by default — an existing config behaves exactly as before.

Until now the only way to say "every carrier is a logistic point" was to name each unit in
`logisticUnits`, a per-mission list that cannot be shared, cannot survive a copy-paste, and
silently misses any unit added later. The two settings differ on purpose: `logisticUnits` names
objects and WARNs when one is missing; `logisticUnitTypes` is a catalogue of types and stays
silent for a type the mission does not hold.

A name that matches no DCS type would produce no error at all in game — just a zone that never
appears — so `ctld-tools validate` now rejects it (`modTypes` still declares a modded type), and
`CTLDTypeCollector` reports it in the offline type lint.

Documentation note: the developer zone reference stated the `logisticUnits` radius default as
500 m; `maximumDistanceLogistic` is **200 m**. Corrected in both languages.

### Docs — the configuration documentation describes the complete-snapshot model (release 2.0.0-rc2)

The whole published configuration surface still taught two APIs deleted by
`FEAT-CONFIG-YAML-COMPLETE`: the `ctld.yamlConfigDatas` scalar block and the `ctld.userSetup`
callbacks (`addCrate` / `removeCrate` / `patchCrate` / `addTroopGroup` / `addTo` / `logDefaults`).
Every snippet is rewritten as the YAML it really is, in the section it really lives in
(`mm_facing` / `advanced`), with `ctld-tools` presented as the primary path. Audited by diffing every
`| `key` | `value` |` row in `docs/` against `src/CTLD_config.yaml`, and every documented symbol
against `src/`; the following were **wrong**, not merely dated:

- **`transportPilotNames` was shown as a dictionary** (`["heliai_supply"] = true`) in the AI-transport
  setup, while `CTLD_player.lua:316` walks it with `ipairs`. A Mission Maker copying that shape had
  every AI transport silently ignored — the same failure mode `modTypes` had in `FIX-CATALOGUE-TRUTH`.
- **`injectAACrates` was still documented as a live API** in `api-reference`, `subsystems/aa` and
  `subsystems/crates`, including a four-step description of an injection that no longer happens. The
  AA crates are ordinary catalogue entries in `CTLD_config.yaml`; `TEMPLATES` (the assembly rules)
  is what survived, and it is now declared in `CTLD_aasystem.lua`, not "populated from
  `CTLD_config.lua` at config load".
- **`specificParams` on a crate was documented as live orbit tuning** passed to `startLase` — it is
  ignored and produces a startup NOTICE.
- **The legacy zone section named settings that do not exist.** `ctld.pickupZones` /
  `ctld.dropOffZones` / `ctld.wpZones` / `ctld.logisticUnits` were presented as `ctld.*` globals; the
  globals were removed and the engine reads the *settings* `troopZones` / `wpZones` / `logisticUnits`.
  **`dropOffZones` has no equivalent at all in CTLD 2** — it exists in the legacy monolith and is
  read there, so a v1 config carrying it loses its AI drop-off points. Now stated explicitly, with
  `aiZones` + `isDropoff` as the replacement.
- **`i18n_lang` was still documented as "edit the top of `src/CTLD_i18n.lua`"**, four months after it
  became a real setting.
- **`maxSlingloadSpeed` was still documented as `50`** in the crate catalogue (both languages), the
  value corrected to `26` in this same `[Unreleased]` cycle. The unit is now spelled out with its
  km/h and kt equivalents.
- **`desc` was documented as needing a `ctld.tr(...)` wrapper** — in YAML it is plain text, and
  `CTLDConfig.localiseI18n` translates every `desc`/`name` at load.
- **The load order was presented backwards** on `docs/index` and `mission-maker/index` ("add
  `CTLD.lua`, then add a *second* trigger with your `CTLD_userConfig.lua`"), when the config trigger
  must come **first**. Both now start from "CTLD runs on its defaults" and route to `ctld-tools`.
- **`architecture.fr` and `building-and-testing.fr` claimed `CTLD_userConfig.lua` is merged last**
  into `CTLD.lua`. It is not in `listToMerge.txt` at all — it ships as a separate file. The EN pages
  correctly said `CTLD_bootstrap.lua`; the FR pages had drifted.
- `AIZones` (the dead capitalised spelling) removed from the two "where the rest is configured"
  tables; the `aiZones` editor and the string-vs-numeric `coalition` trap are documented.
- `mission-maker/index` gained the missing link to the `ctld-tools` page.

Follow-up after rc2 was tagged: the **download link on both home pages was broken twice over**. It
pointed at `../../releases/latest`, a GitHub-relative path that only resolves when the markdown is
read on github.com — from the published site (`site_url: https://veaf.github.io/CTLD/`) it escapes the
repo entirely, which is what mkdocs' "unrecognized relative link" INFO was reporting. And
`/releases/latest` excludes pre-releases, so with `2.0.0-rc1` and `2.0.0-rc2` the only releases in the
repo, the GitHub form 404s as well. Now an absolute link to the releases **index**, which lists
pre-releases and therefore works before 2.0.0 stable exists.

Also in `src/`, comment-only: the `ctld.yamlConfigDatas` reference in `CTLD_config.lua`'s example
block, and the `CTLD_userConfig.lua` template header, which stated the ticket-04 rule ("an element you
omit is absent at runtime") that Addendum 1 superseded — a scalar now resolves to its default.

### Removed — runtime

- **`CTLDCrateManager:dropCrate` and its `maxDropHeight` setting.** Unreachable: no F10 menu entry ever
  called it, it is absent from `legacy_api.lua`, and neither the method nor the setting exists in the
  legacy monolith — it was introduced during the modernisation and never wired. The airborne drop it
  implemented is served by `parachuteCrates`, which the flight-state-aware menu does offer, with a
  configured descent rate, an intact landing and auto-unpack. **Side effect worth knowing:**
  `OnCrateDestroyed` was published only by `dropCrate`, so that event is **no longer emitted at all**.
  Its documentation section says so explicitly rather than disappearing, because a plugin may subscribe
  to it and its author needs to know the handler will not fire.

### Changed — runtime

- **Drone JTAC orbit geometry is now four settings instead of a per-crate block.** `specificParams`
  is removed from the crate schema, the catalogue and the engine; orbit altitude, both radii and speed
  come from `JTAC_droneAltitude`, the new `JTAC_droneRadiusNoLase` / `JTAC_droneRadiusOnLase` /
  `JTAC_droneSpeed`, and the single `JTAC_droneRadius` is retired — one key could not express both the
  searching radius and the tighter lasing radius, and that distinction is deliberate.
  **Every default was rebased onto the value the two shipped drones actually used** (3000 m, 2000 m,
  1000 m, 150 km/h), so the orbit itself is unchanged.
  **Two in-flight changes, both of them alignments:** a drone now *spawns* at 3000 m instead of 4000 m,
  and at 150 km/h instead of a hardcoded 54 m/s (≈194 km/h). Before, it was born high and fast and then
  changed altitude and speed a couple of seconds later when the orbit route was applied; now it flies at
  one height and one speed throughout. A config still carrying `specificParams` on a crate produces a
  startup **NOTICE** naming the crates and the settings that replace it — neither `validate` nor
  `version-gap` can see a field nested inside a crate entry, so the runtime report is the only signal.
  **Not touched:** `specificParams.task` on `loadableGroups` templates. That is Feature I's post-spawn
  troop routing, a different feature that happens to share the field name.
- **A setting now has exactly one default, in `src/CTLD_config.yaml`.** 114 fallbacks were deleted —
  103 `ctld.gs("x") or <literal>` plus 11 that duplicated a code constant (`_ROLE_EQUIP_WEIGHTS`,
  `trigger.smokeColor.Red`). With a missing parameter now resolving from the catalogue (see *Fixed*
  below), each was a second default free to drift from the one it duplicates — and five had already
  drifted: `maximumSearchDistance` (code `10000` vs catalogue `3000`, two sites),
  `maximumDistanceLogistic` (`500` vs `200`), and, not previously reported,
  `parachuteMinAltitudeCrates` / `…Troops` / `…Vehicles` (`30` / `50` / `30` in code vs `152` for all
  three in the catalogue). **No in-game behaviour changes**: a catalogue is always loaded, so the
  catalogue value always won and is what missions have been running on. The 46 `or {…}` guards on lists
  are deliberately untouched — for a list, absent still means empty. A test fails if a scalar literal
  fallback reappears.
- **`maxSlingloadSpeed` default corrected from `50` to `26`.** The value is in **metres per second**:
  the engine compares it to the magnitude of `Unit:getVelocity()` (`CTLD_crate.lua:1100`), with no
  conversion anywhere in `src/`. So `50` meant ~180 km/h / 97 kt — nearly double a UH-1H's sling-load
  limit — and reads like a value entered as knots. `26` m/s is ~50 kt / 94 km/h. **This changes
  in-flight behaviour**: a crate is now cut loose at a lower speed than before. Raise the setting per
  mission if your airframe warrants it; the unit is now spelled out in the setting's description.
  The Lua fallback (`ctld.gs(...) or 50`) was corrected in the same move — leaving it would have left
  two different defaults depending on whether a config was loaded — and a test now pins the two
  together.
### Fixed

- **The schema and catalogue now describe what the engine actually reads.** Four blocks were teaching
  Mission Makers something false, and one of them is why the AI-zones editor showed a raw JSON box:
    - `tableFields.AIZones` described a **dead positional format** (`zoneName` / `mode` / `side`) that
      the engine has never read, in `src/` or in the legacy monolith. PR #69 dropped the dead config
      *key* but left the schema block. Rewritten as `tableFields.aiZones` with the ten fields
      `_loadAIZonesFromConfig` really reads, and the three enums declared as machine-readable
      `choices` — `RED/BLUE/NEUTRAL`, `T/V/TV`, `G/P/GP` — seeded from the engine's own `VALID_*`
      tables. The `coalition` description now spells out that it is a **word, not a number**: every
      other coalition field in the catalogue is the numeric `side`, and an editor reusing that widget
      would silently write a value the engine reads as "both coalitions".
    - `spawnAs` advertised **`GROUND_UNIT`**, a value in no lookup table — it worked only by falling
      through `_SPAWN_CATEGORY_MAP`'s error path to `GROUND`. Replaced by `choices: [GROUND, AIR]`, with
      the description stating that DCS can only build ground units, statics, helicopters and drones from
      a raw definition.
    - `modTypes` shipped as `{}` — a **map** — while the engine walks it with `ipairs`. Harmless while
      empty, but a Mission Maker copying that shape had every entry silently ignored, and then saw their
      modded units rejected as unknown to DCS with no way to see why. Now `[]`, with a description that
      explains what the setting is for.
    - `spawnableCratesModels[*].category` never reached DCS: `_spawnStatic` does not copy it, and
      `dynAddStatic` forces `category = 'Cargos'` regardless. Removed from all three models. Parity
      holds — the legacy monolith forced the same value at the same point.
  A new `test_catalogue_truth.py` asserts each of these against the Lua that consumes it, so the
  documentation cannot drift from the runtime again.
- **`minimumHoverHeight` / `maximumHoverHeight` now state their reference frame.** Picking up a crate or
  a vehicle measures height **above the object**; releasing a slingload measures it **above the terrain**,
  because there is no object to measure from. That is deliberate, and the two never apply at the same
  moment — pickup versus release — so this is a wording fix, not a behaviour change.
- **An incomplete mission config no longer crashes the mission.** Three settings were read with no
  fallback and fed straight into arithmetic: `JTAC_searchIntervalSeconds` / `JTAC_laseIntervalSeconds`
  into `t + interval` (`CTLD_jtac.lua:905`), and `slingCutDestroyHeight` into `agl > …`
  (`CTLD_crate.lua:1503`). A config missing any of them errored on every JTAC tick, or on every
  slingload release. This is reachable in practice — a config authored against an older catalogue, or
  simply hand-edited, since the YAML is deliberately editable without the tool.
  [ADR 0011](dev/adr/0011-complete-yaml-config-and-webapp-tooling.md) now distinguishes the two config
  tiers (Addendum 1): a **parameter** (its default value is a scalar) always resolves — absent from the
  mission snapshot it falls back to the CTLD default, and every such key is named once on screen in the
  startup report, because a hand-written config never passes through `ctld-tools validate`. A **list**
  keeps the original semantic: omitting it, or one of its elements, is an intentional removal. Nothing
  is merged — a list is never combined with the default, and a mission running on the shipped defaults
  parses nothing extra.
- **A troop-group editor that corrupted the file it edited.** `jtac` was typed as a boolean in the web
  app while the catalogue ships counts (`jtac: 1`, `jtac: 2`): it rendered as a checkbox that no
  numeric value could tick — so "JTAC Group" and "JTAC Group 2" looked identical and "Single JTAC"
  looked empty — and toggling it wrote `true`/`false` over the count in the Mission Maker's YAML. Now
  typed as a number, with tests on both sides pinning every troop-group field as a count.
- **Eleven French setting descriptions were double-encoded** in `src/CTLD_config_schema.yaml`
  (`rÃ©fÃ©rence` for `référence`) — UTF-8 bytes written out as cp1252. Introduced in `5e4dc50`
  (PR #66) and only visible once the FR UI shipped. Repaired, and `tests/test_encoding.py` now fails
  the build on any such sequence in the authored YAML and locale files, including a test that the
  detector itself still fires.
- **`AIZones` was a dead catalogue key.** Nothing in `src/` reads it — the engine reads `aiZones`
  (lowercase), whose entries are named records, not positional arrays — and the legacy monolith has
  neither spelling. It shipped four default AI zones with no effect in game, and the web app gave them
  a dedicated editor, which made them look configured. Key, schema entry and positional field schema
  removed; the parity oracle and `CTLD.lua` regenerated. `aiZones` now defaults to `[]` (the engine
  iterates it) and its record format is documented in the schema.
- **`logisticUnits` moved from Crates to Zones.** A logistic unit *is* a zone — a mobile one, centred
  on a vehicle rather than drawn in the Mission Editor. Classifying it by use rather than by nature
  would equally justify filing `troopZones` under Troops, emptying the Zones family.
- **`nbLimitSpawnedTroops` and `beaconIconColor` are no longer raw JSON.** Both are short positional
  arrays whose meaning is the index: named fields now (RED / BLUE coalition limits; DCS RGBA with a
  colour preview), with the format documented in the schema. Array length is preserved — the engine
  indexes these by position.

### Tooling — every complex config key gets a real editor (FEAT-EDITOR-COVERAGE)

- **`aiZones` has an editor.** It used to fall through to a raw JSON box, because its entries are
  *named records* and the positional zone editor would have corrupted them. The new editor respects the
  two traps the data carries: **`coalition` is a string** here (`RED` / `BLUE` / `NEUTRAL`) where every
  other coalition field in the catalogue is the numeric `side` — writing a number would be read by the
  engine as "any coalition", silently — and the **stock tables carry two magic values**, the key `All`
  and the count `-1`, now offered as a placeholder and a checkbox rather than left as lore.
- **`spawnableCratesModels` has an editor**: three fixed rows, one per transport mode, with no add or
  remove control because no row can be added or removed. Clearing the optional shape name omits the key
  instead of writing an empty string, which would have changed the DCS static definition.
- **`isJTAC` and a strict `spawnAs` dropdown on every crate.** The engine has always lased any crate
  flagged `isJTAC`, ground or air — only the editor was short. The two ship together because they
  determine each other. The dropdown offers `GROUND` and `AIR` only; **`AIR` is an authoring convenience**
  the tool resolves to `AIRPLANE` or `HELICOPTER` from the unit's datamine category, so the YAML keeps
  carrying what the engine expects and a Mission Maker never has to know which of the two an airframe is.
- **`modTypes` is editable as a list** of DCS type names, with the datamine autocomplete.
- **Every closed value set now comes from the schema, never from a component.** `/api/schema` widened so
  a table field carries its `choices` alongside its help text — a value list living only in the frontend
  would help users of the app and nobody editing the YAML by hand.
- The vendored datamine bundle now maps each type to its category, which is what makes the `AIR`
  resolution possible. The category was already in the datamine's directory layout and was being
  discarded.

### Tooling — config completeness is checked before export (FEAT-CONFIG-PARAM-SEMANTICS)

- **`validate` now refuses an incomplete config.** A setting the config omits is reported as an
  `ERROR`, which blocks export to the `.miz` — a setting cannot be removed by omission, because the
  engine needs a value (ADR 0011 Addendum 1). Omitting a **list**, or one of its elements, stays a
  legitimate removal and is not reported. The rule is keyed off the **default catalogue**, never the
  schema: `i18n_lang` is schema-declared but deliberately absent from the catalogue, so a
  schema-driven rule would fail every valid config.
- `validate` gains `--default` (the reference catalogue); it falls back to the bundled one, so
  `ctld-tools validate --yaml mine.yaml` checks completeness with no extra ceremony. The web app
  passes the loaded default automatically, on both `/api/validate` and the `/api/inject` guard.
- This is the design-time half of the pair. The runtime half is the on-screen startup notice, and it
  exists because nothing obliges a Mission Maker to run the tool at all — a hand-written YAML never
  reaches `validate`.

### Tooling — ctld-tools Mission-Maker UX pass (CTLD-TOOLS-MM-UX)

UI/UX rework of the `ctld-tools.exe` web app for a **non-technical Mission Maker**, plus a visual
identity rooted in the subject (DCS rotary-wing logistics). Confined to `tools/` and to the authoring
metadata in `src/CTLD_config_schema.yaml`, which the build does not read — so no `CTLD.lua` rebuild and
no runtime behaviour change.

- **One navigation by functional family** replaces the `Parameters` / `Data` split. That split
  followed the *shape* of a value rather than its subject, filing `enableCrates` under one screen and
  `spawnableCrates` under another; a family now owns its settings **and** its tables. Two new
  families (`Aircraft`, `Zones`), explicit domain ordering, per-family icons.
- **Settings placed by name when the schema is silent** — a prefix/substring fallback
  (`familyOf`) shrinks the catch-all `Other` family from ~44 settings to 7. Schema `group:` always
  wins; the fallback reads the key's spelling only and invents nothing.
- **Human labels** (`humanize`) instead of raw config keys, with the raw key kept alongside in small
  type since that is what the docs and forums name. **Units** (m / kg / s) are extracted from the
  existing schema descriptions — never guessed from a key name. Readable column headings for the
  crate / troop / aircraft / zone tables.
- **Boots onto the CTLD defaults** instead of an empty "load something to begin" screen.
- **Guided workflow** — a Load → Adjust → Inject step strip, `Inject into mission…` promoted to the
  single primary action, intent-based button wording, an explicit **save-state** indicator
  (`No changes` / `Unsaved changes` / `Saved`) and an unsaved-changes guard on open / reset.
- **Reset to default + changed markers**, backed by a new additive `GET /api/defaults`: a changed
  setting is marked, counted per family and in the header, and restorable in one click.
- **Search across all settings** (label, key, description, ranked) — including behind the Advanced
  disclosure, which is now collapsed by default and opens by itself when it holds a change or when a
  family has no common settings.
- **Plain-language validation panel**, always visible, naming settings by their human label, with a
  header status lamp; clicking a finding jumps to the setting. `Inject` is disabled while errors
  remain. The version-gap dialog is rewritten as counted, expandable summaries that state plainly
  that nothing was merged.
- **Cockpit/kneeboard theme** — design tokens in `web/src/lib/theme.css` (dark instrument ground,
  olive-biased neutrals, caution-amber accent, NATO side colours for RED/BLUE, display/mono type
  split), shared control styling, real page title and favicon (was Vite's default), responsive down
  to ~1000px, visible focus, `prefers-reduced-motion` honoured.
- **Units are traced from the engine, not guessed.** `unit:` on 66 numeric settings in
  `src/CTLD_config_schema.yaml`, each one established by reading the Lua that consumes the value —
  `maxSlingloadSpeed` is **m/s** (compared to the magnitude of `Unit:getVelocity()`, no conversion
  anywhere in `src/`), `deployedBeaconBattery` is **minutes** (the engine applies `* 60` at four
  sites), `hoverTime` is **seconds** (counted down on a 1s tick), and so on. Previously the unit was
  scraped out of the description text, which covered 40 of the 80 numeric settings and nothing for
  those without a description. The remaining 14 provably have no unit (counters, colour and laser
  codes, 0–1 fractions, a multiplier, a DCS font size) and stay bare. Units are not translated.
  Two fixes fell out of the investigation: `spawnDistanceInCircle` was mislabelled as a *spacing*
  when the code uses it as a **radius**, and `maxTransportWeight` gained a description because `0`
  (which disables the check entirely) was unreadable. The runtime anomalies the sweep turned up —
  including a `maxSlingloadSpeed` default of 50 m/s ≈ 180 km/h, two Lua fallbacks that disagree with
  the YAML catalogue, and three settings that would raise on a missing key — are recorded on
  `dev/roadmap.md` rather than changed here.
- **Setting names are authored and bilingual.** `label: { en, fr }` on all 137 catalogue keys in
  `src/CTLD_config_schema.yaml` (41 keys had no schema entry and got one), exposed per-language by
  `/api/schema` and preferred over the key-derived name everywhere a setting is named — rows, search,
  validation findings, version-gap and data-table titles. Search therefore matches the *translated*
  name. Beyond translation this fixes several English names the derivation got wrong
  (`enableAllCrates` → "Show the \"All crates\" shortcuts", per its own description) and brings the
  project's **"no repack"** convention into the UI (`enableFARPRepack` → "Allow packing a FARP back
  into crates"), with a test asserting no label in either language says "repack".
- **In-app help**, from a `Help` button in the header — and generated from the schema and the open
  catalogue rather than written as prose: setting and family counts, the family list carrying the
  schema's own descriptions, and an inventory of every mission-data table with its real size. Adding a
  family or a table updates the help with no text to maintain. The hand-written part covers what data
  cannot say (the three steps, reading a setting row, validation, saving vs injecting, and the
  complete-snapshot rule). EN+FR like the rest, 28 new keys. Counts only render once a catalogue is
  loaded — the button is reachable from the first paint, and "0 settings across 0 families" would have
  been a lie rather than a loading state.
- **French UI.** The web app is now bilingual, reusing the backend i18n layer that already served the
  CLI's validation messages: 90 `web.*` keys in `ctld_tools/data/locales/{en,fr}.json`, a new
  `GET /api/i18n`, and `GET /api/schema?lang=` so that switching language also translates **setting
  descriptions, table headings and family labels** — not just the chrome. A header picker overrides
  the OS locale and is remembered in `localStorage`. A parity test reads the catalogs from disk and
  fails the build if EN/FR key sets, texts, placeholders or plural pairs drift apart. Known limit:
  setting *names* were still English at this point — closed by the `label:` work above.
- **Families are named and described in the schema** (`src/CTLD_config_schema.yaml`, new reserved
  `families:` section: bilingual `label` + `description`, plus `order` for the navigation). The
  labels were **recovered from the retired TUI's `tui.family.*` catalogs** (commit `3205ef6`) rather
  than re-invented — they had existed in EN+FR all along. Descriptions are new, written from the
  settings and tables each family actually holds. `Schema` gains `family_label/description/order`,
  and `families` joins `tableFields` as a reserved section so it is never taken for a setting. The UI
  shows the description under the family title. This is the only `src/` change in the lot and it is
  authoring metadata — not read by the build, so `CTLD.lua` is unaffected.
- **A picture of the subject, behind the whole page**: a DCS frame of a Mi-8 putting troops on the
  ground, fixed behind the app with the setting rows, data cards, step strip and rail translucent over
  it (`--panel-glass`). Because the viewport is roughly 16:9, the entire frame shows — an earlier
  attempt banded it across the header, where a 15:1 strip could only ever reveal 11% of it. Photo
  brightness, opacity and card alpha were swept together against a contrast floor for every text
  colour that lands on the image (12.4:1 for body text on a card, 4.5:1 for muted text straight on the
  background); `--ink-faint` was lifted to `#7b8d96`, which the brighter backdrop had pushed to 2.5:1.
  Asset is 79 KB (1600×900 WebP), and a missing file degrades silently to the gradient.
- **The release smoke-check now boots the exe and pulls resources out of it** — the page, the
  background photo, the favicon, and the schema / i18n / defaults / DCS-types endpoints. The previous
  check only ran `--help`, so an exe with a missing or broken bundled web app would have shipped
  green; that is the part a Mission Maker actually double-clicks. Verified against a locally built
  exe: 21.2 MB, and every resource served.
- **CI gains a `frontend` job** (`npm run check` + `npm test` + `npm run build`). The web-app suite
  existed since `CTLD-TOOLS-WEBAPP` but no workflow ran it — `release.yml` only built the bundle, so
  a red test could ship. The exe embeds this frontend, so it now gates like the rest.
- Docs: `docs/mission-maker/ctld-tools.{md,fr.md}` updated to the new UI. Deferred follow-ups
  recorded on `dev/roadmap.md`: **UI i18n (FR)** — every string is centralised in
  `web/src/lib/strings.ts` to make it mechanical — and **enriching `CTLD_config_schema.yaml`** with
  the missing `group:` / `label:` / `unit:` metadata, which is the durable home for it.

### Tooling — ctld-tools v2 web app (CTLD-TOOLS-WEBAPP)

- Lot 3 (ticket 08): **docs rewrite** — `docs/mission-maker/ctld-tools.{md,fr.md}` rewritten for the
  web app (double-click the exe → browser; the Parameters/Data screens + families; live validate;
  `.miz` inject; version-gap popup; the complete-snapshot model). Stale TUI / `gen-user` /
  `user-config.yaml` diff-model references removed from the mission-maker docs.
- Lot 3 (ticket 07): **CI frontend build + exe packaging** — `release.yml` now builds the Svelte
  frontend with Node and packages a single **console** `ctld-tools.exe` (PyInstaller) that bundles
  the built assets, the default config YAML + schema, and the DCS type set — so a Mission Maker
  double-clicks it with no repo, no Node, no network. FastAPI **serves the bundled frontend at `/`**
  (the ticket-01 mount, populated here); resources resolve from the PyInstaller bundle
  (`sys._MEIPASS`) when frozen. `uvicorn` gets the app object (not an import string) for the frozen
  exe. Verified locally in single-server mode (FastAPI serving static + API); the exe build itself
  runs at CI.
- Lot 3 (ticket 06): **version-gap re-migration popup** — on opening a config whose `configVersion`
  differs from the current CTLD default, a modal surfaces the diffs (new / removed / differs-from-
  default) before re-injecting — never a silent merge (ADR 0011 point 5). Drives the lot-2
  `version_gap` API (`/api/version-gap`).
- Lot 3 (ticket 05): **`.miz` inject + native file dialogs** — Open… / Save… / Inject to .miz… now
  drive **native OS dialogs** via the local backend (`/api/dialog/{open,save,miz}`, tkinter). Inject
  exports the current catalogue as `ctld.configUser` (lot-2 `embed`) and injects it into the chosen
  `.miz` (lot-2 `miz.inject_userconfig`), **blocked when validation has errors**. Live validation was
  already wired in 04b.
- Lot 3 (ticket 04e): **zones + mission lists + vehicle weights + no-editing-gaps gate** — the Data
  screen is now fully editable. `troopZones`/`wpZones`/`AIZones` edit as **named fields** (positional
  arrays converted via the ported `_ZONE_FIELD_SCHEMAS`, exposed at `/api/schema` `zoneFields`);
  `transportPilotNames`/`extractableGroups`/`logisticUnits` as string lists; `groundVehicleWeights`
  as a name→weight map; and **any remaining structure via a generic JSON fallback** so no key is
  uneditable. A **blocking coverage gate** (`tests/test_schema_coverage.py`, evolved from FullGas's)
  fails the build if a structured field lacks an EN/FR description or a zone-editor field is
  undocumented.
- Lot 3 (ticket 04d): **aircraft capabilities editor** — the Data screen edits `capabilitiesByType`
  (type → capabilities): boolean flags, numeric maxima, and the `loadableVehiclesBLUE`/`RED` string
  lists; add a type via a **datamine-backed picker** (new `/api/dcs-types` endpoint, 1143 types),
  remove a type, `tableFields` tooltips. New reusable `StringListEditor`.
- Lot 3 (ticket 04c): **troop-groups editor** — the Data screen edits `loadableGroups` via a generic
  `RecordListEditor` (name + `inf`/`mg`/`at`/`aa`/`mortar` counts + `jtac`), add/remove, typed
  editors, `tableFields` tooltips, live validation.
- Lot 3 (ticket 04b): **crates editor** — the Data screen edits `spawnableCrates` (section → crate
  list): per-entry `desc` / `unit` / `weight` / `cratesRequired` / `side`, add/remove, with
  `tableFields` tooltips and **live validation** (unknown units, weight collisions, mixedSet dangling
  weights) surfaced as findings. The backend `/api/schema` now exposes `tableFields`; new
  `/api/validate` wiring in the UI. mixedSet entries are shown with their weights.
- Lot 3 (ticket 04a): **scalar editors + 12 families** — the Parameters screen is now editable.
  Schema-driven per-type editors (bool / enum / number / string) with a **generic fallback** so
  every key renders an editor (unit-tested totality gate); edits PUT through the backend into the
  lot-2 `Catalog`, schema `description` shown as help. Navigation by the **12 functional families**
  (FullGas taxonomy) with labels + a Standard/Advanced split. Families are FullGas's 12 **plus a
  Parachute family** (the lot-1 parachute-physics settings) — 13 in all, + an "Other" catch-all.
  Structured-data editors follow in tickets 04b–04e.
- Lot 3 (ticket 03): **frontend shell** — a Svelte + Vite + TypeScript app under
  `tools/ctld-tools/web/`: the top-level **Parameters** (how CTLD behaves) vs **Data** (what CTLD
  operates on) split, navigation by the schema **functional families**, and a read-only view of a
  loaded catalogue (load defaults / open / save wired to the backend). Values are read-only here —
  editors arrive in ticket 04. Vitest coverage (classification + family-nav rendering).
- Lot 3 (ticket 02): **double-click launcher** — `ctld_tools/web/launcher.py`. A bare invocation /
  double-click (no command) boots the web app (`uvicorn` on `127.0.0.1` + opens the browser; the
  console is the "close to quit" window); an explicit `embed`/`validate`/`gen` still runs headless.
  Double-click is detected by walking the parent process tree (explorer.exe vs a shell, VMCT pattern,
  `psutil`). New `serve` CLI command. No `--noconsole`.
- Lot 3 (ticket 01): **FastAPI backend skeleton** — a new `ctld_tools/web/` package with thin
  endpoints wrapping the lot-2 core (load / read / edit / save / `validate` / `version-gap` / schema),
  a single-user in-memory session, and no business logic (ADR 0011 point 7). Added `fastapi` +
  `uvicorn` deps (`httpx` dev, for the TestClient). No frontend yet.

### Tooling — ctld-tools v2 core (CTLD-TOOLS-CORE)

- Lot 2 (ticket 05): **retire the last Lua-facing Python + drop `lupa`**. Removed `genconfig`,
  `genreference`, `extract`, `reference` (+ `reference.json`), `luaconfig`, and their tests. The CLI
  is trimmed to `embed` / `validate` / `gen`: `embed` wraps a config YAML verbatim into a `ctld.<var>`
  Lua string module (`ctld_tools/embed.py`, one implementation reused by the build for `configDefault`
  and by the lot-3 MM export for `configUser`); `gen` emits the flat engine defaults as a JSON parity
  oracle (`ctld_tools/oracle.py`). **Build/CI rewired:** `merge_CTLD.ps1` embeds via `ctld-tools embed`
  (no more `gen-config` / `CTLD_config_defaults.lua`); the busted round-trip parity now compares
  `parseYAML` to the committed `tests/ci/data/config_defaults.json` (read via `dkjson`) instead of a
  generated Lua table; `generate_i18n_dicts.ps1` scans the YAML `desc`/`name` label values (which the
  vanished `config_defaults.lua` used to surface). `CTLD.lua` output is unchanged.
- Lot 2 (ticket 04): **version-gap detection** — `ctld_tools/versiongap.py` (`version_gap()`): a pure
  function that diffs an authored catalogue against the current default over the `Catalog` flat
  namespace and returns structured data (`added` / `removed` / `changed` defaults + from/to
  `configVersion`) for the lot-3 re-migration popup (ADR 0011 point 5). Equal versions → empty gap;
  `configVersion` itself is excluded from the diff. No runtime behaviour, no UI.
- Lot 2 (ticket 03): `validate` rewritten for the complete-catalogue model (no more ops/diff) —
  it checks a whole `Catalog`: known DCS unit types (datamine), globally-unique crate weights, AA
  **mixedSet consistency** (every "All crates" weight resolves to a crate in its section), and schema
  `choices` enums. New i18n keys (`validate.mixedset.dangling_weight`, `validate.setting.bad_choice`);
  the `validate` CLI command now takes a full config YAML (+ optional `--schema`).
- Lot 2 (ticket 02): the UI-agnostic **catalogue core** — `ctld_tools/catalog.py` (`Catalog`: load /
  get / set / add / remove / save the complete config YAML in full, round-trip via ruamel, over the
  `mm_facing`/`advanced` sections + top-level keys) and `ctld_tools/schema.py` (`Schema`: typed access
  to the authoring metadata — `group` / `standard` / `choices` / `description`). The expanded schema
  from the FullGas branch (`group` families + `standard` + bilingual descriptions) is recovered into
  `CTLD_config_schema.yaml`, merged with the lot-1 externalised knobs + `configVersion` (13 entries,
  `group` assigned by heuristic — reviewed with the UI in lot 3). 97/121 scalar settings covered; the
  rest fall back to a generic editor (lot 3). No Lua / no UI.
- Lot 2 (ticket 01): demolish the ops/diff + interactive surfaces retired by ADR 0011 — remove the
  Textual TUI (`ctld_tools/tui/*`), the ops editor (`editmodel.py`), the dead `gen-user`/`scaffold`
  generators, the `gen-user`/`tui` CLI commands, and their tests; drop the `textual` and
  `pytest-asyncio` dependencies. (`gen-config`/`lupa` stay until ticket 05.) Tool docs are rewritten
  with the web app (lot 3). Not a deliverable change — `CTLD.lua` untouched.

### Changed — engine config knobs externalised to YAML (FEAT-CONFIG-YAML-COMPLETE)

- Lot 1 (ticket 01): twelve hardcoded constants are now mission-configurable settings, read via
  `ctld.gs(...)` and defined in `CTLD_config.yaml` (+ schema descriptions) — **behaviour-preserving**
  (identical defaults). Part of the complete-YAML config pivot (ADR 0011):
  - MM-facing: `aaRearmDistance` (300), `aaAssemblyDistance` (500), `beaconRemovalRadius` (500),
    `loadCrateSearchRadius` (50), `unpackSearchRadius` (300), `fobCrateCollectionRadius` (750),
    `slingCutDestroyHeight` (40).
  - Advanced: `jtacLaserCodeMin` (1111), `jtacLaserCodeMax` (1688), `defaultVehicleWeight` (2500),
    `fieldExtractTroopWeight` (130), `defaultZoneRadius` (500).
  - The FOB "not enough crates" message is now parameterised with the actual radius (EN/FR/ES/KO).
- Lot 1 (ticket 02): `CTLDConfig.parseYAML` rewritten to parse the full nested catalogue — block
  sequences at the key's indent, sequences of maps, sequences of sequences (`- - x`), inline empty
  `{}`/`[]`, and quoted scalars — so the whole config can arrive as a YAML string at runtime. Guarded
  by a round-trip parity test (parse `CTLD_config.yaml`, merge sections, assert equality with the
  generated engine defaults). The unused `|` literal-block path was dropped. Behaviour-preserving.
- Lot 1 (ticket 03): the build (`merge_CTLD.ps1`) now embeds the canonical `CTLD_config.yaml`
  verbatim as the `ctld.configDefault` Lua string (generated module, merged after the i18n dicts,
  long-bracket level chosen dynamically). No behaviour change yet — the complete-config loader
  consumes this string in ticket 04.
- Lot 1 (ticket 06): the `ctld.userSetup` ops API is removed (clean break, pre-2.0.0) —
  `CTLD_userSetup.lua` and its helpers (`addCrate`/`removeCrate`/`patchCrate`/`addTroopGroup`/…)
  are deleted, along with the `ctld.initialize()` callback dispatch. The MM template
  `CTLD_userConfig.lua` is rewritten to the complete-config model: a single mission-start trigger
  sets `ctld.configUser` to a full YAML snapshot. The default YAML and schema now carry a top-level
  `configVersion` tag (`"2.0.0"`), merged into settings alongside the sections, so a `configUser` can
  record the version it was authored against (the tool consumes it for version-gap detection in a
  later lot). The v1 Legacy API (ADR 0004) is untouched.
- Lot 1 (ticket 05): the AA-system deployable crates are now ordinary catalogue entries in
  `CTLD_config.yaml` (sections `SAM mid range` / `SAM long range`) instead of being generated at
  runtime. `CTLDCrateAssemblyManager.injectAACrates` and its `ctld.initialize()` call site are removed;
  the crates were expanded once (golden-compared to the old injection output) and committed to the YAML.
  `CTLDCrateAssemblyManager.TEMPLATES` (the assembly rules the runtime still needs — parts, count,
  launcher) moves from `CTLDConfig:load()` to a static declaration in `CTLD_aasystem.lua`. Runtime
  assembly/spawn behaviour is unchanged.
- Lot 1 (ticket 04): `CTLDConfig:load()` switches to the complete-config model (ADR 0011) — it parses
  `ctld.configUser or ctld.configDefault` **whole** into settings, with **no merge** (an element
  omitted from a `configUser` snapshot is absent at runtime, not defaulted). A malformed `configUser`
  is a **hard error**. i18n labels (`desc`/`name`) are re-translated at load via `ctld.tr()`, matching
  the former generated defaults in every language. The legacy `ctld.yamlConfigDatas` scalar-merge path
  and the backward-compat `ctld.<setting>` globals are removed. `CTLD_config_defaults.lua` is no longer
  merged into `CTLD.lua` (still generated as the parity-test oracle + i18n scan source; `gen-config`
  itself is retired in lot 2).

### Fixed — hardcoded i18n strings in RECON menus and AA system (FIX-I18N-HARDCODED)

- **`CTLD_recon.lua`**: RECON submenu layer names (Infantry, Air Defense (AA), Ground Vehicles,
  Helicopters, Aircraft, Ships, FARP / FOB) now pass through `ctld.tr()` — previously always
  displayed in English regardless of the active language.
- **`CTLD_aasystem.lua`**: 6 player-facing `outText` messages replaced with `ctld.tr()` calls
  (deploy limit, AI/player deploy confirmation, rearm, repair limit, repair confirmation).
- **`CTLD_i18n_en.lua`**: 7 RECON layer name keys added to the EN dictionary.
- **`CTLD_i18n_fr.lua`**: FR translations for all 7 layer names and all 6 AA system messages.

### Added — i18n auto-translate + startup-report wiring (BUILD-DICT-AI-TRANSLATE)

- **`translate_i18n.py`** (`tools/build/`): fills empty i18n stubs via the Claude Haiku API
  (one batch call per language: FR, ES, KO). Runs automatically during `merge_CTLD.ps1` when
  `ANTHROPIC_API_KEY` is set locally; skipped silently in CI. Non-blocking: any API or Python
  error prints a WARNING and the build continues. Requires `pip install anthropic` once.
- **`ctld.initialize()`**: audits the active language dictionary after boot; adds an `INFO`
  entry to `ctld.startupReport` when untranslated stubs remain, so mission makers can see
  the count in `DCS.log`. No screen output (INFO severity).

### Added — i18n dict auto-sync in build + pre-push hook (BUILD-DICT-AUTOSYNC)

- **`merge_CTLD.ps1`**: calls `generate_i18n_dicts.ps1 -Apply` automatically after gen-config,
  before the merge loop. Missing keys are added as empty stubs; build continues regardless.
- **`.githooks/pre-push`**: cross-platform bash hook (detects `pwsh` then `powershell`,
  skips gracefully if neither available). Blocks push on MISSING keys; warns on STALE keys.
- **`CLAUDE.md`**: documents `git config core.hooksPath .githooks` for hook activation.

### Fixed — startup report INFO level (STARTUP-REPORT-INFO-LEVEL)

- **`ctld.startupReport`** : ajout du niveau `INFO` — log-only, aucun `outText` écran.
  `[OK]` n'est écrit que si le collecteur est totalement vide (toutes sévérités confondues).
- **INIT-E** (`CTLDCoreManager._initExtractableGroups`) : sévérité `NOTICE` → `INFO`.
  Les 25 noms fictifs `extract1`–`extract25` de la config par défaut ne génèrent plus
  aucun message à l'écran ; les entrées restent visibles dans `DCS.log` sous
  `CTLD_STARTUP_REPORT` pour un MM qui consulte le log.
- **ADR 0010** amendé : table des sévérités étendue à trois niveaux (ERROR / NOTICE / INFO).

### Fixed — i18n dictionary sync (FIX-I18N-DICT-SYNC)

- **`generate_i18n_dicts.ps1`**: fixed `$repoRoot` path (was one level too shallow — `tools/`
  instead of repo root — causing the script to scan `tools/src/` and silently report "0 keys").
  Now matches the `merge_CTLD.ps1` pattern: `Resolve-Path (Join-Path $scriptDir "..\..")`.
- **72 missing keys synced** to all four dictionaries (EN/FR/ES/KO). EN values filled from the
  key itself; ES/KO remain empty stubs per policy.
- **62 FR translations** filled in for all newly-synced keys, including all primary menu labels
  (`Troop Commands` → `Commandes de troupes`, `Crate Commands` → `Commandes de caisses`,
  `Vehicle Commands` → `Commandes de véhicules`, `Request Equipment` → `Demander de l'équipement`,
  `Smoke` → `Fumée`, etc.) and all pilot-facing messages. Dictionary versions bumped 1.8 → 1.9.

### Added — unified startup report (STARTUP-REPORT-UNIFIED)

- **`ctld.startupReport`** collector in `CTLD_utils`: `add(severity, source, message)` feeds
  init/config diagnostics from any manager; `flush()` called once at end of `ctld.initialize()`
  consolidates everything.
- **`DCS.log` banner**: `=== CTLD_STARTUP_REPORT ===` always written at startup — searchable,
  even on a clean config (`[OK] No issues detected.`).
- **Single `outText`** on screen when issues exist: NOTICE entries shown in full (player-facing
  too); ERROR entries produce a single alarm banner directing the MM to search
  `CTLD_STARTUP_REPORT` in `DCS.log`. Clean config = total silence.
- **Migration**: `CTLDCrateManager` (invalid mixedSet), `CTLDZoneManager` (zone validation),
  `ctld.addCrate` (duplicate weight), `ctld.runUserSetup` (callback failures),
  `CTLDCoreManager` INIT-E (missing extractableGroup) all routed through the collector.
  The 5-second `timer.scheduleFunction` delay on crate errors is eliminated.
- **ADR 0010**: two-family separation — Family 1 (init/config) via `ctld.startupReport`,
  Family 2 (runtime/dev) via `ctld.utils.log`. No bare `outText` in `src/` init code.
- **i18n**: alarm banner and INIT-E notice translated EN + FR (ES/KO stubs).

### Fixed — interface language is now a real setting (CTLD-TOOLS-TUI-POLISH)

- `i18n_lang` (the CTLD interface language, en/fr/es/ko) can now be set from the
  user-config. `ctld.tr` resolves the active language via `ctld.gs("i18n_lang")`
  (user-config wins), falling back to the module global `ctld.i18n_lang` (the legacy
  "edit CTLD_i18n.lua" method still works), then `"en"`. Previously it was a bare global
  read only by `tr`, so setting it from the user-config silently did nothing. It is
  surfaced in the ctld-tools TUI with a value list via the schema (`default: en`,
  `choices: [en, fr, es, ko]`) — deliberately **not** added to the engine defaults, so
  the legacy global keeps working.
- **Setting descriptions in the TUI**: `CTLD_config_schema.yaml` now carries a bilingual
  `description` per setting (seeded from the mission-maker config docs, 73 settings). The
  "Set setting" picker shows each setting's description in the current language and lets
  you **search by it** (filter matches name *and* description). The schema is embedded in
  the reference bundle; it is now the source of truth for these descriptions.
- **Double-click launches the TUI**: run with no command in an interactive terminal —
  including a double-click of `ctld-tools.exe` from Explorer — now opens the TUI directly
  (VMCT approach). Docs note the Windows **Unblock** step for a downloaded `.exe`.

### Tooling — ctld-tools: interactive TUI + embedded reference (CTLD-TOOLS-TUI)

- **`ctld-tools tui`**: a full-screen **textual** console for Mission Makers — a structured editor of
  the `user-config.yaml` (settings / crates / troops / arrays) with **filter-as-you-type pickers**
  (DCS types, catalogue crates/troops), **live validation**, and **save / generate / inject** in one
  place. Generation is refused while any validation error remains.
- **Actions**: three buttons — **Add / Remove / Patch** — each followed by a type chooser (only the
  valid object kinds), then a guided form. **Edit** a tree entry (`e`) reopens its form pre-filled to
  fix it in place; **delete** (with confirmation); **undo / redo** (Ctrl+Z / Ctrl+Y). **Patch** now
  works on troop groups too.
- **Settings help**: Set setting picks from the ~108 scalar settings via a filterable picker, showing
  and pre-filling each setting's default; an unknown setting is flagged (warning, with a suggestion).
  The embedded reference bundle now carries the scalar settings and their defaults. Boolean and
  fixed-value settings are chosen from a **list** (true/false, or an enum such as `JTAC_lock`); the
  allowed values come from a new authoring schema `src/CTLD_config_schema.yaml` (additive, not used
  by the build), folded into the embedded bundle.
- **Unsaved-changes guard**: quitting the TUI with unsaved edits asks for confirmation and shows how
  long ago the last save was.
- **Crate weight uniqueness on patch**: validation now also flags a `patch` that re-weights a crate
  onto an already-used weight (previously only `add` was checked); `gen-user` maps a patch's
  `weight_kg` to the runtime `weight` key, as `add` already did.
- **Fixed file names**: Save always writes the same `user-config.yaml` and Generate the canonical
  `CTLD_userConfig.lua` beside it (no path prompt); the TUI **auto-loads** `user-config.yaml` on
  start if it exists. Inject opens a **file browser** (DirectoryTree filtered to `.miz`) to pick the
  mission.
- **Internationalisation (EN + FR)**: the TUI and the validation messages follow the **OS language**;
  force it with `--lang` or `CTLD_LANG`. Tiny stdlib layer (flat JSON catalogs, `data/locales/`),
  modelled on VMCT.
- **Runtime**: new `ctld.patchTroopGroup(name, patch)` helper in `CTLD_userSetup.lua` (mirrors
  `patchCrate`), so a troop group can be patched by name from the `user-config`.
- **Embedded reference**: the catalogue is now bundled in the tool (`ctld_tools/data/reference.json`,
  generated from `src/` by the new `gen-reference` build step and committed, golden-tested for
  parity). `Reference.from_embedded()` is the default for `validate` / `gen-user` / `tui`, so the MM
  needs **only the `.exe`** — no CTLD `src/`. `--src` stays as a dev override.
- **lupa is now build-time-only** (moved to the `dev` group, imported lazily): the MM `.exe` ships
  without lupa or the native Lua binary. Only `gen-reference` / `gen-config` / `extract` use it.
- Edit logic (`EditModel`) and the picker filter are pure modules, unit-tested independently of the
  textual UI; a Pilot smoke test proves the UI↔model wiring. See [ADR 0009](dev/adr/0009-external-yaml-authoring-ctld-tools.md).
- Docs: `mission-maker/ctld-tools.md` (EN + FR) gains the interactive-editor section and the
  embedded-reference note (`--src` no longer required).

### Tooling — ctld-tools: automatic `.miz` injection (CTLD-TOOLS-MIZ-INJECT)

- **`ctld-tools inject`**: inserts a generated `CTLD_userConfig.lua` into a `.miz` as a **MISSION
  START trigger placed first** (runs before the CTLD trigger), **idempotently** (re-injection
  updates the same trigger, matched by comment). The mission `trig`/`trigrules` tables are patched
  in place — existing triggers are shifted and their in-code `[idx]` self-references rewritten (the
  VMCT mission-builder approach).
- Vendored `luadata` (parse/serialize the Lua `mission`, indices kept as dict keys) under
  `ctld_tools/vendor/` (excluded from lint/type/coverage). Tested end to end: injected mission
  reparses, is valid Lua, and re-injection stays single. **Final validation is a load in DCS.**
- Docs: `mission-maker/ctld-tools.md` (EN + FR) gains the injection flow, with a back-up + test-in-DCS
  warning.

### Feature — Anchored zones via DCS Moving Zone (FEAT-MOVING-ZONE)

- `CTLDLogisticZone` and `CTLDTroopZone`: `getCenter()` now calls `trigger.misc.getZone()` at
  every invocation — Moving Zones (trigger zones attached to a unit in the ME) follow their anchor
  unit live; fixed zones are transparent (same behavior).
- Zone discovery (`_discoverTRZ` / `_discoverLGZ`): detect `linkUnit` in
  `env.mission.triggers.zones` at init and resolve the anchor unit name via `coalition.getGroups()`.
- `isDynamic()` / `isAlive()` extended on both zone entity types to cover Moving Zone anchors;
  `isAlive()` returns false when the anchor unit is destroyed.
- Polygon Moving Zones: vertex relative offsets stored at init, reconstructed to absolute
  coordinates from the live center in `isInZone()`.
- `CTLDTroopZone:isDynamic()` and `isAlive()` added (previously absent).

### Tooling — ctld-tools finalize: gen-au-build, `.exe` distribution, MM docs (CTLD-TOOLS-FINALIZE)

- **gen-au-build**: `merge_CTLD.ps1` now regenerates `src/CTLD_config_defaults.lua` from
  `CTLD_config.yaml` via `ctld-tools` on **every build** — it is a git-ignored artifact, no longer
  committed. The `build` + `busted` CI jobs and `release.yml` gain `setup-python` + poetry; the drift
  check is dropped (the file is always fresh). Dev workflow is now simply "edit the YAML, rebuild".
- **`ctld-tools.exe`** is built (PyInstaller, lupa + datamine bundled) and attached to each Release
  by a **separate `build-exe` job**, isolated so a packaging issue never blocks the `CTLD.lua`
  release. Verified end to end (the exe runs `validate` with the embedded Lua runtime + type set).
- **Docs**: dedicated `mission-maker/ctld-tools.md` page (EN + FR), with the full `user-config.yaml`
  format, commands and examples (block + flow), linked in the site nav.

### Tooling — Mission Maker YAML authoring: `validate` + `gen-user` (CTLD-TOOLS-USERCONFIG)

- **`ctld-tools` gains the MM volet**: `validate` (checks a `user-config.yaml` against the reference
  catalogue + embedded DCS type set, reporting errors with suggestions) and `gen-user` (compiles
  `add` / `remove` / `patch` operations into a `CTLD_userConfig.lua` calling the `ctld.userSetup`
  helpers). Mission Makers target crates and troop groups **by name** — ctld-tools resolves names to
  the unique weight the runtime uses, and flags unknown/ambiguous names.
- **`gen-user --scaffold`** writes a commented starter `user-config.yaml` (block + flow styles).
- **Embedded datamine**: a machine-readable DCS type set (`dcs_types.json`) is bundled in the
  package (kept in sync with `tests/data/dcs_types.lua`) for offline `unit` validation.
- **Distribution**: `release.yml` builds and attaches **`ctld-tools.exe`** (PyInstaller), isolated so
  a packaging hiccup never blocks the `CTLD.lua` release.
- Docs: `mission-maker/configuration.md` (EN + FR) present the YAML authoring flow as recommended.

### Tooling — engine config as YAML source of truth + `ctld-tools` (CTLD-TOOLS-CONFIG)

- **Engine defaults moved out of Lua into `src/CTLD_config.yaml`** (sectioned MM-facing / advanced),
  now the single source of truth. `CTLDConfig:load()` copies a generated `ctld.__configDefaults`
  table (`src/CTLD_config_defaults.lua`) instead of writing ~800 lines of defaults inline; the
  `TEMPLATES` block and the user-YAML merge are unchanged. No in-game behaviour change.
- **New `ctld-tools` Python package** (isolated poetry sub-project `tools/ctld-tools/`, following the
  VMCT stack: typer, ruamel.yaml, lupa, pytest + ruff + mypy): `extract` (one-shot Lua→YAML) and
  `gen-config` (YAML→Lua, re-emitting `ctld.tr()` on desc/name). See ADR 0009.
- **CI**: new `python-quality` workflow (ruff + mypy + pytest). Parity is guarded by a frozen
  reference (yaml→lua→settings == original, with a distinctive translator proving the `ctld.tr`
  wrappers) and a drift check (committed generated Lua == fresh `gen-config`).
- The generated `CTLD_config_defaults.lua` is committed (VEAF pattern) and merged after the
  `CTLD_i18n_*` modules (it calls `ctld.tr` at load time).

### Feature — safe Mission Maker config API `ctld.userSetup` (FEAT-USERCONFIG-API)

- **New `ctld.userSetup` API**: Mission Makers customise the complex config tables from setup
  callbacks instead of the silently-broken Section 2 of `CTLD_userConfig.lua` (which called
  `CTLDConfig.get()` before CTLD had defined it). Helpers on `ctld`: `addCrate`, `removeCrate`,
  `patchCrate` (deep-merge one level), `addTroopGroup`, `removeTroopGroup`, `addTo`, `logDefaults`.
  Each callback runs guarded, so a failing one warns without aborting the others or the mission.
- **`injectAACrates` relocated** from `CTLDCrateManager:_processSpawnableCrates()` to
  `ctld.initialize()` (before the userSetup callbacks), so the AA-system crate sections are visible
  and patchable from a callback. `ctld.initialize()` is now the single place that materialises the
  full config: defaults → AA injection → userSetup callbacks → managers.
- **`CTLD_userConfig.lua` template rewritten**: the broken Section 2 (direct `CTLDConfig.get()`
  edits) is replaced by documented `ctld.userSetup` examples + per-table field schemas; the
  test-only debug block (with its hardcoded `aiZones`) is removed; Section 1 scalar defaults
  corrected (`parachuteMinAltitude*` = 152, `JTAC_droneAltitude` = 4000).
- **Docs**: `mission-maker/configuration.md` (EN + FR) updated to the callback-based flow.

### Tooling — release pre-release channel + `published-latest` (RELEASE-RC-CHANNEL)

- **`release.yml`**: a `-rc`-suffixed version (e.g. `published-v2.0.0-rc1`) now publishes the GitHub
  Release as a **pre-release**, and a new floating **`published-latest`** tag tracks the last
  **stable** release (advanced only by a non-rc release; a pre-release leaves it on the previous
  stable). Trigger model unchanged (tag-driven `published-v*`); `published-latest` is not matched by
  that glob, so it does not re-trigger the workflow.
- **`release` skill**: rc-aware — supports an `x.y.z-rcN` target, keeps `## [Unreleased]` open for a
  pre-release (only a stable release freezes it to `## [x.y.z] — date`), and documents the CD effect
  of an rc vs stable tag.
- **Docs**: `developer/workflow.md` (EN+FR) gains a "Release process" section describing the
  tag-driven flow and the rc/stable channels; corrected the stale "releases promoted to master"
  wording (`master` is not wired to release automation).

### Tooling — dev-local martyr load via `CTLD_DEV_ROOT` (DEV-LOCAL-MIZ)

- **Test mission (`Test_CTLDNEXT_01.miz`, the "martyr")**: the MISSION START trigger now loads
  `CTLD.lua` from a per-developer `CTLD_DEV_ROOT` environment variable instead of a hardcoded
  absolute path. The committed `.miz` no longer carries any machine-specific path (no more git
  noise / leaked personal paths). The trigger is hardened to fail loudly (log + on-screen) on a
  sanitized DCS install, an unset variable, or a bad path. The dead `ctldLogPath = "C:/CTLD.lua"`
  line is removed.
- **Docs**: the live-DCS testing page (`integration-testing`, L1–L6) moved into `docs/developer/`
  and gained a "Loading your build into the test mission (martyr)" section (de-sanitize DCS,
  `setx CTLD_DEV_ROOT`, restart DCS). The `dcs-runtime-debug` skill's `CTLD.log` section is
  realigned onto on-demand `diag_enable_ctld_log.lua` injection (it no longer references a
  `ctldLogPath` set in the `.miz`).

### Tooling — CHANGELOG guard + index-in-PR convention (CHORE-DOC-GATES)

- **New CI job `changelog-guard`**: a pull request that touches `src/**` must also update
  `CHANGELOG.md`, or the check fails. Escape hatch: label the PR `skip-changelog`. Runs on pull
  requests only. Root-cause fix for three lots that merged without a CHANGELOG entry (#36/#37/#38).
- **Workflow docs**: `CLAUDE.md` and `dev/agents/issue-tracker.md` now state that a lot's
  `.backlog/README.md` index line is set to `merged (PR #NN)` **within the delivering PR** (covered
  by review), never left `pending merge` for a separate post-merge commit. The PR template's
  CHANGELOG checkbox points to the `skip-changelog` escape hatch.

### Bug fixes — plugin crate instant refresh (FIX-PLUGIN-CRATE-INSTANT-REFRESH)

- **Fix**: a scene crate injected after init (`_injectSceneCrate`, e.g. a post-init scene
  plugin) now refreshes the transport players' Request Equipment menu immediately instead of
  waiting for the next 10s poll cycle — the crate appears in the menu as soon as the plugin
  loads.

### Bug fixes — LGZ ground poll nil `_isFlying` (FIX-LGZ-POLL-NIL-ISFLYING)

- **Fix**: the LGZ ground-position poll no longer skips players that have never flown
  (`_isFlying == nil`). Guard changed from `== false` to `~= true`, so a nil flight state is
  treated as ground. Regression test added; diagnosed via dcs-bridge (2026-07-19).

### Config validation — extend type collector coverage (TEST-TYPENAME-VALIDATION)

- **`CTLDTypeCollector.collect()`** extended to cover `aiZones[*].vehicleStock`,
  `capabilitiesByType[*].loadableVehiclesRED/BLUE`, and `aiZones[*].vehicleTypes` — closing the
  CI type-linter gap that let the invalid `"M1025 HMMWV Armament"` typeName through to a silent
  DCS spawn substitution.

### Build — separate user config template from deliverable (USERCONFIG-LOADING)

- **`CTLD_userConfig.lua` removed from the build merge**: the MM configuration template is no
  longer embedded in `CTLD.lua`. It is delivered as a standalone file in `dist/` for Mission
  Makers to customise and load via a `DO SCRIPT FILE` trigger **before** `CTLD.lua`.
- **New `CTLD_bootstrap.lua`**: the engine bootstrap (`ctld.initialize()` + auto-start guard)
  extracted into its own source file, merged last into `CTLD.lua`. `CTLD.lua` continues to
  auto-start with factory defaults — no breaking change for existing missions.
- **`dist/CTLD_userConfig.lua`** produced by the build script alongside `CTLD.lua`.

### DCS integration testing — plugin post-init contract (TEST-PLUGIN-POSTINIT)

- **F-124** (`noPlayer`, tier `auto`): new L3 scenario verifying the SCENE-PLUGINS post-init
  contract end-to-end in live DCS — `registerSceneModel` called after init adds the model to the
  scene registry; `deferMenuSection` called after init routes directly into `_menuSections` without
  queuing in `_deferredSections`; `requiresCtld` version mismatch logs WARN but still registers
  the model (soft-fail).

### Bug fixes — AI transport C2 (virtual stock) path

- **Fix (Bug 1)**: C2 virtual-stock path no longer activates when a physical vehicle is
  present in the pickup zone but exceeds the helicopter's weight limit. Guard changed from
  `not physicalLoaded` to `not physicalLoaded and not physicalPresent`, matching the
  existing code comment.
- **Fix (Bug 2a)**: invalid DCS typeName `"M1025 HMMWV Armament"` replaced by
  `"M1045 HMMWV TOW"` in the example `vehicleStock` config and all documentation. The
  former caused a silent DCS Leopard-2 substitution at vehicle spawn time.
- **Test**: `F-176` updated to reflect `M1045 HMMWV TOW`; `scenario_mt08b_weight_exceeded`
  (`auto-slow`) added as end-to-end regression — confirms no spawn at dropoff when C1
  rejects the physical vehicle on weight. PASS 7/7.

### Tooling — test taxonomy formalisation

- **Docs**: `CONTEXT.md` Testing terms section rewritten with canonical tier definitions
  (`auto`, `auto-check`, `auto-slow`, `human`, `disabled`), banned aliases (`ia`, `--no-ai`),
  L1–L6 level table, and headless sweep definition.
- **ADR 0006**: documents the `disabled` tier quarantine pattern for scenarios blocked by
  external DCS issues (pathfinding, missing mod).
- **Fix**: `mt08` and `mt14` Land waypoints moved to open flat terrain away from urban areas;
  both scenarios retagged `disabled` → `auto-slow`. MT-08 PASS 12/12, MT-14 PASS.
- **Fix**: stale `recette/` paths in `tests/manual_test_sequences.md` (MT-06 prerequisites)
  corrected to `tests/dcs/util/`.

### Asset validation — no more runtime probe (ASSET-VALIDATION-REVAMP)

- **BREAKING (behavioural)**: CTLD no longer probe-spawns objects at mission start to validate DCS
  type names. `CTLD_modValidator` is removed. The probe wasted resources and fired real
  `S_EVENT_BIRTH`/destroy events that custom mission handlers could observe (ADR 0007).
- **New**: `CTLDTypeCollector` — one source of truth for the DCS types a mission configures
  (registry incl. GROUND `unitType(coalitionId)`, `spawnableCrates`, AA templates, `loadableGroups`)
  and the declared mod types. Fixes a gap where GROUND group unit types were skipped by the scene
  asset gate.
- **New**: optional dev-time **asset-check companion** (`CTLD_asset_check.lua`, a release asset) — a
  mission maker loads it after CTLD during development and it WARNs on unknown configured types (pure
  lookup, no spawning). See [Validating your config](docs/mission-maker/asset-validation.md).
- **New**: `modTypes` config setting to declare a mission's own non-stock (mod) types.
- Custom troop `componentTypes` are used as-is at runtime (no more probe fallback to a standard
  soldier); validity is a dev-time concern now.

### Scenes — pluggable scenes (SCENE-PLUGINS)

- **BREAKING**: the **Metal FARP** scene is no longer bundled in `CTLD.lua`. It is now an opt-in
  **plugin** in the new [`VEAF/CTLD_plugins`](https://github.com/VEAF/CTLD_plugins) repository.
  Missions that use Metal FARP must load its plugin `.lua` from a **mission-start trigger, after
  CTLD** (see the [Scenes & FOB guide](docs/mission-maker/scenes-fob.md#plugin-scenes) and the
  [migration guide](docs/developer/migration-v1-v2.md)). This removes the mod-dependent scene — and
  the warning it printed at every mission start — from the core deliverable.
- **Scenes are now load-position-independent**: the same scene source works whether merged into
  `CTLD.lua` or loaded as a plugin after CTLD. `CTLDPlayerManager.deferMenuSection` routes to the
  live manager when called after init, so a plugin scene's radio submenu still attaches.
- **Change**: scene DCS-asset validation moved from a runtime probe to a **design-time busted
  hard-gate** (datamine set ∪ per-scene `modTypes`). The runtime scene audit
  (`_auditAfterModValidator`) and its `requiresMod` warning were removed; `CTLD_modValidator`
  (crates/troops) is unchanged. A scene may declare `requiresCtld` to warn on an incompatible CTLD.

### Docs — README cleanup

- **Fix**: README H1 renamed from the stale `DCS-CTLD Next` temporary-repo title to `CTLD`.
- **Restructure**: `Pack Equipt` and `Virtual Slingload` demoted from `##` to `###` and moved
  inside `Crate Operations` (their parent workflow, and already grouped under **Crate Commands**
  in the F10 menu); `AA System Construction` relocated to immediately follow `Crate Operations`.
- **Restructure**: `Developer Guide` (a prose block duplicating the published docs site) replaced
  by a `Documentation` section linking directly to the pilot, mission maker and developer guides.
- Table of Contents updated to match the new section hierarchy.

### Bug fixes (FullGas review round)

- **Fix**: whole-vehicle spawn from the **Request Equipment** menu (Feature Q) was silently
  disabled — `refreshRequestEquipmentSection` hardcoded `spawnAsVehicle=false` after a DCS-cargo
  refactor dropped the loadable-vehicle detection. Restored: a transport with
  `canTransportWholeVehicle` again spawns a whole vehicle for its loadable types.
- **Fix**: AI-zone stock validation — dropoff-only zones no longer receive a bogus
  `pickMaxStock`, and an invalid `troopStock` (a legacy scalar like `0`/`-1`/`10`, or an empty
  table, instead of a `{[templateName]=N}` table) now emits a clear config WARN.

### DCS integration testing — first live validation

- **Fix**: `missions/Test_CTLDNEXT_01.miz`'s embedded `beacon.ogg` (420KB) broke the DCS Mission
  Editor's own unpacker on load (`VFS_open_write: Can't create file ...beacon.ogg`) — replaced
  with a 4-byte stub (source preserved at `assets/beacon.ogg`; no test scenario depends on
  audio). Root cause is a DCS Mission Editor bug, not a zip-structure issue (verified: intact
  archive, explicit zip directory entries made no difference).
- **Fix**: `Test_CTLDNEXT_01.miz`'s startup trigger now loads `CTLD.lua` from a real path, sets
  a valid `ctldLogPath`, and injects `dcs-bridge.lua` (replacing the old Witchcraft injection)
  with the `dcsBridge = { host, port }` config `dcs-bridge.lua` needs to actually connect to
  `dcs-serve` (undocumented gotcha — flagged upstream as `VEAF-dcs-bridge` `LOT-013`).
- **Fix**: `tools/integration-runner/run_scenarios.py` crashed on Windows consoles (`cp1252`)
  when a scenario's verdict message contained non-ASCII characters — `stdout`/`stderr` now
  forced to UTF-8.
- `integration-testing` skill documents the `dcsBridge` port-config prerequisite and the
  DCS-editor `beacon.ogg`-class bug (large embedded `l10n/DEFAULT/` resources).
- First full live run (`--no-ai`, 45 scenarios) against a real DCS mission: 27/45 passed after a
  mission reload cleared cross-scenario state contamination between 4 vehicle/JTAC-family
  scenarios (F-120/F-121/F-122/F-123); 18 failures total. 8 were fixed by the FullGas review
  round above; the remaining 10 (`FIX-LIVE-DCS-FAILURES` lot) turned out to be the same class of
  cross-scenario state contamination, not real bugs — a fresh mission reload cleared all of them
  (48/48 `auto`/`auto-check` scenarios green, confirmed on two consecutive fresh runs).

### DCS integration testing — pilot-scenario catch-up (`CATCH-UP-PILOT-SCENARIOS`)

- **Fix**: `CTLDTroopManager:refreshMenuSection` always computed flight state live via
  `_isInAir(unit)`, unlike `CTLDCrateManager:refreshCrateFlightSection` which accepts an
  `overrideInAir` param so `onTakeoff`/`onLand` can force the correct state immediately
  (`S_EVENT_LAND`/`TAKEOFF` fire before `ctld.utils.inAir()`'s speed/AGL threshold settles).
  Found live: right after landing, "Parachute Troops" stayed visible and "Disembark Troops"
  stayed hidden. `refreshMenuSection` now takes the same `overrideInAir` param, wired through
  `onTakeoff`/`onLand`/the flight-state poller.
- Added `tools/integration-runner/run_ia_scenario.py`: an interactive terminal runner for
  `ia`-tier `pilotActive`/`pilotPassive` scenarios that self-verify (most of them) — no AI
  needed to drive the injection/polling loop, just a live pilot. Re-running the same command
  resets any stuck state first (crash recovery), instead of requiring a DCS restart.
- Bumped `HUMAN_TIMEOUT_S` 300s→3600s in the two L5 menu-visual scenarios and the
  `_template_pilotActive.lua` template — 5 minutes was a source of false FAILs, not a useful
  safety net, for a step that's meant to be answered at a real pilot's pace.
- **Mistagging found**: `scenarioTroopsFullCycle_v2.lua`, `scenario_extract_menu.lua`,
  `scenario_jtac_crate_pack.lua`, `scenario_feature_k_jtac_vehicle.lua` were all tagged `ia` by
  the `pilotPassive/` folder-blanket default, but none check real flight state or wait on F10 —
  only a BLUE slot occupied for position/groupId. Retagged `auto-check`, now runnable via
  `run_scenarios.py --no-ai` too. `run_scenarios.py` gained the same `RUNNING`-verdict
  re-injection support `run_ia_scenario.py` already had (previously it failed `RUNNING`
  outright, assuming a physical action was always needed).
- **Fix**: `scenarioTroopsFullCycle_v2.lua`'s step 7 (destroys 4 targets on a timer, validates
  JTAC reacquisition) had no guard against re-entry while its ~50s monitoring window was still
  running — `run_ia_scenario.py` re-injecting every 2s on `RUNNING` raced a second concurrent
  destroy/snapshot timer against the first, corrupting the claim log. Added a re-entry guard
  and exposed `_SCN_TFC_CLEANUP` (this scenario had no external-reset hook at all; a `FAIL`
  inside `check()` left `_G[STEP_N]` stuck re-validating stale data on any re-run).
- **Fix**: `run_ia_scenario.py` only printed progress when the verdict *token* changed — a
  multi-step `RUNNING` scenario's message advances every step while the token stays `RUNNING`
  throughout, so a long-but-healthy step looked indistinguishable from a hang. Now prints on
  any message change.
- **Tier audit (ticket 04)**: `scenario_multigroup_transport`, `scenario_weight_aggregation`,
  `scenario_unpack_jtac_drone`, `scenario_farp_repack` retagged `ia`→`auto-check` (none need
  piloting — just a BLUE slot). Only `scenario_warehouse_cycle` remains genuine `ia (fly)`.
- **Fix**: `scenario_farp_repack.lua` referenced the dead FullGas `ctld_test` framework (nil,
  same cause as the 194 relics) — replaced with a local `getTransport()`. It also never emitted
  a terminal verdict (looped 1→2→99→1 forever under the re-inject loop) — added a `_done` flag
  so the summary step returns `PASS`. Plus a premature-reinjection retry guard (step 2 waited
  for `playSceneAtPos` to register the scene instead of a false immediate `fail()`).
- **Fix**: `scenario_unpack_jtac_drone.lua` V3/V4 asserted the drone had *no* target after its
  spawned RED unit was destroyed — but a mission RED unit (`Sol_g-2`, 4135m) is inside the
  drone's lase range, so it correctly re-tasks. Rewrote V3/V4 to assert the drone no longer
  lases the *specific destroyed unit* (re-tasking to any other in-range enemy is correct CTLD
  behaviour). Also exposed `_SCN_JTACDRONE_INSTR` (it only printed to the DCS screen) and made
  each VERIFY publish its result there for live CLI progress; same missing-`_INSTR` gap fixed
  in `scenario_p2_fob_parachute` / `p3_csfarp_parachute` / `p4_metal_farp`.
- `run_ia_scenario.py` gained an elapsed `[mm:ss]` stamp on every line, a periodic heartbeat
  (`--heartbeat`, default 30s) echoing the last real progress line, and tolerance for transient
  poll errors (`--max-errors`, default 5) so a single HTTP 504 mid-run no longer aborts a
  13-minute scenario.

### CI / tooling

- **CI covers `develop`** — pushes to `develop` and PRs targeting `develop` now run the full
  pipeline (previously only `master`/`feature_*`).
- **Single build source** — the CI build job calls `tools/build/merge_CTLD.ps1` instead of a
  duplicated inline merge, so `CTLD.lua` is produced one canonical way.
- **Coverage ratchet** — the busted job measures coverage and enforces a floor that only ever
  rises (`COVERAGE_FLOOR`).
- **Secret scanning** — gitleaks runs on push and PR.
- **Formatting** — added `stylua.toml`; CI enforcement is deferred to a dedicated stylua-adoption
  lot (style-config sign-off + reviewed baseline reformat) rather than a noisy report-only job.
- **Repo hygiene** — `dependabot.yml` (github-actions), `CODEOWNERS`, issue/PR templates.
- **Bumped GitHub Actions** — `actions/checkout` and `actions/upload-artifact` v4 → v7.
- **Removed the broken `docs` job** — docs publication moves to the DOC-MKDOCS lot (no `mkdocs.yml`
  exists yet).

### Documentation (internal)

- **Architecture Decision Records** — added `dev/adr/` with the key retroactive decisions of the
  v2.0.0 rewrite (modular tree + build, OOP Manager/Entity, MIST removal, legacy API, repack→pack).

### Documentation

- **Docs publishing infrastructure** — `mkdocs.yml` (material, `mkdocs-static-i18n` EN default + FR,
  `mike` versioning) + a `docs.yml` workflow deploying to the repo's `gh-pages` (`develop` → `dev`,
  `master` → `latest`). Content restructure/translation is deferred to the DOC-TECH / DOC-USER-ROLES lots.
- **Developer documentation refonte (DOC-TECH)** — consolidated `docs/dev-guide.md`,
  `docs/api-reference.md` and `migration/specs/` into a single, coherent, **bilingual (EN + FR)**
  `docs/developer/` section: `index`, `workflow` (new — backlog process, Git Flow, TDD, quality
  gates, authoring skills), `architecture`, ten `subsystems/` pages, `events`, `i18n`,
  `building-and-testing`, `migration-v1-v2`, `api-reference`, `design-spec`. Every page was
  verified against current `src/` and corrected for drift (stale method names, TRZ naming, dead
  states, `Repack`→`pack`, etc.). Old sources and `migration/specs/` removed; broken links and
  gaps fixed; `mkdocs build --strict` is clean.
- **User guide split by role (DOC-USER-ROLES)** — split the 2062-line monolithic
  `docs/missionmaker_guide.md` into two **bilingual (EN + FR)** role-based sections:
  `docs/pilot/` (in-flight F10 operations — troop transport, crates, vehicles, sling-load,
  parachute, JTAC, recon, beacons, smoke, pack) and `docs/mission-maker/` (Mission Editor + config
  setup — configuration, zones, scenes & FOB, crate catalogue, minefield, translations, legacy API).
  Mixed sections were reorganised by subsection (config → mission-maker, F10 actions → pilot).
  Every page was verified against current `src/` and corrected for drift (menu paths
  `F10 → CTLD → …`, stale config keys, dead request-vehicle branch, AA template counts, legacy
  wrapper signatures, no `EXZ` prefix, etc.). The monolith removed; nav gains Pilot + Mission Maker
  sections; broken links fixed; `mkdocs build --strict` clean.
- **Completed FR coverage** — added the missing French versions of the site home (`docs/index.fr.md`)
  and the Integration Testing page (`docs/recette-procedure.fr.md`), so the FR site no longer falls
  back to English on any page.

### Fixed

- **Stale i18n header comments** — `src/CTLD_i18n*.lua` headers said translation version `1.7`
  (actual `1.8`) and referenced regenerating a non-existent "loader"; corrected to match the code.

### Release

- **Release process** — a `release` skill (consolidates the CHANGELOG into community-oriented
  `RELEASE_NOTES.md`, bumps `ctld.VERSION`, opens a `release/x.y.z` PR) and a dedicated
  `release.yml` workflow triggered by the `published-v*` tag (rebuilds `CTLD.lua` and publishes
  the GitHub Release). The old `release` job and `v*` trigger were moved out of `ci.yml`.

### Tooling

- **Offline config type linter** — a vendored set of known DCS type names
  (`tests/data/dcs_types.lua`, generated from Quaggles/dcs-lua-datamine by
  `tools/dcs-data/gen_dcs_types.py`, not shipped) + a busted spec that reports configured type
  names not in the stock set (likely typos). Runtime `CTLD_modValidator` is unchanged.

### DCS integration testing

- **Migrated from Witchcraft to VEAF-dcs-bridge** — `tests/dcs/` scenarios now inject via
  `dcs-client mcp` / `exec_lua` (project `.mcp.json`) instead of the Witchcraft Node.js bridge.
- **Return contract** — every scenario returns (and mirrors into `_G["_SCN_<ID>_RESULT"]`) a
  parsable verdict: `PASS[ <p>/<t>]`, `FAIL[ <f>/<t>]: <reasons>`, `ABORT: <msg>`, `RUNNING[:
  <detail>]`, or `STARTED` for async scenarios. Documented in the new `integration-testing` skill.
- **79 scenarios migrated** to the new contract (`noPlayer`, `pilotActive`, `pilotPassive`); the
  four `_template_*.lua` templates updated to match.
- **`integration-testing` skill** added, replacing `.claude/witchcraft-workflow.md` (removed).
  The `.vscode/tasks.json` Witchcraft task is also removed.
- **Dev setup** — `tools/dcs-bridge/install.ps1` installs VEAF-dcs-bridge into a project-local,
  gitignored venv (`tools/dcs-bridge/venv/`); `.mcp.json` references it via
  `${CLAUDE_PROJECT_DIR}` so the `dcs-bridge` MCP server works from a fresh checkout without
  relying on the system PATH.
- Note: `tests/dcs/noPlayer/` still contains ~194 legacy FullGas scenarios (dangling
  `DCS-CTLD_FG/recette/setup.lua` reference, no `ctld_test` framework) predating this migration —
  out of scope here, tracked as `CLEANUP-LEGACY-DCS-TESTS`.
- **`@tier` tagging** — every one of the 79 scenarios and the four `_template_*.lua` templates
  now carries a `-- @tier: auto | auto-check | ia` header (43 `auto`, 2 `auto-check`, 34 `ia`),
  documented in the `integration-testing` skill. Lets `INTEGRATION-TEST-RUNNER`'s "run without
  AI" mode select scenarios that don't need a player or human/AI judgment.
- **Headless runner** — `tools/integration-runner/run_scenarios.py` (stdlib-only, no
  install step) discovers scenarios, filters by `@tier`/folder/name, drives them over
  `dcs-serve`'s REST API, polls async (`STARTED`) scenarios to resolution, and writes a JUnit
  XML report. `--no-ai` runs every `auto`/`auto-check` scenario headlessly against a live DCS
  mission; 31 stdlib unit tests cover the parsing/filtering/polling logic without needing
  `dcs-serve`. Closes the three-lot DCS-bridge triptych
  (`DCS-BRIDGE-MCP` → `INTEGRATION-TEST-TAGS` → `INTEGRATION-TEST-RUNNER`).
- **Fix**: `F-122` (JTAC lifecycle on loadVehicle/unloadVehicle) never resolved its verdict —
  a leftover gap from a migration agent cut off mid-file; now returns a proper `PASS`/`FAIL`.

### Claude Code automations (project)

- **Protective hooks** — a PreToolUse hook blocks edits to `migration/source/**` and the generated
  `CTLD.lua`; a PostToolUse hook runs luacheck on edited `src/` Lua (best-effort). See
  `tools/hooks/README.md`.
- **Review subagents** — `lua51-compliance-reviewer` and `legacy-parity-checker` under `.claude/agents/`.

---

## 2.0.0 groundwork — 2026-07-06 (bootstrap, not released)

Complete ground-up modular rewrite of DCS-CTLD as a maintainable, testable, and extensible Lua project.
Single-file deliverable (`CTLD.lua`) produced by the build system from `src/`.
Backward compatible with missions using the v1 scripting API via the legacy compatibility layer.

### Architecture

- **Modular source tree** — `src/` split into ~32 focused files concatenated by `tools/build/merge_CTLD.ps1`.
  Order controlled by `tools/build/listToMerge.txt`.
- **OOP everywhere** — all entities use `src/core/class.lua` prototype system:
  `CTLDCrate`, `CTLDTroopGroup`, `CTLDPlayer`, `CTLDBeacon`, `CTLDJTACDetector`, and all managers.
- **MIST removed** — all `mist.*` calls replaced by `ctld.utils.*`; no external dependency.
- **Legacy API** — `src/legacy/legacy_api.lua` provides 22 thin wrappers for v1 mission scripts
  (`ctld.addTroops`, `ctld.addCrates`, etc.). Drop-in for existing missions.
- **Single event bridge** — `CTLDDCSEventBridge`: one `world.addEventHandler` with internal
  delegation via `bridge:register()`. No more scattered handler registrations.
- **Version constant** — `ctld.VERSION = "2.0.0"` injected at build time into the output header.

### Features added / rewritten

- **`capabilitiesByType`** — unified per-aircraft capability table replaces the legacy per-feature
  boolean globals. Controls crates, troops, parachute, slingload, whole-vehicle transport,
  DCS native cargo integration, and slot/weight limits per aircraft type.
- **`convertNativeLoadToCTLD`** — per-aircraft flag: when `true`, a DCS-native cargo load is
  immediately converted to a CTLD-managed crate (ghost slot prevention). Required for UH-1H,
  CH-47Fbl1. Leave `false` for C-130 / Il-76 which retain DCS native cargo for ground ops and
  use the DCS native parachute function (provides 3D parachute animation on crates).
- **Scene system** — `CTLDSceneManager` + 9 built-in scenes (FARP Alpha, Countryside FARP,
  Metal FARP, FOB, Minefield…). Polar and axis step types. Mission maker can define custom scenes.
- **FARP Repack** — pack a deployed FARP back into crates; warehouse fuel snapshot preserved
  and restored at next unpack. Controlled by `enableFARPRepack`.
- **Mod Validation Guard** — `CTLDModValidator` probes all DCS type names declared in config at
  mission start. Scenes that depend on missing mod types are automatically disabled with a WARN
  outText. `step.critical = true` on a scene step aborts the scene if the spawn returns nil.
  `requiresMod` scene field triggers a WARN for mod types that cannot be auto-validated
  (heliport-type objects: DCS returns identical API values whether the mod is installed or not).
- **AI Zone config** (Feature S) — `cfg.settings["aiZones"]` table replaces brittle naming
  convention. Full control of pickup/dropoff zones, troop/vehicle stock, templates, drop mode.
- **AI Zone stock per template/type** (Feature T) — `troopStock`/`vehicleStock` per template
  name; rotation algorithm favours highest-stock eligible templates.
- **AA System construction** (Feature U) — `CTLDCrateAssemblyManager` spawns AA systems
  (HAWK, Patriot…) without crate assembly steps; AI transport integration.
- **Vehicle Pack** — pack a ground vehicle into crates at any logistics zone; unpack at
  destination for reassembly.
- **Native DCS Cargo (C-130 / Il-76)** — detection of vehicles in cargo bay bounding box;
  whole-vehicle transport without crate workflow.
- **Virtual Slingload** — hover detection, overspeed loss, release / cut menus. No DCS sling
  physics bugs.
- **Virtual Parachute** — inertia + lateral drift simulation for crates, troops, and vehicles.
  Per-aircraft altitude gates. Distinct from DCS native parachute (C-130).
- **Radio Beacons** — VHF/UHF/FM, battery timer, F10 map layer, `CTLDBeaconManager`.
- **JTAC Auto-Lase** — `CTLDJTACDetector` with laser pool (`LASER_CODE_MIN=1111..LASER_CODE_MAX=1688`),
  toggleStandby, orbit task for air JTACs.
- **Zone validation** — `_validateZoneNames()` with i18n error messages (EN/FR/ES/KO).
  Checks TRZ/LGZ/WPZ/AIZ naming, stock coherence, cargoType/vehicle transport gates.
- **i18n** — `ctld.tr()` runtime engine; EN reference + FR/ES/KO translations;
  `generate_i18n_dicts.ps1` drift detector.

### Quality

- **`.luacheckrc`** — static analysis config; `std = "lua51"`, all DCS globals declared.
- **Lua 5.1 strict** — codebase audited for Lua 5.2+ constructs (`goto`, `table.move`,
  `math.type`, `<const>`, `utf8.*`). All replaced with Lua 5.1 equivalents.
- **Nil-safety guards** — `getGroupId`, `isExist`, `getUnits`, `coalition.getGroups`,
  `Group.getByName` call sites hardened.
- **Dead code removed** — `isParachuting`, `parachuteStartAltitude`, `estimatedLandingTime`
  fields; unused `hoverStatus` and player SMK tables.
- **pcall result checks** — all `pcall()` return values checked; silent failures now log WARN.
- **Named constants** — `LASER_CODE_MIN/MAX` (CTLD_jtac.lua), `BEACON_REMOVAL_RADIUS`
  (CTLD_beacon.lua) replace hardcoded literals.
- **Menu cleanup fix** — `missionCommands.removeItemForGroup` now uses opaque `_dcsHandle`
  (was silently ignored when passed `{item.name}`).
- **inAir logic fix** — corrected inverted nil-transport guard in `CTLD_vehicle.lua`.

### CI / Tooling

- **GitHub Actions** — lint, build, busted, release artifact on tag `v*`, MkDocs deploy to
  GitHub Pages on push to master.
- **busted test suite** — `tests/ci/` L1/L2 unit tests with DCS stub environment
  (`tests/helpers/`). Coverage: config, utils, crate manager, troop group, JTAC, beacon, player.
- **DCS integration scenarios** — `tests/dcs/` Witchcraft-injected scenarios for
  pilotPassive (noPlayer) and interactive recettes.
- **Build header** — `merge_CTLD.ps1` injects version, date, and source URL into
  `CTLD.lua` output.

### Documentation

- `docs/missionmaker_guide.md` — 16 sections covering all features, zone setup, per-aircraft
  config, parachute behavior per aircraft type (C-130 native vs UH-1H/CH-47 CTLD menu), slingload,
  scenes, AI zones, scripting API, events.
- `docs/dev-guide.md` — architecture, module split, OOP pattern, event system, testing guide.
- `docs/api-reference.md` — full public API reference.
- MkDocs site deployed to GitHub Pages.

### Migration from v1

See [docs/missionmaker_guide.md §9 — Legacy API compatibility](docs/missionmaker_guide.md) and
`migration/` for the full modernization plan and per-feature spec sheets.

Key breaking changes:
- `ctld.debug = true` no longer sufficient — use `cfg.settings["debug"] = true`.
- Per-aircraft config moved to `capabilitiesByType` table (replaces `ctld.dynamicTransports` etc.).
- Zone naming for AI zones replaced by `cfg.settings["aiZones"]` config table.
- `repack` terminology replaced by `pack` everywhere (methods, config keys, menus).

---

## [1.x] — Legacy (pre-rewrite)

See `migration/MODERNIZATION-PLAN.md` for the full history of the v1 codebase and the
decision log for each architectural change made during the v2 rewrite.

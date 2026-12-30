-- ============================================================
-- CTLD_crate.lua
-- CTLDCrate entity + CTLDCrateManager singleton
--
-- Dependencies: CTLDConfig (ctld.gs), CTLDUtils, EventDispatcher
--
-- Crate lifecycle states:
--   spawned  : on ground, freshly created (never moved)
--   loaded   : inside / attached to a transport
--   falling  : in air, descending (drop or parachute)
--   landed   : on ground after a transport cycle
--   unpacked : contents deployed (terminal state)
--
-- spawnMethod values:
--   crate_spawn   : spawned from F10 menu (logistics pool)
--   vehicle_pack  : result of packing a vehicle
--   mission_maker : pre-placed by mission maker (detected via INIT-B)
--
-- NOTE: Feature A (virtual parachute) stubs are present but
--       not implemented. Search "Feature A" to locate them.
-- ============================================================

---@diagnostic disable
ctld = ctld or {}

-- ============================================================
-- CTLDCrate  (entity)
-- ============================================================

CTLDCrate = class()

CTLDCrate.STATE = {
    SPAWNED  = "spawned",
    LOADED   = "loaded",
    FALLING  = "falling",
    LANDED   = "landed",
    UNPACKED = "unpacked",
}

CTLDCrate.SPAWN_METHOD = {
    CRATE_SPAWN   = "crate_spawn",
    VEHICLE_PACK  = "vehicle_pack",
    MISSION_MAKER = "mission_maker",
    MENU_CTLD     = "menu_ctld",
}

--- Constructor.
-- @param data table:
--   crateName (string)          DCS unitName of the StaticObject
--   descriptor (table)          CTLD crate descriptor (from spawnableCrates)
--   spawnMethod (string)        CTLDCrate.SPAWN_METHOD.*
--   position (vec3)
--   coalition (number)          coalition.side.*
--   heading (number|nil)        radians, defaults to 0
--   spawnedBy (string|nil)      player name if spawned via menu
--   dcsStatic (StaticObject|nil)
function CTLDCrate:init(data)
    self.crateName    = data.crateName
    self.descriptor   = data.descriptor
    self.state        = CTLDCrate.STATE.SPAWNED
    self.spawnMethod  = data.spawnMethod
    self.spawnedBy    = data.spawnedBy or nil
    self.spawnTime    = timer.getAbsTime()
    self.position     = data.position
    self.heading      = data.heading or 0
    self.coalition    = data.coalition
    self.loadedBy     = nil
    self.loadTime     = nil
    self.dcsStatic    = data.dcsStatic or nil
    self.modelKey     = data.modelKey  or "load"
    -- A Fat Cow crate (fuel, ammo) is deployed from the hold by its cow, never unpacked on the ground.
    self.canBeUnpacked = not (data.descriptor and data.descriptor.fatCow)
    -- Feature A: virtual parachute
    self.fromParachute          = false   -- true → eligible for autoUnpack on landing
    self.droppedBy              = nil     -- unit name of the pilot who parachuted it (told if its auto-unpack fails)
    self.loadedByDCSNative      = false   -- true → native carry (DCS cargo UI): CTLD never unloads, parachutes or weighs it
    -- Feature B: virtual slingload
    self.inTransitOnSlingload   = false
    self.timestamp              = timer.getAbsTime()
    self.metadata               = {}   -- arbitrary key/value bag (e.g. warehouseSnapshot from repack)
end

--- Load the crate into a transport unit.
-- @param transport Unit
function CTLDCrate:load(transport)
    self.state         = CTLDCrate.STATE.LOADED
    self.loadedBy      = transport
    self.loadTime      = timer.getAbsTime()
    self.fromParachute = false   -- reset: a new load clears any prior parachute flag
    self.droppedBy     = nil
    self.carrierSnapshot = nil   -- never judge a new carrier by where the former one was (#390)
    -- A load is virtual carry unless the DCS-native entry path says otherwise right after this
    -- call: a flag left by an earlier native carry must not hide the crate from CTLD's actions.
    self.loadedByDCSNative = false
end

--- Unload the crate to the ground (transport is landed).
-- @param position vec3
function CTLDCrate:unload(position)
    self.state            = CTLDCrate.STATE.LANDED
    self.position         = position
    self.loadedBy         = nil
    self.loadTime         = nil
    self.loadedByDCSNative = false
end

--- Drop the crate in flight (transitions to falling).
-- @param position vec3  current air position at drop time
function CTLDCrate:drop(position)
    self.state    = CTLDCrate.STATE.FALLING
    self.position = position
    self.loadedBy = nil
    self.loadTime = nil
end

--- Mark crate as parachuting. Physics (descent rate, lateral drift, wind) are
-- computed by CTLDCrateManager:parachuteCrates() before this call.
-- @param altitude number  current altitude AGL (metres)
function CTLDCrate:startParachute(altitude)
    self.state                   = CTLDCrate.STATE.FALLING
end

--- Crate touches the ground (after falling or parachuting).
-- @param position vec3
function CTLDCrate:land(position)
    self.state         = CTLDCrate.STATE.LANDED
    self.position      = position
end

--- Mark crate as unpacked (contents deployed).
function CTLDCrate:unpack()
    self.state = CTLDCrate.STATE.UNPACKED
end

--- Destroy the associated DCS static object.
function CTLDCrate:destroy()
    if self.dcsStatic and self.dcsStatic:isExist() then
        self.dcsStatic:destroy()
    end
    self.dcsStatic = nil
end

--- Returns true if the crate is on the ground and interactable.
function CTLDCrate:isOnGround()
    if self.state ~= CTLDCrate.STATE.SPAWNED
       and self.state ~= CTLDCrate.STATE.LANDED then
        return false
    end
    -- Also verify the DCS static still physically exists (guards against crates
    -- destroyed by combat before S_EVENT_DEAD could unregister them).
    if self.dcsStatic then
        return self.dcsStatic:isExist()
    end
    -- No DCS ref (parachuted crate landing pending): trust state only
    return true
end

--- Returns true if the crate is currently in a transport.
function CTLDCrate:isLoaded()
    return self.state == CTLDCrate.STATE.LOADED
end

--- Returns true if the crate is loaded in VIRTUAL carry: loaded through the CTLD F10 menu, or a DCS
-- UI load handed over to CTLD (convertNativeLoadToCTLD). A crate in native carry (still inside the
-- aircraft through DCS's own cargo system, loadedByDCSNative) is not: it is unloaded and parachuted
-- through the DCS cargo UI, and DCS accounts for its weight itself.
-- Use this to guard CTLD's Drop / Parachute actions and the weight CTLD adds; isLoaded() answers
-- "in a transport, whatever the mode".
function CTLDCrate:isLoadedByCTLD()
    return self.state == CTLDCrate.STATE.LOADED and not self.loadedByDCSNative
end

--- Returns true if this crate can be unpacked.
-- A complete crate set anywhere on the ground can be unpacked at any time.
function CTLDCrate:canUnpack()
    if not self:isOnGround()  then return false end
    if not self.canBeUnpacked then return false end
    return true
end

-- ============================================================
-- ============================================================
-- CTLDSmokeManager  (Feature H — Smoke auto-resume)
-- Singleton. Tracks smokes dropped via CTLD menus per player.
-- When a player enables auto-resume, their smokes are re-triggered
-- every smokeAutoResumeInterval seconds (default 270s, DCS lasts ~5min).
-- ============================================================

CTLDSmokeManager = class()
local _smInstance = nil

function CTLDSmokeManager.getInstance()
    if _smInstance == nil then
        _smInstance = setmetatable({}, CTLDSmokeManager)
        -- Per-player state: { active=bool, smokes=[{pos,color,launchTime}] }
        _smInstance._players = {}
        -- Start the periodic check (every 15s — lightweight, no re-trigger unless interval reached)
        ctld.scheduler.schedule(function(_, t)
            CTLDSmokeManager.getInstance():_tick()
            return t + 15
        end, nil, timer.getTime() + 15)
    end
    return _smInstance
end

--- Returns true if the player has auto-resume enabled.
function CTLDSmokeManager:isActive(playerName)
    local p = self._players[playerName]
    if p == nil then return ctld.gs("smokeAutoResume") == true end
    return p.active == true
end

--- Toggle auto-resume for a player. Returns new state (bool).
-- Deactivating clears the stored smoke list so stale smokes are not
-- replayed if the player re-activates later.
function CTLDSmokeManager:toggle(playerName)
    if not self._players[playerName] then
        self._players[playerName] = { active = self:isActive(playerName), smokes = {} }
    end
    local newState = not self._players[playerName].active
    self._players[playerName].active = newState
    if not newState then
        self._players[playerName].smokes = {}
    end
    return newState
end

--- Register a smoke dropped by a player (called from doSmoke).
-- @param playerName string
-- @param pos        table  {x,y,z} world position (on ground)
-- @param color      number trigger.smokeColor.*
function CTLDSmokeManager:registerSmoke(playerName, pos, color)
    if not self._players[playerName] then
        self._players[playerName] = { active = ctld.gs("smokeAutoResume") == true, smokes = {} }
    end
    local list = self._players[playerName].smokes
    list[#list + 1] = { pos = pos, color = color, launchTime = timer.getTime() }
end

--- Remove all tracked smokes for a player (e.g. on disconnect).
function CTLDSmokeManager:clearSmokes(playerName)
    if self._players[playerName] then
        self._players[playerName].smokes = {}
    end
end

--- Periodic tick: re-trigger smokes whose interval has elapsed (per active player).
function CTLDSmokeManager:_tick()
    local interval = ctld.gs("smokeAutoResumeInterval")
    local now      = timer.getTime()
    for playerName, pState in pairs(self._players) do
        if pState.active then
            local list    = pState.smokes
            local newList = {}
            for _, entry in ipairs(list) do
                if now - entry.launchTime >= interval then
                    -- Re-trigger and reset the timer
                    local _sok, _serr = pcall(trigger.action.smoke, entry.pos, entry.color)
                    if not _sok then ctld.utils.log("WARN", "CTLDSmokeManager: smoke trigger failed for '%s': %s", playerName, tostring(_serr)) end
                    ctld.utils.log("INFO", "CTLDSmokeManager: auto-resume smoke for '%s'", playerName)
                    newList[#newList + 1] = { pos = entry.pos, color = entry.color, launchTime = now }
                else
                    newList[#newList + 1] = entry
                end
            end
            pState.smokes = newList
        end
    end
end

-- ============================================================
-- CTLDCrateManager  (singleton)
-- ============================================================

CTLDCrateManager = class()

local _cmInstance = nil
CTLDCrateManager._instance = nil  -- class-level mirror for test isolation (reset via CTLDCrateManager._instance = nil)

function CTLDCrateManager.getInstance()
    -- Support test reset: if class-level _instance was set to nil externally, mirror that to the local var.
    if CTLDCrateManager._instance == nil then _cmInstance = nil end
    if _cmInstance == nil then
        _cmInstance = setmetatable({}, CTLDCrateManager)
        _cmInstance.crates            = {}   -- [crateName] = CTLDCrate
        _cmInstance._parachuteEffect  = CTLDNullParachuteEffect:new()
        _cmInstance._hoverStatus      = {}   -- [unitName] = secondsRemaining
        _cmInstance._unreadableCargoTypes = {}   -- [typeName] = true: on-board cargo list unreadable, warned once
        _cmInstance._ignoredCargoNames    = {}   -- [name] = true: on-board entry already traced as not a tracked crate
        _cmInstance._convertingCrates     = {}   -- [crateName] = true: DCS load being converted to a CTLD load
        local pm = CTLDPlayerManager.getInstance()
        pm:registerMenuSection({ key = "crates", manager = _cmInstance, method = "buildMenuSection",  configKey = "enableCrates",    order = 40 })
        pm:registerMenuSection({ key = "smoke",  manager = _cmInstance, method = "buildSmokeSection", configKey = "enableSmokeDrop", order = 80 })
        -- Refresh "Load Crate" submenu for all players near a crate when it appears or disappears.
        local ed = EventDispatcher.getInstance()
        ed:subscribe("OnCrateSpawned", function(payload)
            CTLDCrateManager.getInstance():_refreshNearbyPlayers(payload.position)
        end)
        ed:subscribe("OnCrateCleared", function(payload)
            CTLDCrateManager.getInstance():_refreshNearbyPlayers(payload.position)
        end)
        -- Feature B: start hover-slingload polling (1s tick)
        ctld.scheduler.schedule(function()
            CTLDCrateManager.getInstance():checkHoverStatus()
        end, {}, timer.getTime() + 1)
        -- LGZ ground-position poller (10s tick): refreshes Request Equipment only
        -- when the player's logistic zone set changes (entry/exit). Avoids rebuilding
        -- the DCS menu on a fixed cadence, which would eject players from sub-menus.
        local function _lgzGroundPoll(_, t)
            local pm_ref = CTLDPlayerManager.getInstance()
            local cm_ref = CTLDCrateManager.getInstance()
            local zm_ref = CTLDZoneManager.getInstance()
            for _, pObj in pairs(pm_ref._players) do
                if pObj._isFlying ~= true then
                    local unit = Unit.getByName(pObj.unitName)
                    if unit and unit:isExist() and not ctld.utils.inAir(unit) then
                        local zones  = zm_ref:getLogisticZonesAtPoint(
                            unit:getPoint(), pObj.coalition, "cratesPickup")
                        local newKey = ctld._lgzZoneKey(zones)
                        if pObj._lgzKey ~= newKey then
                            pObj._lgzKey = newKey
                            cm_ref:refreshRequestEquipmentSection(pObj)
                        end
                    end
                end
            end
            return t + 10
        end
        ctld.scheduler.schedule(_lgzGroundPoll, {}, timer.getTime() + 10)
        -- Detect crates destroyed by combat (S_EVENT_DEAD on the static object).
        local ok, bridge = pcall(CTLDDCSEventBridge.getInstance)
        if ok and bridge then
            bridge:register(_cmInstance, world.event.S_EVENT_DEAD, "onCrateDead")
            bridge:register(ctld.carrier, world.event.S_EVENT_DEAD, "onDead")
            bridge:register(ctld.carrier, world.event.S_EVENT_CRASH, "onDead")
        end
        -- Pre-process spawnableCrates config (two-pass: singleCrates + auto singleTypeSets + mixedSets validation)
        _cmInstance:_processSpawnableCrates()
        -- Expose singleton reference so CTLDSceneManager can inject late-registered scene crates.
        CTLDCrateManager._instance = _cmInstance
    end
    return _cmInstance
end

--- Appends the "(xN)" crate-count indicator to a display description.
-- Centralized so _injectSceneCrate and _processSpawnableCrates cannot drift apart.
-- @param desc           string  base description (already i18n-translated)
-- @param cratesRequired number|nil  defaults to 1
-- @return string
local function _withCrateCountSuffix(desc, cratesRequired)
    return desc .. " (x" .. (cratesRequired or 1) .. ")"
end

--- Inject a single scene model's crate descriptor into _weightIndex and _processedCrates.
-- Called by _processSpawnableCrates (batch, at init) and by CTLDSceneManager:registerSceneModel
-- (incremental, for scenes registered after CTLDCrateManager is already initialized).
-- Weight collision resolution: if the declared weight is taken by a different unit, the next
-- free slot in the same 1001.xx range is used and a WARN is logged.
-- No-op if the scene is already present in _weightIndex (idempotent).
-- @param sceneName  string  model.name
-- @param model      table   scene model with model.crate set
function CTLDCrateManager:_injectSceneCrate(sceneName, model)
    local cd       = model.crate
    local w        = cd.weight
    local existing = self._weightIndex[w]
    if existing then
        if existing.unit ~= sceneName then
            local base = math.floor(w)
            local frac = math.floor((w - base) * 100 + 0.5)
            repeat
                frac = frac + 1
                w    = base + frac / 100
            until not self._weightIndex[w]
            ctld.utils.log("WARN",
                "_injectSceneCrate: scene '%s' weight %.2f taken by '%s' — reassigned to %.2f",
                sceneName, cd.weight, existing.unit, w)
        else
            return  -- same unit already registered — idempotent, skip
        end
    end
    if self._weightIndex[w] then return end  -- still taken after reassign (shouldn't happen)

    -- The menu compares `side` to a coalition id; scene authors may also write "blue" / "red".
    local side
    if cd.side == "blue" or cd.side == coalition.side.BLUE then
        side = coalition.side.BLUE
    elseif cd.side == "red" or cd.side == coalition.side.RED then
        side = coalition.side.RED
    elseif cd.side ~= nil then
        ctld.utils.log("WARN", "_injectSceneCrate: scene '%s' has an unknown side '%s': crate offered to both",
            sceneName, tostring(cd.side))
    end

    local cr    = cd.cratesRequired or 1
    local entry = {
        weight         = w,
        desc           = _withCrateCountSuffix(ctld.tr(cd.i18nKey or sceneName), cr),
        unit           = sceneName,
        side           = side,
        cratesRequired = cr,
        showSets       = (cd.showSets == nil) and true or cd.showSets,
    }
    self._weightIndex[w] = entry

    local cat = (side == coalition.side.BLUE) and "BLUE"
             or (side == coalition.side.RED)  and "RED"
             or "Both"
    if not self._processedCrates[cat] then
        self._processedCrates[cat] = { singleCrates = {}, mixedSets = {} }
    end
    local already = false
    for _, pe in ipairs(self._processedCrates[cat].singleCrates) do
        if pe.singleCrate and pe.singleCrate.unit == sceneName then
            already = true; break
        end
    end
    if not already then
        local showCrateSets = ctld.gs("enableAllCrates") ~= false
        local pe = { singleCrate = entry }
        if cr > 1 and showCrateSets and entry.showSets then
            local weights = {}
            for i = 1, cr do weights[i] = w end
            pe.singleTypeSet = {
                multiple       = weights,
                desc           = entry.desc .. " - " .. ctld.tr("All crates"),
                side           = entry.side,
                _autoGenerated = true,
            }
        end
        table.insert(self._processedCrates[cat].singleCrates, pe)
    end
    ctld.utils.log("INFO", "_injectSceneCrate: injected '%s' weight=%.2f", sceneName, w)
    -- Immediately refresh the Request Equipment menu for all active transport players so
    -- the new crate is visible without waiting for the next LGZ ground-position poll tick.
    local pm = CTLDPlayerManager and CTLDPlayerManager._instance
    if pm then
        for _, pObj in pairs(pm._players) do
            if pObj.isTransport then
                self:refreshRequestEquipmentSection(pObj)
            end
        end
    end
end

--- Indexes a crate descriptor that lives outside the crate catalogue and its menus (Fat Cow
-- crates), on the first free weight from its own: weight is every crate's key.
-- @param descriptor table  { weight, desc, unit, ... } -- weight may be moved to a free slot
-- @return the descriptor, indexed
function CTLDCrateManager:registerDescriptor(descriptor)
    local w = descriptor.weight
    while self._weightIndex[w] do
        w = math.floor(w * 100 + 1.5) / 100
    end
    if w ~= descriptor.weight then
        ctld.utils.log("WARN", "registerDescriptor: '%s' weight %.2f taken, reassigned to %.2f",
            tostring(descriptor.desc), descriptor.weight, w)
        descriptor.weight = w
    end
    self._weightIndex[w] = descriptor
    return descriptor
end

--- Pre-process spawnableCrates config into an internal structure used by the menu builder.
-- Two-pass:
--   Pass 1 — separate singleCrates (weight field) from mixedSets (mixedSet field).
--   Pass 2 — auto-generate singleTypeSet for each singleCrate with cratesRequired > 1
--             when enableAllCrates AND singleCrate.showSets are both true (default).
-- Pass 3 — validate each mixedSet: all weights must resolve to a known singleCrate in
--           the same category; invalid mixedSets are excluded and trigger a MM warning.
-- Results stored in self._processedCrates[category] and self._weightIndex[weight].
function CTLDCrateManager:_processSpawnableCrates()
    local spawnableCrates = ctld.gs("spawnableCrates") or {}
    -- AA system crates are part of the YAML catalogue (FEAT-CONFIG-YAML-COMPLETE), so
    -- spawnableCrates already contains them here — no runtime injection step.
    local showCrateSets   = ctld.gs("enableAllCrates") ~= false
    local allSuffix       = " - " .. ctld.tr("All crates")

    self._processedCrates = {}
    self._weightIndex     = {}
    local warnings        = {}

    -- Crates still carrying the retired per-crate orbit block (FEAT-JTAC-DRONE-GLOBALS). The
    -- engine ignores it now: orbit geometry comes from the JTAC_drone* settings. Neither
    -- ctld-tools validate nor version-gap can see a field nested inside a crate entry, and a
    -- hand-written YAML meets neither, so the startup report is the only signal its author gets.
    local staleSpecificParams = {}

    local hidden = (CTLDCrateAssemblyManager and CTLDCrateAssemblyManager.inactiveWeights
        and CTLDCrateAssemblyManager.inactiveWeights(spawnableCrates)) or {}

    for category, entries in pairs(spawnableCrates) do
        local singleCrates  = {}
        local mixedSets     = {}
        local catWeightIdx  = {}

        -- Pass 1: separate entries by type
        for _, entry in ipairs(entries) do
            if entry.specificParams ~= nil then
                staleSpecificParams[#staleSpecificParams + 1] = tostring(entry.desc or entry.unit or "?")
            end
            if entry.weight then
                -- FEAT-AA-SYSTEM-TEMPLATES ticket 04: a crate is told apart by its weight alone.
                local taken = self._weightIndex[entry.weight]
                if taken then
                    ctld.utils.log("WARN", "CTLDCrateManager: crate weight %s is used by '%s' and by '%s': only the last one can be built",
                        tostring(entry.weight), tostring(taken.desc or taken.unit), tostring(entry.desc or entry.unit))
                end
                -- FEAT-AA-SYSTEM-TEMPLATES ticket 12: a crate of an inactive AA template stays known (a crate already
                -- on the ground is refused with a message) but is not offered in Request Equipment.
                if not hidden[entry.weight] then table.insert(singleCrates, entry) end
                catWeightIdx[entry.weight]    = entry
                self._weightIndex[entry.weight] = entry
            elseif entry.mixedSet then
                local anyHidden = false
                for _, w in ipairs(entry.mixedSet) do
                    if hidden[w] then anyHidden = true end
                end
                if not anyHidden then table.insert(mixedSets, entry) end
            else
                ctld.logWarning("_processSpawnableCrates: entry in '%s' has neither weight nor mixedSet — skipped", category)
            end
        end

        -- Pass 2: generate singleTypeSet for qualifying singleCrates; append (xN) suffix.
        -- `sc` is the raw catalogue entry (also referenced by self._weightIndex / catWeightIdx
        -- above) — mutating sc.desc in place would double-suffix it on any repeated call
        -- (this manager was already burned once on catalogue mutation, see FIX-SPEC-ISOLATION).
        -- A shallow copy carries the display-only suffix instead, leaving the catalogue pristine.
        local processedSingle = {}
        for _, sc in ipairs(singleCrates) do
            local cr = sc.cratesRequired or 1
            local displayCrate = {}
            for k, v in pairs(sc) do displayCrate[k] = v end
            displayCrate.desc = _withCrateCountSuffix(sc.desc, cr)

            local entry = { singleCrate = displayCrate }
            if cr > 1 and showCrateSets and (sc.showSets ~= false) then
                local weights = {}
                for i = 1, cr do weights[i] = sc.weight end
                entry.singleTypeSet = {
                    multiple       = weights,
                    desc           = displayCrate.desc .. allSuffix,
                    side           = sc.side,
                    isJTAC         = sc.isJTAC,
                    _autoGenerated = true,
                }
            end
            table.insert(processedSingle, entry)
        end

        -- Pass 3: validate mixedSets
        local processedMixed = {}
        for _, ms in ipairs(mixedSets) do
            local valid = true
            for _, w in ipairs(ms.mixedSet) do
                if not catWeightIdx[w] then
                    local msg = string.format(
                        "CTLD config error: mixedSet '%s' references weight %.4f not found in category '%s'",
                        tostring(ms.desc), w, category)
                    ctld.logWarning(msg)
                    table.insert(warnings, msg)
                    valid = false
                end
            end
            if valid then
                -- Build processed entry: alias mixedSet → multiple for spawn compatibility
                local proc = {}
                for k, v in pairs(ms) do proc[k] = v end
                proc.multiple = ms.mixedSet
                table.insert(processedMixed, proc)
            end
        end

        self._processedCrates[category] = {
            singleCrates = processedSingle,
            mixedSets    = processedMixed,
        }
    end

    -- FEAT-CRATE-SECTION-VISIBILITY: the crate sections kept out of the Request Equipment menu. Only the menu
    -- reads this set; the crates stay in _weightIndex, so unpacking, AA systems and scripts still find them.
    -- A scene creates its section ("Both", "BLUE", "RED") outside the catalogue, possibly after this: names are
    -- checked at the first menu build, not here.
    self._hiddenSections, self._hiddenChecked = {}, false
    for _, name in ipairs(ctld.gs("hiddenCrateSections") or {}) do
        self._hiddenSections[name] = true
    end

    -- One message, not one per crate.
    if #staleSpecificParams > 0 and ctld.startupReport then
        table.sort(staleSpecificParams)
        -- One string literal, never a concatenation: generate_i18n_dicts.ps1 scans for the literal
        -- inside ctld.tr(), so a concatenated key would be harvested half-truncated and could never
        -- be translated.
        ctld.startupReport.add("NOTICE", "config", ctld.tr(
            "specificParams is ignored on crates (%1) — drone orbit altitude, radii and speed now come from the JTAC_drone* settings",
            table.concat(staleSpecificParams, ", ")))
    end

    -- Auto-inject all scene crates registered so far (scenes loaded before CTLDCoreManager init).
    -- Scenes registered afterwards are handled by the callback in CTLDSceneManager:registerSceneModel.
    local sm_auto = CTLDSceneManager.getInstance()
    for sceneName, model in pairs(sm_auto._models) do
        if model.crate then
            self:_injectSceneCrate(sceneName, model)
        end
    end

    -- Feed startup report with any validation errors found
    for _, msg in ipairs(warnings) do
        ctld.startupReport.add("ERROR", "CrateManager", msg)
    end
end

--- Refresh the "Load Crate" submenu for all players within 200 m of a position.
-- Called on OnCrateSpawned and OnCrateCleared so every nearby transport sees
-- the current list regardless of who triggered the action.
-- @param position vec3  reference point (crate position)
function CTLDCrateManager:_refreshNearbyPlayers(position)
    if not position then return end
    local pm = CTLDPlayerManager.getInstance()
    for unitName in pairs(pm._players) do
        local unit = Unit.getByName(unitName)
        if unit and unit:isExist() then
            local dist = ctld.utils.getDistance("_refreshNearbyPlayers", unit:getPoint(), position)
            if dist <= 300 then
                self:refreshLoadCrateSectionForUnit(unitName)
                self:refreshUnpackSectionForUnit(unitName)
            end
        end
    end
end

--- Refresh the "Load Crate" submenu for a single player looked up by unit name.
-- @param unitName string
function CTLDCrateManager:refreshLoadCrateSectionForUnit(unitName)
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if playerObj then self:refreshLoadCrateSection(playerObj) end
end

--- Rebuild the "Load Crate" dynamic submenu for playerObj.
-- Groups available crates within 50 m by descriptor type with count.
-- Called on land, crate spawn, crate cleared, and after each load action.
-- @param playerObj CTLDPlayer
function CTLDCrateManager:refreshLoadCrateSection(playerObj)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.cratesEnabled) then return end
    if not ctld.gs("loadCrateFromMenu") then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root      = CTLDPlayerManager.menuRoot(playerObj)
    local cratesSub = ctld.tr("Crate Commands")
    local loadSub   = ctld.tr("Load Crate")

    menu:clearBranch({ root, cratesSub, loadSub })

    local transport = Unit.getByName(playerObj.unitName)
    if not (transport and transport:isExist()) or ctld.utils.inAir(transport) then
        menu:addCommand({ root, cratesSub, loadSub },
            ctld.tr("Land to load crates"), function() end, {})
        menu:refresh()
        return
    end

    -- Group nearby crates (50 m) by descriptor type
    local nearby = self:getCratesInRange(transport:getPoint(), ctld.gs("loadCrateSearchRadius"),
        playerObj.coalition)
    local byType = {}   -- [desc] = { count, descriptor }
    for _, crate in ipairs(nearby) do
        local desc = crate.descriptor and crate.descriptor.desc or "Unknown"
        if not byType[desc] then
            byType[desc] = { count = 0, descriptor = crate.descriptor }
        end
        byType[desc].count = byType[desc].count + 1
    end

    if not next(byType) then
        menu:addCommand({ root, cratesSub, loadSub },
            ctld.tr("No crates within %1m", ctld.gs("loadCrateSearchRadius")), function() end, {})
    else
        for desc, data in pairs(byType) do
            local label = string.format("%s (%d)", desc, data.count)
            menu:addCommand({ root, cratesSub, loadSub }, label,
                function(arg)
                    local t = Unit.getByName(arg.unitName)
                    if not (t and t:isExist()) then return end
                    if ctld.utils.inAir(t) then
                        trigger.action.outTextForGroup(ctld.utils.getGroupId(t),
                            ctld.tr("You must land before you can load a crate!"), 10)
                        return
                    end
                    local caps_t   = (ctld.gs("capabilitiesByType") or {})[t:getTypeName()]
                    local capacity = (caps_t and caps_t.maxCratesOnboard) or 1
                    local mgr = CTLDCrateManager.getInstance()
                    local onboard = #mgr:cratesOnboard(t:getName())
                    if onboard >= capacity then
                        trigger.action.outTextForGroup(ctld.utils.getGroupId(t),
                            ctld.tr("Maximum number of crates are on board!", onboard, capacity), 10)
                        return
                    end
                    local candidates = mgr:getCratesInRange(t:getPoint(), ctld.gs("loadCrateSearchRadius"),
                        t:getCoalition())
                    local best, bestDist = nil, math.huge
                    for _, c in ipairs(candidates) do
                        if c.descriptor and c.descriptor.desc == arg.crateDesc then
                            local d = ctld.utils.getDistance("loadCrate", t:getPoint(), c.position)
                            if d < bestDist then bestDist = d; best = c end
                        end
                    end
                    if not best then
                        trigger.action.outTextForGroup(ctld.utils.getGroupId(t),
                            ctld.tr("No crates within %1m to load!", ctld.gs("loadCrateSearchRadius")), 10)
                        mgr:refreshLoadCrateSectionForUnit(arg.unitName)
                        return
                    end
                    mgr:loadCrate(best.crateName, t)
                    trigger.action.outTextForGroup(ctld.utils.getGroupId(t),
                        ctld.tr("Loaded %1 crate!", best.descriptor.desc), 10)
                end,
                { unitName = playerObj.unitName, crateDesc = desc })
        end
    end
    menu:refresh()
end

--- Refresh the "Unpack Crate" submenu for a single player by unit name.
-- @param unitName string
function CTLDCrateManager:refreshUnpackSectionForUnit(unitName)
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if not playerObj then return end
    -- Both sub-refreshes update the memory model without triggering a DCS rebuild.
    -- A single refresh() at the end coalesces all changes into one DCS round-trip,
    -- preventing the CH-47 native-cargo tick from ejecting the player from the menu.
    self:refreshUnpackSection(playerObj, true)
    self:refreshPackEquiptSection(playerObj, nil, true)
    local menu = ctld.MenuManager:getInstance():getMenuByGroupId(playerObj.groupId)
    if menu then menu:refresh() end
end

--- Rebuild the "Unpack Crate" dynamic submenu for playerObj.
-- Lists assembleable crate sets (count >= cratesRequired) within 300 m.
-- Each entry spawns the vehicle at unpack time.
-- Called on land, crate spawn, crate cleared.
-- @param playerObj CTLDPlayer
function CTLDCrateManager:refreshUnpackSection(playerObj, noRefresh)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.cratesEnabled) then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root      = CTLDPlayerManager.menuRoot(playerObj)
    local cratesSub = ctld.tr("Crate Commands")
    local unpackSub = ctld.tr("Unpack Crate")

    menu:clearBranch({ root, cratesSub, unpackSub })

    local transport = Unit.getByName(playerObj.unitName)
    if not (transport and transport:isExist()) or ctld.utils.inAir(transport) then
        menu:addCommand({ root, cratesSub, unpackSub },
            ctld.tr("Land to unpack crates"), function() end, {})
         if not noRefresh then menu:refresh() end
        return
    end

    local nearby = self:getCratesInRange(transport:getPoint(), ctld.gs("unpackSearchRadius"),
        playerObj.coalition)

    -- Group ground crates by descriptor.unit.
    -- Scene crates (unit matches a registered CTLDSceneManager model) are counted separately.
    local byUnit      = {}   -- [unitType] = { count, descriptor }
    local unitOrder   = {}
    local sceneCounts = {}   -- [sceneName] = count
    local sm_ref      = CTLDSceneManager.getInstance()
    for _, crate in ipairs(nearby) do
        if crate:isOnGround() and crate.canBeUnpacked
            and crate.descriptor and crate.descriptor.unit
        then
            local ut = crate.descriptor.unit
            if sm_ref:getModel(ut) then
                sceneCounts[ut] = (sceneCounts[ut] or 0) + 1
            else
                if not byUnit[ut] then
                    byUnit[ut] = { count = 0, descriptor = crate.descriptor }
                    table.insert(unitOrder, ut)
                end
                byUnit[ut].count = byUnit[ut].count + 1
            end
        end
    end

    local hasAny = false

    -- Standard vehicle unpack entries (non-FOB)
    for _, ut in ipairs(unitOrder) do
        local info     = byUnit[ut]
        local required = info.descriptor.cratesRequired or 1
        if info.count >= required then
            hasAny = true
            local label = string.format("%s (%d/%d)", info.descriptor.desc, info.count, required)
            menu:addCommand({ root, cratesSub, unpackSub }, label,
                function(arg)
                    local t = Unit.getByName(arg.unitName)
                    if not (t and t:isExist()) then return end
                    local gid = ctld.utils.getGroupId(t)
                    if ctld.utils.inAir(t) then
                        trigger.action.outTextForGroup(gid,
                            ctld.tr("You must land before unpacking crates!"), 10)
                        return
                    end
                    local mgr   = CTLDCrateManager.getInstance()
                    local nearC = mgr:getCratesInRange(t:getPoint(), ctld.gs("unpackSearchRadius"),
                        t:getCoalition())
                    -- Collect crates for unpack
                    local toUnpack = {}
                    for _, c in ipairs(nearC) do
                        if c:isOnGround() and c.canBeUnpacked
                            and c.descriptor
                            and c.descriptor.unit == arg.unitType
                        then
                            table.insert(toUnpack, c)
                            if #toUnpack >= arg.cratesRequired then break end
                        end
                    end
                    if #toUnpack < arg.cratesRequired then
                        trigger.action.outTextForGroup(gid,
                            ctld.tr("Not enough crates nearby to unpack!"), 10)
                        mgr:refreshUnpackSectionForUnit(arg.unitName)
                        return
                    end
                    -- Optional guard (forbidUnpackInLogisticZone): nothing is consumed inside a friendly logistic zone.
                    if mgr:_isUnpackForbiddenAt(t:getPoint(), arg.coalition) then
                        trigger.action.outTextForGroup(gid,
                            ctld.tr("You can't unpack that here! Take it to where it's needed!"), 10)
                        return
                    end
                    -- Delegate to AA assembly manager if this crate belongs to an AA template.
                    -- CTLDCrateAssemblyManager handles repair/rearm/assembly with correct
                    -- DCS type names and its own 100m offset + 50m radius placement.
                    local aaMgr = CTLDCrateAssemblyManager.getInstance()
                    if aaMgr:tryUnpackOrRepair(t, toUnpack[1], mgr.crates) then
                        -- AA manager consumed the action — also destroy the other collected crates
                        -- (tryUnpackOrRepair only destroys what it assembles internally).
                        -- Note: for single-crate AA parts tryUnpackOrRepair already handles destruction.
                        return
                    end

                    -- Standard (non-AA) path: spawn vehicle ≥ 50 m away, then unpack (consume) the crates
                    -- once it exists (ADR 0028).
                    local MIN_UNPACK_DIST = 50
                    local safeDist = math.max(
                        MIN_UNPACK_DIST,
                        (ctld.utils.getSecureDistanceFromUnit(arg.unitName) or 10) + 5)
                    local spawnInfo = ctld.utils.getSpawnObjectPositions(t, 1, safeDist)
                    local spawnPos  = spawnInfo.positions[1]
                    local desc = arg.descriptor
                    local spawned, groupName
                    if desc and desc.unit and spawnPos then
                        local coa = arg.coalition
                        local cId = ctld.utils.resolveCountryId(coa, t)
                        spawned, groupName = mgr:_spawnUnpacked(desc, spawnPos, coa, cId, playerObj.unitName)
                    else
                        ctld.utils.log("WARNING", "Unpack Crate — nothing attempted for '%s' (unit=%s): no descriptor, unit type or spawn position",
                            tostring(arg.unitType), tostring(arg.unitName))
                    end
                    -- A refused group, or a JTAC limit, has already been reported to the group by _spawnUnpacked;
                    -- the crates stay on the ground.
                    if spawned == true then
                        for _, c in ipairs(toUnpack) do
                            mgr:unpackCrate(c.crateName, t, groupName)
                        end
                        trigger.action.outTextForGroup(gid,
                            ctld.tr("%1 unpacked successfully!", arg.descriptor.desc), 10)
                    end
                end,
                {
                    unitName       = playerObj.unitName,
                    groupId        = playerObj.groupId,
                    coalition      = playerObj.coalition,
                    unitType       = ut,
                    cratesRequired = required,
                    descriptor     = info.descriptor,
                })
        end
    end

    -- Generic scene unpack entries: one per registered scene model with enough nearby crates.
    -- Sorted by crate weight for deterministic menu order.
    -- If model.crate.unpack exists, it handles the unpack directly (e.g. FOB → CTLDFOBManager).
    -- Otherwise: ground check + consume cratesRequired crates + CTLDSceneManager:playScene().
    local sortedScenes = {}
    for sceneName, count in pairs(sceneCounts) do
        local model = sm_ref:getModel(sceneName)
        if model and model.crate then
            local cd       = model.crate
            local required = cd.cratesRequired or 1
            if count >= required then
                table.insert(sortedScenes, { name = sceneName, count = count, cd = cd, model = model })
            end
        end
    end
    table.sort(sortedScenes, function(a, b) return (a.cd.weight or 0) < (b.cd.weight or 0) end)

    for _, entry in ipairs(sortedScenes) do
        hasAny = true
        local sceneName = entry.name
        local cd        = entry.cd
        local required  = cd.cratesRequired or 1
        local label     = string.format("%s (%d/%d)", ctld.tr(cd.deployKey or ("Deploy " .. sceneName)), entry.count, required)

        if cd.unpack then
            -- Custom unpack path (e.g. FOB): delegate entirely to the model's unpack function.
            -- sceneName is passed so the handler can filter crates by exact type (multi-FOB support).
            menu:addCommand({ root, cratesSub, unpackSub }, label,
                function(arg)
                    local t = Unit.getByName(arg.unitName)
                    if not (t and t:isExist()) then return end
                    arg.cd.unpack(t, arg.unitName, arg.sceneName)
                end,
                { unitName = playerObj.unitName, cd = cd, sceneName = sceneName })
        else
            -- Generic scene path: ground check + consume crates + playScene.
            local groundErrKey = cd.groundKey or "You must land before unpacking crates!"
            menu:addCommand({ root, cratesSub, unpackSub }, label,
                function(arg)
                    local t = Unit.getByName(arg.unitName)
                    if not (t and t:isExist()) then return end
                    local gid = ctld.utils.getGroupId(t)
                    if ctld.utils.inAir(t) then
                        trigger.action.outTextForGroup(gid, ctld.tr(arg.groundErrKey), 10)
                        return
                    end
                    local mgr      = CTLDCrateManager.getInstance()
                    local nearC     = mgr:getCratesInRange(t:getPoint(), ctld.gs("unpackSearchRadius"),
                        t:getCoalition())
                    local toConsume = {}
                    for _, c in ipairs(nearC) do
                        if c:isOnGround() and c.canBeUnpacked
                            and c.descriptor and c.descriptor.unit == arg.sceneName
                            and #toConsume < arg.cratesRequired
                        then
                            toConsume[#toConsume + 1] = c
                        end
                    end
                    if #toConsume < arg.cratesRequired then
                        trigger.action.outTextForGroup(gid,
                            ctld.tr("Not enough crates nearby to unpack!"), 10)
                        mgr:refreshUnpackSectionForUnit(arg.unitName)
                        return
                    end
                    -- Extract repackData from crates before unpacking (metadata survives the loop).
                    local repackData = nil
                    for _, c in ipairs(toConsume) do
                        if c.metadata and c.metadata.warehouseSnapshot and not repackData then
                            repackData = { warehouseSnapshot = c.metadata.warehouseSnapshot }
                        end
                    end
                    local _uName = arg.unitName
                    local scene = CTLDSceneManager.getInstance():playScene(t, arg.sceneName,
                        repackData and { repackData = repackData } or nil,
                        function()
                            CTLDCrateManager.getInstance():refreshUnpackSectionForUnit(_uName)
                        end)
                    if not scene then return end   -- the crates stay for another attempt
                    for _, c in ipairs(toConsume) do
                        mgr:unpackCrate(c.crateName, t)
                    end
                end,
                {
                    unitName      = playerObj.unitName,
                    sceneName     = sceneName,
                    cratesRequired = required,
                    groundErrKey  = groundErrKey,
                })
        end
    end

    if not hasAny then
        menu:addCommand({ root, cratesSub, unpackSub },
            ctld.tr("No complete crate sets nearby"), function() end, {})
    end
     if not noRefresh then menu:refresh() end
end

--- Rebuild the unified "Pack Equipt" dynamic submenu for playerObj.
-- Appears only when enableFARPRepack or enablePackingVehicles is true.
-- Visible only when on the ground — absent in flight.
-- Lists repackable FARP scenes (within 300 m) and packable vehicles nearby.
-- @param playerObj CTLDPlayer
function CTLDCrateManager:refreshPackEquiptSection(playerObj, overrideInAir, noRefresh)
    local farpEnabled    = ctld.gs("enableFARPRepack") == true
    local vehicleEnabled = ctld.gs("enablePackingVehicles") == true
    if not (farpEnabled or vehicleEnabled) then return end

    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.cratesEnabled) then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root      = CTLDPlayerManager.menuRoot(playerObj)
    local cratesSub = ctld.tr("Crate Commands")
    local packSub   = ctld.tr("Pack Equipt")

    -- Ensure Pack Equipt node exists before clearBranch/setBranchEnabled operate on it.
    menu:addSubMenu({ root, cratesSub }, packSub, { order = 25 })
    menu:clearBranch({ root, cratesSub, packSub })

    local transport = Unit.getByName(playerObj.unitName)
    if not (transport and transport:isExist()) then
        if not noRefresh then menu:refresh() end
        return
    end

    -- In-flight: submenu absent.
    -- overrideInAir: true = force flight, false = force ground, nil = use _isFlying flag / inAir().
    local inAir
    if overrideInAir ~= nil then
        inAir = overrideInAir
    elseif playerObj._isFlying ~= nil then
        inAir = playerObj._isFlying
    else
        inAir = ctld.utils.inAir(transport)
    end
    if inAir then
        -- clearBranch empties children but keeps the node in the tree (enabled=true).
        -- setBranchEnabled hides it from DCS rendering on next refresh().
        menu:setBranchEnabled({ root, cratesSub, packSub }, false)
        if not noRefresh then menu:refresh() end
        return
    end

    -- On ground: ensure node is visible before (re-)populating it.
    menu:setBranchEnabled({ root, cratesSub, packSub }, true)

    -- Collect FARP scenes to pack.
    local scenes = {}
    if farpEnabled then
        local sm = CTLDSceneManager.getInstance()
        scenes = sm:findNearbyRepackableScenes(transport:getPoint(), 300, playerObj.coalition)
    end

    -- Collect packable vehicles.
    local packableVehicles = {}
    if vehicleEnabled then
        packableVehicles = CTLDVehicleSpawner.getInstance():findPackableVehicles(transport)
    end

    -- If nothing to pack, hide the submenu and return.
    if #scenes == 0 and #packableVehicles == 0 then
        menu:setBranchEnabled({ root, cratesSub, packSub }, false)
        if not noRefresh then menu:refresh() end
        return
    end

    -- FARP entries
    for _, scene in ipairs(scenes) do
        local label = ctld.tr("Pack %1", scene._modelName)
        menu:addCommand({ root, cratesSub, packSub }, label,
            function(arg)
                ctld.utils.log("INFO", "[PackCallback] ENTER unitName=%s sceneName=%s",
                    tostring(arg.unitName), tostring(arg.sceneName))
                local t = Unit.getByName(arg.unitName)
                if not (t and t:isExist()) then
                    ctld.utils.log("INFO", "[PackCallback] unit not found: %s", tostring(arg.unitName))
                    return
                end
                local gid = ctld.utils.getGroupId(t)
                if ctld.utils.inAir(t) then
                    trigger.action.outTextForGroup(gid,
                        ctld.tr("You must be on the ground to pack a FARP."), 10)
                    return
                end
                local smgr = CTLDSceneManager.getInstance()
                local sc   = smgr._active[arg.sceneName]
                if not sc then
                    trigger.action.outTextForGroup(gid,
                        ctld.tr("FARP no longer deployed."), 10)
                    return
                end
                -- A FARP still laying out is not packed: a redeployed one gets its stock back only at its last step,
                -- so its crates would carry an empty warehouse (FIX-FARP-PACK-DURING-LAYOUT).
                local left = CtldScene.secondsLeftToLayOut(sc)
                if left then
                    local seconds = math.max(1, math.ceil(left))
                    ctld.utils.log("INFO", "[PackCallback] '%s' still laying out (%d s left): pack refused (unit=%s)",
                        tostring(arg.sceneName), seconds, tostring(arg.unitName))
                    trigger.action.outTextForGroup(gid,
                        ctld.tr("The FARP is still being laid out: try again in %1 s.", seconds), 10)
                    return
                end
                local model = smgr:getModel(sc._modelName)
                local cd    = model and model.crate
                local mgr_c = CTLDCrateManager.getInstance()
                local desc  = mgr_c:findDescriptorByUnitType(sc._modelName)
                if not (cd and desc) then return end
                -- The crates are created first and the scene destroyed only once they all exist (ADR 0028): the
                -- warehouse snapshot is read from the live scene beforehand.
                local repackData = smgr:captureRepackData(sc)
                -- Same placement as every other crate wave (ADR 0024), so a native-cargo pilot can load the
                -- crates of the FARP just packed.
                local descriptors = {}
                for i = 1, (cd.cratesRequired or 1) do descriptors[i] = desc end
                local crates, createdCount = mgr_c:spawnCratesAllOrNothing(descriptors, t, t:getCoalition(), t:getName(),
                    CTLDCrate.SPAWN_METHOD.CRATE_SPAWN)
                if not crates then
                    ctld.utils.log("ERROR", "Pack %s: scene '%s' kept, only %d of %d crates could be created (unit=%s)",
                        tostring(sc._modelName), tostring(arg.sceneName), createdCount or 0, #descriptors, tostring(arg.unitName))
                    trigger.action.outTextForGroup(gid, ctld.tr("Pack failed: the crates could not be created."), 10)
                    return
                end
                if repackData and repackData.warehouseSnapshot then
                    for _, crate in ipairs(crates) do
                        crate.metadata.warehouseSnapshot = repackData.warehouseSnapshot
                    end
                end
                smgr:destroyScene(sc)
                trigger.action.outTextForGroup(gid, ctld.tr("FARP packed successfully!"), 10)
                mgr_c:refreshUnpackSectionForUnit(arg.unitName)
            end,
            { unitName = playerObj.unitName, sceneName = scene._name })
    end

    -- Vehicle entries
    for _, v in ipairs(packableVehicles) do
        menu:addCommand({ root, cratesSub, packSub }, v.descriptor.desc,
            function(arg)
                CTLDVehicleSpawner.getInstance():packVehicle(
                    arg.transportName, arg.packableUnitName, arg)
            end,
            { transportName    = playerObj.unitName,
              packableUnitName = v.unitName,
              groupId          = playerObj.groupId,
              unitName         = playerObj.unitName,
              coalition        = playerObj.coalition })
    end

    if not noRefresh then menu:refresh() end
end

--- Replace the parachute visual effect handler.
-- @param effect CTLDParachuteEffect
function CTLDCrateManager:setParachuteEffect(effect)
    self._parachuteEffect = effect
end

--- Is `crate` carried by the unit named `unitName`? Compares unit NAMES, never DCS object
--- identity (userdata equality is unreliable: the carrier stored at load time and the unit
--- re-resolved by name later are not guaranteed to be the same object). A carrier whose name
--- cannot be read (released object) is "not carried".
--- @param crate    CTLDCrate
--- @param unitName string|nil
--- @return boolean
function CTLDCrateManager:isCarriedBy(crate, unitName)
    if not unitName or not crate.loadedBy then return false end
    return ctld.utils.safeObjectName(crate.loadedBy) == unitName
end

--- Crates currently on board the unit named `unitName`, whatever the loading mode
--- (F10 menu, hover slingload or DCS-native).
--- @param unitName string
--- @return CTLDCrate[]
function CTLDCrateManager:cratesOnboard(unitName)
    local out = {}
    for _, crate in pairs(self.crates) do
        if crate:isLoaded() and self:isCarriedBy(crate, unitName) then
            out[#out + 1] = crate
        end
    end
    return out
end

--- Returns the total CTLD-managed crate weight loaded on a transport.
--- Native-carry crates (DCS cargo UI) are excluded: DCS accounts for their weight itself, as CTLD
--- already leaves it to DCS for whole vehicles (isLoadedByCTLD guard).
--- @param unitName string  transport unit name
--- @return number  kg
function CTLDCrateManager:getLoadedCrateWeight(unitName)
    local total = 0
    for _, crate in pairs(self.crates) do
        if crate:isLoadedByCTLD() and self:isCarriedBy(crate, unitName) then
            -- metadata.massKg: a part-used Fat Cow crate weighs what it still holds.
            total = total + (crate.metadata.massKg or (crate.descriptor and crate.descriptor.weight) or 0)
        end
    end
    return total
end

-- ============================================================
-- Feature B — Virtual Slingload
-- ============================================================

--- Return the first slingloaded crate for a given transport, or nil.
-- @param transport Unit
-- @return CTLDCrate or nil
function CTLDCrateManager:_getSlingloadedCrate(transport)
    local transportName = ctld.utils.safeObjectName(transport)
    for _, crate in pairs(self.crates) do
        if crate.inTransitOnSlingload and self:isCarriedBy(crate, transportName) then
            return crate
        end
    end
    return nil
end

--- Polling tick (1 s). Called by the timer loop started in getInstance().
-- For each active player with canSlingload=true in capabilitiesByType and in-air transport:
--   1. Overspeed check: if speed > maxSlingloadSpeed → crate lost.
--   2. Hover pickup: find nearest eligible ground crate, count down hoverTime,
--      then hook it (load + destroy DCS static + publish OnCrateLoaded).
function CTLDCrateManager:checkHoverStatus()
    -- Reschedule unconditionally
    ctld.scheduler.schedule(function()
        CTLDCrateManager.getInstance():checkHoverStatus()
    end, {}, timer.getTime() + 1)

    ctld.utils.protectedCall("CTLDCrateManager: abandoned aircraft", function() self:_checkAbandonedCrates() end)

    -- Scan for crates destroyed by combat (S_EVENT_DEAD not reliable for statics).
    -- isOnGround() now checks dcsStatic:isExist(), so a stale SPAWNED crate whose
    -- static was destroyed will return false — unregister it and refresh nearby menus.
    for name, crate in pairs(self.crates) do
        if (crate.state == CTLDCrate.STATE.SPAWNED or crate.state == CTLDCrate.STATE.LANDED)
            and crate.dcsStatic
            and not crate.dcsStatic:isExist()
        then
            local pos = crate.position
            self:_unregister(name)
            ctld.utils.log("INFO",
                "CTLDCrateManager:checkHoverStatus — unregistered dead static crate: %s", name)
            if pos then self:_refreshNearbyPlayers(pos) end
        end
    end

    -- DCS-native cargo detection (always, independent of slingload config)
    self:_checkNativeDCSCargo()

    if ctld.gs("enableHoverSlingload") ~= true then return end

    local maxDist     = ctld.gs("maxDistanceFromCrate")
    local minH        = ctld.gs("minimumHoverHeight")
    local maxH        = ctld.gs("maximumHoverHeight")
    local hoverTime   = ctld.gs("hoverTime")
    local maxSpeed    = ctld.gs("maxSlingloadSpeed")

    local players = CTLDPlayerManager.getInstance()._players

    for unitName, playerObj in pairs(players) do
        local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
        if caps and caps.canSlingload then
            local transport = Unit.getByName(unitName)
            if transport and transport:isExist() and ctld.utils.inAir(transport) then

                -- 1. Overspeed check
                local vel   = transport:getVelocity()
                local speed = math.sqrt(vel.x * vel.x + vel.y * vel.y + vel.z * vel.z)
                if speed > maxSpeed then
                    local lost = self:_getSlingloadedCrate(transport)
                    if lost then
                        lost.inTransitOnSlingload = false
                        lost:destroy()
                        self:_unregister(lost.crateName)
                        ctld.utils.updateTransportWeight(unitName)   -- after _unregister: it no longer counts
                        self:_publish("OnCrateLost", {
                            crate     = lost,
                            crateName = lost.crateName,
                            coalition = lost.coalition,
                            transport = transport,
                            trigger   = "slingload_overspeed",
                            timestamp = timer.getAbsTime(),
                        })
                        trigger.action.outTextForGroup(playerObj.groupId,
                            ctld.tr("Too fast! Slingloaded crate lost: %1", lost.descriptor.desc), 10)
                        -- protectedCall: this runs inside the slingload poller's own timer
                        -- callback, which a raise would stop for good.
                        ctld.utils.protectedCall("CTLDCrateManager: slingload loss menu refresh", function()
                            CTLDPlayerManager.getInstance():refreshForUnit(unitName)
                        end)
                    end
                    self._hoverStatus[unitName] = nil

                else
                    -- 2. Hover pickup (only if below capacity)
                    local count = #self:cratesOnboard(unitName)
                    local _caps_sl = ((ctld.gs("capabilitiesByType") or {})[playerObj.typeName]) or {}
                    local capacity = _caps_sl.maxCratesOnboard or 1

                    if count < capacity then
                        local transportPos  = transport:getPoint()
                        local nearestCrate  = nil
                        local nearestDist   = math.huge
                        local warnTooLow    = false
                        local warnTooHigh   = false

                        local _sm_sling = CTLDSceneManager.getInstance()
                        for _, crate in pairs(self.crates) do
                            local _unit = crate.descriptor and crate.descriptor.unit
                            if crate:isOnGround()
                                and CTLDCrateManager.isUsableBy(crate, playerObj.coalition)
                                and crate.descriptor
                                and not (_unit and _sm_sling:getModel(_unit))
                            then
                                local cratePos = (crate.dcsStatic and crate.dcsStatic:isExist())
                                    and crate.dcsStatic:getPoint()
                                    or  crate.position
                                local dist = ctld.utils.getDistance("checkHoverStatus", transportPos, cratePos)
                                if dist < maxDist then
                                    local heightDiff = transportPos.y - cratePos.y
                                    if heightDiff >= minH and heightDiff <= maxH then
                                        if dist < nearestDist then
                                            nearestCrate = crate
                                            nearestDist  = dist
                                        end
                                    elseif heightDiff < minH then
                                        warnTooLow = true
                                    else
                                        warnTooHigh = true
                                    end
                                end
                            end
                        end

                        if nearestCrate then
                            if self._hoverStatus[unitName] == nil then
                                self._hoverStatus[unitName] = hoverTime
                            end
                            self._hoverStatus[unitName] = self._hoverStatus[unitName] - 1
                            if self._hoverStatus[unitName] > 0 then
                                trigger.action.outTextForGroup(playerObj.groupId,
                                    string.format(
                                        ctld.tr("Hovering above %s crate.\n\nHold hover for %d seconds!\n\nIf the countdown stops you're too far away!"),
                                        nearestCrate.descriptor.desc,
                                        self._hoverStatus[unitName]), 10, true)
                            else
                                self._hoverStatus[unitName] = nil
                                nearestCrate.inTransitOnSlingload = true
                                nearestCrate:load(transport)
                                if nearestCrate.dcsStatic and nearestCrate.dcsStatic:isExist() then
                                    nearestCrate.dcsStatic:destroy()
                                    nearestCrate.dcsStatic = nil
                                end
                                trigger.action.outTextForGroup(playerObj.groupId,
                                    ctld.tr("Slingloaded %1 crate!", nearestCrate.descriptor.desc), 10, true)
                                ctld.utils.updateTransportWeight(unitName)
                                -- protectedCall: this runs inside the slingload poller's own
                                -- timer callback, which a raise would stop for good. Wraps the
                                -- OnCrateLoaded publish too, since its own subscriber
                                -- (CTLDPlayerManager) refreshes this same unit's menu synchronously.
                                ctld.utils.protectedCall("CTLDCrateManager: slingload pickup menu refresh", function()
                                    self:_publish("OnCrateLoaded", {
                                        crate           = nearestCrate,
                                        crateName       = nearestCrate.crateName,
                                        carrierUnitName = transport:getName(),
                                        coalition       = nearestCrate.coalition,
                                        descriptor      = nearestCrate.descriptor,
                                        trigger         = "slingload",
                                        timestamp       = timer.getAbsTime(),
                                    })
                                    CTLDPlayerManager.getInstance():refreshForUnit(unitName)
                                    self:refreshCrateFlightSectionForUnit(unitName)
                                end)
                            end
                        else
                            if warnTooLow then
                                trigger.action.outTextForGroup(playerObj.groupId,
                                    ctld.tr("Too low to hook crate.\n\nHold hover for %1 seconds", hoverTime), 5, true)
                            elseif warnTooHigh then
                                trigger.action.outTextForGroup(playerObj.groupId,
                                    ctld.tr("Too high to hook crate.\n\nHold hover for %1 seconds", hoverTime), 5, true)
                            end
                            self._hoverStatus[unitName] = nil
                        end
                    else
                        self._hoverStatus[unitName] = nil
                    end
                end

            else
                -- Not in air: reset hover counter
                self._hoverStatus[unitName] = nil
            end
        end
    end
end

-- A whole vehicle shows up on an on-board cargo list as a `CRG:<unit name>` companion entry:
-- the vehicle scan (CTLDVehicleSpawner) owns it, the crate scan leaves it alone.
local _VEHICLE_COMPANION_PREFIX = "CRG:"

--- Detect DCS-native cargo load/unload from the aircraft's on-board cargo list (1 s tick).
-- Called from checkHoverStatus() unconditionally.
--
-- No S_EVENT_CARGO_LOADED / S_EVENT_CARGO_UNLOADED exists in the DCS API, but DCS itself reports
-- what is on board a native-cargo aircraft (unit:getCargosOnBoard(), ADR 0022). A tracked crate is
-- in native carry exactly while it is on the list of a player aircraft CTLD watches: it enters
-- when it appears there and is released when it leaves. No bounding box, speed guard or drift
-- reference: DCS is the authority. Entries CTLD does not track are ignored (one debug trace).
--
-- CTLD-managed loads call crate:destroy() → dcsStatic = nil: those crates are not on any list and
-- are skipped by the release pass (`dcsStatic and dcsStatic:isExist()`).
function CTLDCrateManager:_checkNativeDCSCargo()

    -- Idle: no tracked crate, nothing to load or release.
    if not next(self.crates) then return end

    -- Read the on-board list of every player aircraft whose type uses the DCS cargo system
    -- (any category). An unreadable list: one warning for the type, then it is not watched.
    local pm = CTLDPlayerManager.getInstance()
    local transports, namesOnBoard = {}, {}   -- by transport unit name
    for unitName, playerObj in pairs(pm._players) do
        local transport = Unit.getByName(unitName)
        if transport and transport:isExist() and self:_isDynamicCapable(transport) then
            local typeName = transport:getTypeName()
            if not self._unreadableCargoTypes[typeName] then
                local list, err = ctld.utils.getOnBoardCargo(transport)
                if not list then
                    self._unreadableCargoTypes[typeName] = true
                    ctld.utils.log("WARN",
                        "CTLDCrateManager: on-board cargo list of type '%s' cannot be read (%s) — native crate detection not watched for this type",
                        typeName, tostring(err))
                else
                    transports[unitName]   = { transport = transport, playerObj = playerObj }
                    namesOnBoard[unitName] = {}
                    for _, cargo in ipairs(list) do
                        local name = ctld.utils.cargoName(cargo)
                        if name then namesOnBoard[unitName][name] = true end
                    end
                end
            end
        end
    end

    -- ── Entry: a tracked crate on the ground that appears on a list ─────────────────
    for unitName, entry in pairs(transports) do
        for name in pairs(namesOnBoard[unitName]) do
            local crate = self.crates[name]
            if crate then
                if crate:isOnGround() and not self._convertingCrates[name] then
                    self:_onNativeCrateEntered(crate, unitName, entry)
                end
            elseif string.sub(name, 1, #_VEHICLE_COMPANION_PREFIX) ~= _VEHICLE_COMPANION_PREFIX
                and not self._ignoredCargoNames[name] then
                self._ignoredCargoNames[name] = true
                ctld.utils.log("DEBUG",
                    "CTLDCrateManager: on-board cargo '%s' is not a tracked crate — ignored", name)
            end
        end
    end

    -- ── Release: a native-carry crate that has left its transport's list ───────────
    -- Every case ends with a log line naming the crate (#332): a crate is never left loaded in silence.
    self:_checkAbandonedCrates()
    for name, crate in pairs(self.crates) do
        if crate:isLoaded() and crate.loadedByDCSNative then
            local transport = crate.loadedBy
            if not ctld.carrier.isGone(transport, crate.carrierSnapshot) then
                -- A transport whose list was not read this tick (unreadable) releases nothing.
                local names = namesOnBoard[transport:getName()]
                if names and names[crate.crateName] then
                    crate._missingSince, crate._missingWarned = nil, nil
                elseif names and not self._convertingCrates[crate.crateName] then
                    local object = self:_nativeCrateObject(crate)
                    if object then
                        crate._missingSince, crate._missingWarned = nil, nil
                        self:_onNativeCrateReleased(crate, transport, object:getPoint())
                    else
                        self:_noteNativeCrateMissing(crate, transport)
                    end
                end
            end
        end
    end

end

--- The DCS object of a native-carry crate: the one CTLD holds while it exists, otherwise an object of the crate's name,
-- which DCS may have re-created under a new identity; the crate is then rebound to it (#332).
-- @return StaticObject|nil
function CTLDCrateManager:_nativeCrateObject(crate)
    local held = crate.dcsStatic
    local okHeld, exists = pcall(function() return held ~= nil and held:isExist() end)
    if okHeld and exists then return held end
    local okName, object = pcall(StaticObject.getByName, crate.crateName)
    local okAlive, alive = pcall(function() return object ~= nil and object:isExist() end)
    if okName and okAlive and alive then
        crate.dcsStatic = object
        ctld.utils.log("INFO", "CTLDCrateManager: crate=%s rebound by name to a new DCS object", crate.crateName)
        return object
    end
    return nil
end

--- Every pass: remember where each loaded aircraft is, and deal with the crates of those that are gone (#390). The DCS
-- object, wherever DCS moved it, is destroyed first: a kept crate is then re-created where the aircraft was.
function CTLDCrateManager:_checkAbandonedCrates()
    local order = {}
    local names = {}
    for name, crate in pairs(self.crates) do
        if crate:isLoaded() then names[#names + 1] = name end
    end
    table.sort(names)
    local byCarrier = {}
    for _, name in ipairs(names) do
        local crate = self.crates[name]
        if ctld.carrier.isGone(crate.loadedBy, crate.carrierSnapshot) then
            local key = crate.carrierSnapshot and crate.carrierSnapshot.name or name
            if not byCarrier[key] then
                byCarrier[key] = {}
                order[#order + 1] = key
            end
            table.insert(byCarrier[key], crate)
        else
            crate.carrierSnapshot = ctld.carrier.snapshot(crate.loadedBy) or crate.carrierSnapshot
        end
    end
    for _, key in ipairs(order) do
        local crates, sizes = byCarrier[key], {}
        for i, crate in ipairs(crates) do sizes[i] = self:getCrateSize(crate.modelKey) or 2 end
        local snap = crates[1].carrierSnapshot
        local positions = ctld.carrier.keeps(snap) and ctld.carrier.positions(snap, sizes) or nil
        for i, crate in ipairs(crates) do
            self:_abandonCrate(crate, positions and positions[i], snap)
        end
        -- The slot may already be taken again: its menu was built before these crates left it.
        local playerObj = snap and CTLDPlayerManager.getInstance()._players[snap.name]
        if playerObj then
            self:refreshUnpackSectionForUnit(snap.name)
            self:refreshLoadCrateSection(playerObj)
            self:refreshRequestEquipmentSection(playerObj)
        end
    end
end

--- @param position vec3|nil  where to put the crate down; nil destroys it
function CTLDCrateManager:_abandonCrate(crate, position, snap)
    local name = crate.crateName
    local object = self:_nativeCrateObject(crate)
    if object then object:destroy() end
    crate.dcsStatic = nil
    crate.loadedBy = nil
    crate.carrierSnapshot = nil
    crate.inTransitOnSlingload = false
    crate._awaitingHandOver, crate._missingSince, crate._missingWarned = nil, nil, nil
    if not position then
        ctld.utils.log("INFO", "CTLDCrateManager: abandoned aircraft — crate=%s destroyed", name)
        self:destroyCrate(name)
        return
    end
    crate.fromParachute = false
    self:unloadCrate(name, position, "abandoned", snap.heading)
    ctld.utils.log("INFO", "CTLDCrateManager: abandoned aircraft — crate=%s left where it was", crate.crateName)
end

--- A native-carry crate has left its carrier's list but no DCS object of its name exists: it stays loaded and is looked
-- for on every pass; after 10 s it is reported once (an ordinary unload takes a few seconds) (#332).
function CTLDCrateManager:_noteNativeCrateMissing(crate, transport)
    local now = timer.getTime()
    crate._missingSince = crate._missingSince or now
    if not crate._missingWarned and now - crate._missingSince >= 10 then
        crate._missingWarned = true
        ctld.utils.log("WARN",
            "CTLDCrateManager: crate=%s left the on-board list of %s, but no DCS object of that name exists",
            crate.crateName, transport:getName())
    end
end


--- A tracked crate appeared on a player aircraft's on-board cargo list.
-- convertNativeLoadToCTLD types: hand the load over to CTLD; otherwise it is DCS-managed.
function CTLDCrateManager:_onNativeCrateEntered(crate, unitName, entry)
    local transport = entry.transport
    local _caps     = (ctld.gs("capabilitiesByType") or {})[transport:getTypeName()]
    local _convertToCTLD = _caps and _caps.convertNativeLoadToCTLD

    if _convertToCTLD then
        -- Undo the DCS UI load, then trigger the full CTLD load path
        -- (identical to the F10 menu): UnloadCargo() releases the DCS
        -- cargo slot; after DCS processes the release (0.5 s), loadCrate()
        -- handles state transition, static destruction, weight update,
        -- OnCrateLoaded + OnCrateCleared events, and menu refresh.
        -- The crate stays listed until DCS processes the release, so it is marked as being
        -- converted: the next ticks must not handle it a second time.
        local _origStatic = crate.dcsStatic
        local _crateName  = crate.crateName
        local _transport  = transport
        local _unitName   = unitName
        local _groupId    = entry.playerObj.groupId
        self._convertingCrates[_crateName] = true
        local _okUL, _errUL = pcall(function() _transport:UnloadCargo(_origStatic) end)
        if not _okUL then
            ctld.utils.log("WARN", "CTLDCrateManager: UnloadCargo failed: %s", tostring(_errUL))
        end
        ctld.scheduler.schedule(function()
            self._convertingCrates[_crateName] = nil
            -- DCS releases a cargo only with the cargo-bay doors open, and ignores the request without an error
            -- otherwise. Never destroy a crate DCS still holds: its cargo window would keep listing a cargo that
            -- no longer exists. The crate then stays in DCS-native carry until the release succeeds.
            if self:_isStillOnBoard(_transport, _crateName) then
                self:_holdNativeAwaitingHandOver(crate, _unitName, entry)
                return
            end
            self:loadCrate(_crateName, _transport)
            local _c = self.crates[_crateName]
            local _lbl = _c and _c.descriptor and _c.descriptor.desc or _crateName
            ctld.utils.log("INFO",
                "CTLDCrateManager: DCS UI LOAD → CTLD-managed — crate=%s carrier=%s",
                _crateName, _unitName)
            trigger.action.outTextForGroup(_groupId,
                ctld.tr("[CTLD] Crate loaded (parachute-ready): %1", _lbl), 8)
        end, nil, timer.getTime() + 0.5)
    else
        -- DCS-native: mark as DCS-managed (no parachute available in-flight).
        local _descLabel = self:_markNativeLoaded(crate, unitName)
        ctld.utils.log("INFO",
            "CTLDCrateManager: DCS native LOAD (DCS-managed, no parachute) — crate=%s carrier=%s",
            crate.crateName, unitName)
        trigger.action.outTextForGroup(entry.playerObj.groupId,
            ctld.tr("[CTLD] Crate loaded (DCS native): %1", _descLabel), 8)
    end
end

--- Put a crate that appeared on a player aircraft's on-board list in DCS-native carry: loaded, native flag, event, menus.
-- @return string  the crate's label
function CTLDCrateManager:_markNativeLoaded(crate, unitName)
    local transport = Unit.getByName(unitName)
    crate:load(transport)
    crate.loadedByDCSNative = true
    self:_publish("OnCrateLoaded", {
        crate           = crate,
        crateName       = crate.crateName,
        carrierUnitName = unitName,
        coalition       = crate.coalition,
        descriptor      = crate.descriptor,
        method          = "dcs_native",
        timestamp       = timer.getAbsTime(),
    })
    CTLDPlayerManager.getInstance():refreshForUnit(unitName)
    self:refreshUnpackSectionForUnit(unitName)
    self:refreshCrateFlightSectionForUnit(unitName)
    return crate.descriptor and crate.descriptor.desc or crate.crateName
end

--- Is the cargo still on the aircraft's on-board list? A list that cannot be read counts as "still on board":
-- CTLD never destroys a crate on a guess.
function CTLDCrateManager:_isStillOnBoard(transport, crateName)
    local list = ctld.utils.getOnBoardCargo(transport)
    if not list then return true end
    for _, cargo in ipairs(list) do
        if ctld.utils.cargoName(cargo) == crateName then return true end
    end
    return false
end

--- DCS did not release a crate loaded through its cargo UI (cargo-bay doors closed): it stays in DCS-native carry, flagged as
-- awaiting the hand-over to CTLD, which the pilot asks for with the F10 "Fit parachute" action (fitParachute). Opening the
-- doors alone does nothing, so the crate can still be unloaded from the DCS cargo UI. The pilot is told how to fit the parachute.
function CTLDCrateManager:_holdNativeAwaitingHandOver(crate, unitName, entry)
    self:_markNativeLoaded(crate, unitName)
    crate._awaitingHandOver = true
    self:refreshCrateFlightSectionForUnit(unitName)   -- the Fit parachute entry is now offered
    ctld.utils.log("INFO",
        "CTLDCrateManager: DCS UI LOAD not released by DCS (doors closed) — crate=%s carrier=%s stays native, waiting for Fit parachute",
        crate.crateName, unitName)
    trigger.action.outTextForGroup(entry.playerObj.groupId,
        ctld.tr("Crate loaded. To fit it with a parachute: open the doors, then use F10 > CTLD > %1 > %2.",
            ctld.tr("Crate Commands"), ctld.tr("Fit parachute")), 12)
end

--- Crates of a unit that DCS holds in native carry and that await their hand-over to CTLD.
-- @param unitName string
-- @return CTLDCrate[]
function CTLDCrateManager:cratesAwaitingHandOver(unitName)
    local out = {}
    for _, crate in pairs(self.crates) do
        if crate._awaitingHandOver and crate:isLoaded() and crate.loadedByDCSNative
           and self:isCarriedBy(crate, unitName) then
            out[#out + 1] = crate
        end
    end
    return out
end

--- F10 "Fit parachute": ask DCS to release the crates it holds for this aircraft after a cargo-UI load and, once DCS has
-- really released them (cargo-bay doors open, aircraft on the ground), hand them over to CTLD. A crate DCS still holds is
-- never destroyed: the pilot is asked to open the doors and the action can be used again.
-- @param arg table  { unitName }
function CTLDCrateManager:fitParachute(arg)
    local transport = Unit.getByName(arg.unitName)
    if not (transport and transport:isExist()) or ctld.utils.inAir(transport) then return end
    local waiting = self:cratesAwaitingHandOver(arg.unitName)
    if #waiting == 0 then return end
    local player  = CTLDPlayerManager.getInstance():getPlayer(arg.unitName)
    local groupId = (player and player.groupId) or arg.groupId

    for _, crate in ipairs(waiting) do
        self._convertingCrates[crate.crateName] = true   -- the release must not be handled as a native unload
        pcall(function() transport:UnloadCargo(crate.dcsStatic) end)
    end
    ctld.scheduler.schedule(function()
        local stillHeld = false
        for _, crate in ipairs(waiting) do
            self._convertingCrates[crate.crateName] = nil
            if self:_isStillOnBoard(transport, crate.crateName) then
                stillHeld = true
            else
                self:_completeHandOver(crate, transport, crate.dcsStatic:getPoint())
            end
        end
        if stillHeld and groupId then
            trigger.action.outTextForGroup(groupId,
                ctld.tr("The cargo bay doors are closed: open them, then use Fit parachute again."), 10)
        end
    end, nil, timer.getTime() + 0.5)
end
--- DCS released a crate awaiting its hand-over, on the ground: complete the hand-over through the CTLD load.
function CTLDCrateManager:_completeHandOver(crate, transport, cratePos)
    crate._awaitingHandOver = nil
    -- Back to the ground state, as just before a CTLD menu load, then the usual CTLD load (static destroyed,
    -- weight, OnCrateLoaded / OnCrateCleared).
    crate.position          = cratePos
    crate.state             = CTLDCrate.STATE.LANDED
    crate.loadedBy          = nil
    crate.loadTime          = nil
    crate.loadedByDCSNative = false
    local crateName   = crate.crateName
    local carrierName = transport:getName()
    self:loadCrate(crateName, transport)
    ctld.utils.log("INFO",
        "CTLDCrateManager: DCS UI LOAD → CTLD-managed (Fit parachute) — crate=%s carrier=%s",
        crateName, carrierName)
    local playerObj = CTLDPlayerManager.getInstance():getPlayer(carrierName)
    if playerObj then
        local label = crate.descriptor and crate.descriptor.desc or crateName
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("[CTLD] Crate loaded (parachute-ready): %1", label), 8)
    end
end

--- A native-carry crate left its transport's on-board cargo list: DCS released it.
-- On the ground it is LANDED; released in flight DCS simulates the parachute descent and the
-- crate stays FALLING until its static touches the ground (_scheduleParachuteLandingPoll).
function CTLDCrateManager:_onNativeCrateReleased(crate, transport, cratePos)
    crate._awaitingHandOver = nil   -- unloaded from the DCS cargo UI: no hand-over to CTLD any more
    local pm          = CTLDPlayerManager.getInstance()
    local carrierName = transport:getName()
    local playerObj   = pm:getPlayer(carrierName)
    local inFlight    = ctld.utils.inAir(transport)
    crate.position = cratePos
    crate.loadedBy = nil
    crate.loadTime = nil
    if inFlight then
        crate.state         = CTLDCrate.STATE.FALLING
        crate.fromParachute = true
    else
        crate.state = CTLDCrate.STATE.LANDED
    end
    self:_publish("OnCrateUnloaded", {
        crate      = crate,
        crateName  = crate.crateName,
        coalition  = crate.coalition,
        descriptor = crate.descriptor,
        method     = "dcs_native",
        timestamp  = timer.getAbsTime(),
    })
    if playerObj then
        pm:refreshForUnit(carrierName)
        self:refreshUnpackSectionForUnit(carrierName)
        self:refreshLoadCrateSection(playerObj)
        self:refreshRequestEquipmentSection(playerObj)
    end
    ctld.utils.log("INFO",
        "CTLDCrateManager: DCS native UNLOAD — crate=%s inFlight=%s fromParachute=%s",
        crate.crateName, tostring(inFlight), tostring(crate.fromParachute))
    local _descLabel2 = crate.descriptor and crate.descriptor.desc or crate.crateName
    local _unloadMsg  = inFlight
        and ctld.tr("[CTLD] Crate falling (DCS native parachute): %1", _descLabel2)
        or  ctld.tr("[CTLD] Crate unloaded (DCS native): %1", _descLabel2)
    if playerObj then
        trigger.action.outTextForGroup(playerObj.groupId, _unloadMsg, 8)
    end
    if inFlight then
        -- Poll dcsStatic altitude until ground contact, then auto-unpack.
        self:_scheduleParachuteLandingPoll(crate)
    end
end

--- Release the slingloaded crate safely (transport at or near ground, AGL ≤ maximumHoverHeight).
-- Refuses if transport AGL > maximumHoverHeight with an informational message.
-- Transitions crate: loaded → landed. Spawns at a position offset ahead of the transport.
-- Publishes OnCrateUnloaded(trigger="slingload_release").
-- @param transport    Unit
-- @param playerObj    table   {groupId, unitName}
function CTLDCrateManager:releaseSlingload(transport, playerObj)
    local crate = self:_getSlingloadedCrate(transport)
    if not crate then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No slingloaded crate on board."), 8)
        return
    end

    local pos      = transport:getPoint()
    local groundH  = land.getHeight({ x = pos.x, y = pos.z })
    local agl      = pos.y - groundH
    local maxRelH  = ctld.gs("maximumHoverHeight")

    if agl > maxRelH then
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("Too high to release slingload. Descend below %1m AGL (current: %2m AGL).",
                math.floor(maxRelH), math.floor(agl)), 8)
        return
    end

    -- Spawn position: directly below transport on terrain
    local spawnPos = { x = pos.x, y = groundH, z = pos.z }
    crate.inTransitOnSlingload = false
    -- unloadCrate: transitions state, respawns static, publishes OnCrateUnloaded + OnCrateSpawned
    self:unloadCrate(crate.crateName, spawnPos, "slingload_release")
    trigger.action.outTextForGroup(playerObj.groupId,
        ctld.tr("%1 crate safely released.", crate.descriptor.desc), 10)
    CTLDPlayerManager.getInstance():refreshForUnit(playerObj.unitName)
    self:refreshCrateFlightSectionForUnit(playerObj.unitName)
end

--- Cut the slingload (emergency drop, any altitude).
-- AGL > 40m → crate is destroyed (too high, impact damage).
-- AGL ≤ 40m → crate lands at a position computed from transport inertia (no parachute delay).
-- Publishes OnCrateUnloaded(trigger="slingload_cut") or OnCrateLost(trigger="slingload_cut_impact").
-- @param transport    Unit
-- @param playerObj    table   {groupId, unitName}
function CTLDCrateManager:cutSlingload(transport, playerObj)
    local crate = self:_getSlingloadedCrate(transport)
    if not crate then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No slingloaded crate on board."), 8)
        return
    end

    local pos      = transport:getPoint()
    local groundH  = land.getHeight({ x = pos.x, y = pos.z })
    local agl      = pos.y - groundH

    crate.inTransitOnSlingload = false

    if agl > ctld.gs("slingCutDestroyHeight") then
        -- Too high: crate destroyed on impact
        local lostPos = crate.position
        crate:destroy()
        self:_unregister(crate.crateName)
        ctld.utils.updateTransportWeight(transport:getName())
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("Too high! %1 crate destroyed on impact.", crate.descriptor.desc), 10)
        self:_publish("OnCrateLost", {
            crate     = crate,
            crateName = crate.crateName,
            coalition = crate.coalition,
            transport = transport,
            trigger   = "slingload_cut_impact",
            timestamp = timer.getAbsTime(),
        })
        self:_publish("OnCrateCleared", {
            crateName  = crate.crateName,
            position   = lostPos,
            coalition  = crate.coalition,
            descriptor = crate.descriptor,
            reason     = "destroyed",
            timestamp  = timer.getAbsTime(),
        })
    else
        -- Drop with inertia drift (reuses FA calcDropPosition, descentRate=0 → immediate land)
        local landPos, _ = ctld.utils.calcDropPosition(transport, 0)
        crate:land(landPos)
        ctld.utils.updateTransportWeight(transport:getName())
        self:_respawnStatic(crate, landPos, self:_aircraftHeading(transport))
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("%1 crate dropped below you.", crate.descriptor.desc), 10)
        self:_publish("OnCrateUnloaded", {
            crate           = crate,
            crateName       = crate.crateName,
            position        = landPos,
            coalition       = crate.coalition,
            method          = "slingload_cut",
            trigger         = "slingload_cut",
            timestamp       = timer.getAbsTime(),
        })
        -- Crate landed: notify nearby players it is loadable.
        self:_publish("OnCrateSpawned", {
            crate      = crate,
            crateName  = crate.crateName,
            position   = landPos,
            coalition  = crate.coalition,
            descriptor = crate.descriptor,
            spawnedBy  = nil,
            spawnMethod = "slingload_cut",
            timestamp  = timer.getAbsTime(),
        })
    end
    CTLDPlayerManager.getInstance():refreshForUnit(playerObj.unitName)
    self:refreshCrateFlightSectionForUnit(playerObj.unitName)
end

-- ============================================================
-- Internal helpers
-- ============================================================

local _log = ctld.utils.log

function CTLDCrateManager:_register(crate)
    self.crates[crate.crateName] = crate
end

--- S_EVENT_DEAD handler: remove a crate destroyed by combat from the registry.
-- Without this, the crate remains in self.crates with state SPAWNED, causing
-- getCratesInRange to count it and the Unpack menu to show wrong counts (e.g. 3/3
-- when only 2 physical crates exist).
function CTLDCrateManager:onCrateDead(event)
    if not event or not event.initiator then return end
    local ok, name = pcall(function() return event.initiator:getName() end)
    if not ok or not name then return end
    local crate = self.crates[name]
    if not crate then return end
    local pos = crate.dcsStatic and crate.dcsStatic:isExist()
        and crate.dcsStatic:getPoint() or nil
    self:_unregister(name)
    ctld.utils.log("INFO", "CTLDCrateManager:onCrateDead — crate destroyed by combat: %s", name)
    if pos then
        self:_refreshNearbyPlayers(pos)
    end
end

function CTLDCrateManager:_unregister(crateName)
    self.crates[crateName] = nil
end

function CTLDCrateManager:_publish(eventName, payload)
    EventDispatcher.getInstance():publish(eventName, payload)
end

-- ============================================================
-- Public API
-- ============================================================

--- Return true if the unit type is listed in dynamicCargoUnits (native DCS cargo system).
-- @param unit DCS Unit
-- @return bool
function CTLDCrateManager:_isDynamicCapable(unit)
    local caps = (ctld.gs("capabilitiesByType") or {})[unit:getTypeName()]
    return caps ~= nil and caps.useNativeDcsCargoSystem == true
end

local _CRATE_SPAWN_SECTORS = { front = true, rear = true, side = true }

--- Where the crates requested for an aircraft type spawn (ADR 0024): the sector and the distance
-- (metres, aircraft centre to the first crate) its `capabilitiesByType` entry declares. A type that
-- declares both, with a known sector and a positive distance, has a plan; any other type has none and
-- keeps the secure-distance rule. A zero distance is what the editor writes for an empty number.
-- @param typeName string  DCS type name
-- @return table|nil  { sector = "front"|"rear"|"side", distance = number }
function CTLDCrateManager:getCrateSpawnPlan(typeName)
    local caps = (ctld.gs("capabilitiesByType") or {})[typeName]
    if not caps then return nil end
    local sector   = caps.crateSpawnSector
    local distance = tonumber(caps.crateSpawnDistance)
    if _CRATE_SPAWN_SECTORS[sector] and distance and distance > 0 then
        return { sector = sector, distance = distance }
    end
    return nil
end

--- The crate spawn plan of an aircraft, for crates of the given model, when they can stand in a row: the type
-- declares a plan (getCrateSpawnPlan) and the crate model declares its size, from which the row is computed.
-- nil otherwise: the radial rule applies.
-- @param transport Unit
-- @param modelKey  string  `load` | `sling` | `dynamic`
-- @return table|nil  { sector, distance }
function CTLDCrateManager:getCrateRowPlan(transport, modelKey)
    if not self:getCrateSize(modelKey) then return nil end
    return self:getCrateSpawnPlan(transport:getTypeName())
end

--- Largest horizontal extent (metres) of a crate of the given model key (`load`, `sling`, `dynamic`),
-- read from its `spawnableCratesModels` entry; nil when the model declares none — no size is invented, and
-- the row layout, computed from it, is then refused (the radial rule applies).
-- DCS gives the UserBox of a static only once it exists, so the size is configuration, not a live read.
-- @param modelKey string
-- @return number|nil
function CTLDCrateManager:getCrateSize(modelKey)
    local model = (ctld.gs("spawnableCratesModels") or {})[modelKey]
    local size  = model and tonumber(model.size)
    if size and size > 0 then return size end
    return nil
end

--- Returns bbox descriptors for all DynamicCargo-capable transports except the requester.
-- Used by spawnCratesAligned to avoid spawning crates inside a neighbour's bbox.
-- @param requester  DCS Unit  the aircraft that requested the spawn (excluded from results)
-- @return array of { unitPos = unit:getPosition(), bbox = desc.box }
function CTLDCrateManager:_getDynamicBBoxes(requester)
    local pm      = CTLDPlayerManager.getInstance()
    local result  = {}
    local reqName = requester:getName()
    for unitName, _ in pairs(pm._players) do
        if unitName ~= reqName then
            local u = Unit.getByName(unitName)
            if u and u:isExist() and self:_isDynamicCapable(u) then
                local desc = u:getDesc()
                if desc and desc.box then
                    result[#result + 1] = { unitPos = u:getPosition(), bbox = desc.box }
                end
            end
        end
    end
    return result
end

--- Resolve the spawnableCratesModels key for a given transport unit.
-- Returns "dynamic" if the unit is in dynamicCargoUnits and slingLoad is off,
-- "sling" if slingLoad is enabled, "load" otherwise.
-- @param unit DCS Unit
-- @return string  "load" | "sling" | "dynamic"
function CTLDCrateManager:_crateModelKey(unit)
    if ctld.gs("slingLoad") then return "sling" end
    if self:_isDynamicCapable(unit) then return "dynamic" end
    return "load"
end

--- Spawn a new crate from the F10 menu or as the result of packing a vehicle.
-- Uses coalition.addStaticObject (Hoggit: DCS_func_addStaticObject).
-- @param descriptor  table         CTLD crate descriptor (from spawnableCrates)
-- @param position    vec3
-- @param coalitionId number        coalition.side.*
-- @param spawnedBy   string|nil    player/trigger name
-- @param spawnMethod string        CTLDCrate.SPAWN_METHOD.*
-- @param countryId   number|nil    DCS country id; if nil, derived from coalition
-- @param modelKey    string|nil    key in spawnableCratesModels ("load"|"sling"|"dynamic"); auto if nil
-- @return CTLDCrate or nil
--- Create one DCS static cargo object and return its name and handle.
-- Shared by spawnCrate (new crate) and _spawnStatic (crate returning to ground).
-- @param weight      number   cargo mass in kg
-- @param position    vec3     world position {x, y, z}
-- @param coalitionId number   coalition.side.*
-- @param countryId   number|nil  DCS country id; derived from coalitionId if nil
-- @param modelKey    string|nil  key in spawnableCratesModels; auto if nil
-- @param label       string|nil  human-readable content name (e.g. "FOB Crate")
--                               shown in the DCS cargo interface and F10 list.
--                               Sanitised: spaces→_, special chars stripped.
-- @return string name, StaticObject|nil  (nil if dynAddStatic failed)
function CTLDCrateManager:_spawnStatic(weight, position, coalitionId, countryId, modelKey, label, heading)
    local models = ctld.gs("spawnableCratesModels") or {}
    local key    = modelKey or (ctld.gs("slingLoad") and "sling" or "load")
    local model  = models[key] or models["load"] or {}

    local cId = countryId or ctld.utils.resolveCountryId(coalitionId)

    local uid  = ctld.utils.getNextUniqId()
    local name
    if label and label ~= "" then
        -- Sanitise: keep alphanumeric, dash, underscore; replace spaces with _
        local safe = label:gsub("%s+", "_"):gsub("[^%w%-%_]", "")
        name = string.format("CTLD_%s_%d", safe, uid)
    else
        name = string.format("CTLD_Crate_%d", uid)
    end
    local data = {
        name     = name,
        x        = position.x,
        y        = position.z,   -- dynAddStatic maps y → DCS world-Z axis
        heading  = heading or 0,
        type     = model.type     or "ammo_cargo",
        canCargo = model.canCargo or false,
        mass     = weight,
        country  = cId,
        dead     = false,
    }
    if model.shape_name then data.shape_name = model.shape_name end

    local ok, created, err = pcall(ctld.utils.dynAddStatic, "CTLDCrateManager:_spawnStatic", data)
    if not ok then err, created = created, nil end
    -- dynAddStatic returns false when DCS refused the static; the static itself tells whether it exists.
    local static = (created ~= false) and StaticObject.getByName(name) or nil
    if not static then
        ctld.utils.log("WARNING", "CTLDCrateManager:_spawnStatic - crate '%s' not created (country=%s coalition=%s type=%s): %s",
            name, tostring(cId), tostring(coalitionId), tostring(data.type), tostring(err or "no static after creation"))
    end
    return name, static
end

--- Heading (radians, geographic — what a DCS static expects) of an aircraft, for the crates created
-- for it so they stand parallel to it. nil when there is no aircraft or its heading cannot be read.
-- @param unit Unit|nil
-- @return number|nil
function CTLDCrateManager:_aircraftHeading(unit)
    if not unit then return nil end
    local ok, hdg = pcall(ctld.utils.getHeadingInRadians, "CTLDCrateManager:_aircraftHeading", unit, true)
    return ok and hdg or nil
end

--- @param heading number|nil  heading of the crate in radians (0 when absent): that of the aircraft it is created for
--- @param metadata table|nil  the crate's metadata from the start; its massKg, when set, is what the static weighs
---                           (a part-full Fat Cow crate)
function CTLDCrateManager:spawnCrate(descriptor, position, coalitionId, spawnedBy, spawnMethod, countryId, modelKey, heading, metadata)
    if not (descriptor and position) then
        _log("WARNING", "CTLDCrateManager:spawnCrate - missing descriptor or position")
        return nil
    end

    local crateName, dcsStatic = self:_spawnStatic(
        (metadata and metadata.massKg) or descriptor.weight, position, coalitionId, countryId, modelKey, descriptor.desc, heading)
    if not dcsStatic then return nil end

    local models  = ctld.gs("spawnableCratesModels") or {}
    local usedKey = modelKey or (ctld.gs("slingLoad") and "sling" or "load")
    local crate = CTLDCrate:new({
        crateName   = crateName,
        descriptor  = descriptor,
        spawnMethod = spawnMethod or CTLDCrate.SPAWN_METHOD.CRATE_SPAWN,
        position    = position,
        heading     = heading or 0,
        coalition   = coalitionId,
        spawnedBy   = spawnedBy,
        dcsStatic   = dcsStatic,
        modelKey    = (models[usedKey] and usedKey) or "load",
    })
    for k, v in pairs(metadata or {}) do crate.metadata[k] = v end
    self:_register(crate)

    self:_publish("OnCrateSpawned", {
        crate       = crate,
        crateName   = crateName,
        descriptor  = descriptor,
        position    = position,
        coalition   = coalitionId,
        spawnedBy   = spawnedBy,
        spawnMethod = crate.spawnMethod,
        timestamp   = timer.getAbsTime(),
    })

    ctld.scheduler.schedule(function()
        self:_refreshNearbyPlayers(position)
    end, {}, timer.getTime() + 0.001)

    return crate
end

--- Recreate the DCS static for a crate returning to ground (static was destroyed on load).
-- Generates a new unique name, re-indexes self.crates, updates crate.crateName/dcsStatic.
-- @param crate    CTLDCrate
-- @param position vec3
-- @param heading  number|nil  radians; that of the aircraft the crate is dropped from (0 when absent)
-- @return bool
function CTLDCrateManager:_respawnStatic(crate, position, heading)
    local label = crate.descriptor and crate.descriptor.desc or nil
    -- metadata.massKg: a part-used Fat Cow crate comes back to the ground at what it still weighs.
    local newName, dcsStatic = self:_spawnStatic(
        crate.metadata.massKg or crate.descriptor.weight, position, crate.coalition, nil, crate.modelKey, label, heading)
    if not dcsStatic then return false end

    self.crates[crate.crateName] = nil
    crate.crateName = newName
    crate.dcsStatic = dcsStatic
    crate.heading   = heading or 0
    self.crates[newName] = crate
    return true
end

--- Spawn N crates in a straight line from a transport unit.
-- The axis direction is chosen randomly within the front sector for standard
-- units, or within the rear sector for native-cargo-capable units, so that
-- successive multi-crate spawns land at different angles and do not overlap.
--   Front sector : [-45°, +45°]  relative to unit heading (axisOffsetDeg 315..45)
--   Rear  sector : [135°, 225°]  relative to unit heading (axisOffsetDeg 135..225)
--
-- @param descriptors  table   ordered list of descriptor tables (one per crate)
-- @param transport    Unit    the requesting/packing transport unit
-- @param coalitionId  number  coalition.side.*
-- @param spawnedBy    string  unit name for attribution
-- @param spawnMethod  string  CTLDCrate.SPAWN_METHOD.*
-- @param metadatas    table|nil  metadata per crate, in the order of `descriptors` (see spawnCrate)
-- @return number spawned count, table spawnInfo {positions, clock, distance}, table the CTLDCrate objects created
function CTLDCrateManager:spawnCratesAligned(descriptors, transport, coalitionId, spawnedBy, spawnMethod, metadatas)
    local modelKey = self:_crateModelKey(transport)

    -- An aircraft type that declares where its crates spawn gets them in a row just clear of its hull,
    -- within native loading range (ADR 0024); any other type keeps the radial layout below, and so does a
    -- crate model that declares no size, since the row is computed from it.
    local plan = self:getCrateRowPlan(transport, modelKey)
    if plan then
        return self:_spawnCratesInRow(descriptors, transport, coalitionId, spawnedBy, spawnMethod, plan, modelKey, metadatas)
    end

    local spawnInfo = self:_radialCratePositions(transport, #descriptors)
    local heading   = self:_aircraftHeading(transport)
    local countryId = ctld.utils.resolveCountryId(coalitionId, transport)
    local crates    = {}
    for i, descriptor in ipairs(descriptors) do
        local pos = spawnInfo.positions[i]
        if descriptor and pos then
            local crate = self:spawnCrate(descriptor, pos, coalitionId, spawnedBy, spawnMethod, countryId, modelKey, heading,
                metadatas and metadatas[i])
            if crate then crates[#crates + 1] = crate end
        end
    end
    return #crates, spawnInfo, crates
end

--- Creates a batch of crates, all of them or none (ADR 0028). Used by every action that replaces something by crates:
-- it destroys the original only once this returned the crates. A batch that came out incomplete is removed again.
-- Same arguments as spawnCratesAligned.
-- @return table|nil the CTLDCrate objects, or nil after the rollback
-- @return number    how many crates DCS created (before the rollback)
function CTLDCrateManager:spawnCratesAllOrNothing(descriptors, transport, coalitionId, spawnedBy, spawnMethod, metadatas)
    local created, _, crates = self:spawnCratesAligned(descriptors, transport, coalitionId, spawnedBy, spawnMethod, metadatas)
    if created == #descriptors then return crates, created end
    for _, crate in ipairs(crates or {}) do self:destroyCrate(crate.crateName) end
    return nil, created
end

--- Positions of a wave of crates around an aircraft, by the radial rule: the secure distance plus 5 m for the
-- first crate and `crateSpacing` more for each next one, along a random axis in the rear sector for a
-- native-cargo-capable type and in the front sector otherwise, rotated until clear of the other aircraft's
-- volumes (best effort). Used for a type that declares no crate spawn plan.
-- @param transport Unit
-- @param n         number  crates in the wave
-- @return table spawnInfo {positions, clock, distance}
function CTLDCrateManager:_radialCratePositions(transport, n)
    -- Random axis within the appropriate sector (degrees relative to unit forward)
    local axisOffsetDeg
    if self:_isDynamicCapable(transport) then
        axisOffsetDeg = ctld.utils.RandomReal("spawnCratesAligned", 135, 225)  -- rear sector
    else
        -- Front sector wraps: pick randomly in [-45, +45], then normalise to [0, 360)
        local raw = ctld.utils.RandomReal("spawnCratesAligned", -45, 45)
        axisOffsetDeg = (raw + 360) % 360
    end

    local safeDist  = (ctld.utils.getSecureDistanceFromUnit(transport:getName()) or 10) + 5
    local spacing   = (ctld.gs and ctld.gs("crateSpacing")) or 5
    -- Build avoid list: all DynamicCargo-capable transports near the spawning unit.
    -- Prevents freshly spawned crates from landing inside another aircraft's bbox,
    -- which would immediately trigger a false DCS-native load detection.
    local avoidBBoxes = self:_getDynamicBBoxes(transport)
    return ctld.utils.getSpawnObjectPositions(transport, n, safeDist, spacing, axisOffsetDeg, avoidBBoxes)
end

--- Positions of a wave of crates in a row just clear of an aircraft that declares a crate spawn plan.
-- The side sector picks left or right at random for the whole wave and flips to the other side when the
-- first is inside another aircraft's volume (both taken: the first is kept); rear and front are fixed.
-- @param transport     Unit
-- @param sizes         table   crate sizes (largest horizontal extent, metres), one per crate in order
-- @param plan          table   { sector, distance } from getCrateSpawnPlan
-- @param extraDistance number  metres added to the plan distance (0 for a requested or packed wave)
-- @return table positions ({x, z} per crate), number axis (degrees), string clock (1-12)
function CTLDCrateManager:_planCratePositions(transport, sizes, plan, extraDistance)
    local gap = tonumber(ctld.gs("crateSpawnGap")) or 0.5

    -- Length of the aircraft along a row: its own box along the nose for the side sector, across it otherwise.
    local rowLength
    local okBox, box = pcall(function() return transport:getDesc().box end)
    if okBox and box then
        rowLength = (plan.sector == "side") and (box.max.x - box.min.x) or (box.max.z - box.min.z)
    end

    local pos  = transport:getPoint()
    local ref  = { x = pos.x, y = pos.z }
    local hdg  = ctld.utils.getHeadingInRadians("CTLDCrateManager:_spawnCratesInRow", transport, true)

    local primary
    if plan.sector == "side" then
        primary = (ctld.utils.RandomReal("_spawnCratesInRow", 0, 1) < 0.5) and 90 or 270
    elseif plan.sector == "rear" then
        primary = 180
    else
        primary = 0
    end
    local axes = { primary }
    if plan.sector == "side" then axes[2] = (primary + 180) % 360 end

    -- Build the wave on each candidate axis until it clears every other aircraft's volume.
    local avoidBBoxes = self:_getDynamicBBoxes(transport)
    local chosenAxis, positions = primary, nil
    for _, axis in ipairs(axes) do
        local candidate = ctld.utils.getCrateRowPositions(ref, hdg, axis, plan.distance + extraDistance, sizes, gap, rowLength)
        if positions == nil then chosenAxis, positions = axis, candidate end   -- the first stays the fallback
        if not ctld.utils.positionsInsideAnyBBox(candidate, avoidBBoxes) then
            chosenAxis, positions = axis, candidate
            break
        end
    end

    local clockNum = math.floor(chosenAxis / 30 + 0.5) % 12
    if clockNum == 0 then clockNum = 12 end
    return positions, chosenAxis, tostring(clockNum)
end

--- Spawn a wave of crates in a row just clear of an aircraft that declares a crate spawn plan.
-- @param plan  table  { sector, distance } from getCrateSpawnPlan
-- @return number spawned count, table spawnInfo {positions, clock, distance}, table the CTLDCrate objects created
function CTLDCrateManager:_spawnCratesInRow(descriptors, transport, coalitionId, spawnedBy, spawnMethod, plan, modelKey, metadatas)
    local size  = self:getCrateSize(modelKey)
    local sizes = {}
    for i = 1, #descriptors do sizes[i] = size end

    local positions, _, clock = self:_planCratePositions(transport, sizes, plan, 0)
    local heading   = self:_aircraftHeading(transport)
    local countryId = ctld.utils.resolveCountryId(coalitionId, transport)

    local crates = {}
    for i, descriptor in ipairs(descriptors) do
        local p = positions[i]
        if descriptor and p then
            local crate = self:spawnCrate(descriptor, p, coalitionId, spawnedBy, spawnMethod, countryId, modelKey, heading,
                metadatas and metadatas[i])
            if crate then crates[#crates + 1] = crate end
        end
    end
    return #crates, { positions = positions, clock = clock, distance = plan.distance }, crates
end

--- Where Drop Crate(s) puts the crates it drops: the same rule as a requested wave (ADR 0024) — in a row at
-- the declared distance for a type that declares a crate spawn plan, the radial rule otherwise, both with
-- the anti-collision — so a dropped crate can be loaded again through the DCS cargo UI.
-- @param transport Unit
-- @param crates    table   the CTLDCrate objects being dropped
-- @return table spawnInfo {positions, clock, distance}
function CTLDCrateManager:getCrateDropPositions(transport, crates)
    local plan = self:getCrateSpawnPlan(transport:getTypeName())
    local sizes = {}
    for i, crate in ipairs(crates) do
        sizes[i] = self:getCrateSize(crate.modelKey)
        if not sizes[i] then plan = nil end   -- a crate of unknown size: the row cannot be computed
    end
    if not plan then
        return self:_radialCratePositions(transport, #crates)
    end
    -- A little farther than a requested wave: the aircraft has just landed and must be able to taxi away
    -- or lift off without touching the crates it has dropped.
    local extra = tonumber(ctld.gs("crateDropExtraDistance")) or 0
    local positions, _, clock = self:_planCratePositions(transport, sizes, plan, extra)
    return { positions = positions, clock = clock, distance = plan.distance + extra }
end

--- True for a static of the mission file with "cargo" ticked (red and blue, as in v1).
function CTLDCrateManager:_isMissionEditorCargo(name)
    if not self._editorCargo then
        self._editorCargo = {}
        for side, coa in pairs(env.mission and env.mission.coalition or {}) do
            if side == "red" or side == "blue" then
                for _, country in pairs(coa.country or {}) do
                    for _, group in pairs(country.static and country.static.group or {}) do
                        for _, unit in pairs(group.units or {}) do
                            if unit.canCargo == true then
                                local unitName = env.getValueDictByKey and env.getValueDictByKey(unit.name) or unit.name
                                self._editorCargo[unitName] = true
                            end
                        end
                    end
                end
            end
        end
    end
    return self._editorCargo[name] == true
end

--- Register a crate pre-placed by the mission maker (called from INIT-B).
-- @param obj  StaticObject  DCS cargo static (already filtered: isExist + Category==6 + Cargos==true)
-- @param desc table         result of obj:getDesc()
function CTLDCrateManager:registerMMCrate(obj, desc)
    local crateName = obj:getName()

    if self.crates[crateName] then
        _log("WARNING", "%s", "CTLDCrateManager:registerMMCrate - already registered: " .. crateName)
        return
    end

    local typeName   = desc.typeName
    local descriptor = self:findDescriptorByTypeName(typeName)

    if descriptor == nil then
        -- Not a CTLD crate (it cannot be loaded or unpacked), but ctld.cratesInZone counts it if the mission
        -- maker ticked it as cargo, as v1 did. Scenery cargo (FARP decor, scripted statics) is not counted.
        if not self:_isMissionEditorCargo(crateName) then
            _log("INFO", "%s", "CTLDCrateManager:registerMMCrate - cargo '" .. crateName .. "' of type '"
                .. tostring(typeName) .. "' ignored: not a cargo of the Mission Editor")
            return
        end
        self._missionCargo = self._missionCargo or {}
        self._missionCargo[crateName] = true
        _log("INFO", "%s", "CTLDCrateManager:registerMMCrate - cargo '" .. crateName .. "' of type '"
            .. tostring(typeName) .. "' is no CTLD crate: counted in zones only")
        return
    end

    local crate = CTLDCrate:new({
        crateName   = crateName,
        descriptor  = descriptor,
        spawnMethod = CTLDCrate.SPAWN_METHOD.MISSION_MAKER,
        spawnedBy   = nil,
        position    = obj:getPoint(),
        heading     = 0,
        coalition   = obj:getCoalition(),
        dcsStatic   = obj,
    })

    self:_register(crate)
    _log("INFO", "%s", "CTLDCrateManager:registerMMCrate - registered '" .. crateName
        .. "' type='" .. tostring(typeName) .. "'")

    self:_publish("OnMMCrateDetected", {
        crate       = crate,
        crateName   = crateName,
        descriptor  = descriptor,
        position    = crate.position,
        coalition   = crate.coalition,
        timestamp   = timer.getAbsTime(),
    })
end

--- Get a crate by its DCS unit name.
-- @param crateName string
-- @return CTLDCrate or nil
function CTLDCrateManager:getCrateByName(crateName)
    return self.crates[crateName]
end

--- True when a side may use a crate: its own, or a neutral one (placed in the Mission Editor).
-- @param crate       CTLDCrate
-- @param coalitionId number|nil  nil = no side asked, every crate qualifies
function CTLDCrateManager.isUsableBy(crate, coalitionId)
    return coalitionId == nil or crate.coalition == nil or crate.coalition == coalition.side.NEUTRAL
        or crate.coalition == coalitionId
end

--- Get all crates on the ground within a radius of a position.
-- @param position    vec3
-- @param radius      number  metres
-- @param coalitionId number|nil  keep only the crates that side may use
-- @return table of CTLDCrate
function CTLDCrateManager:getCratesInRange(position, radius, coalitionId)
    local result = {}
    for _, crate in pairs(self.crates) do
        if crate:isOnGround() and CTLDCrateManager.isUsableBy(crate, coalitionId) then
            -- Prefer live DCS static position: covers crates moved by native DCS
            -- cargo system (dropped at a different location than original spawn).
            local cratePos = crate.position
            if crate.dcsStatic and crate.dcsStatic:isExist() then
                cratePos = crate.dcsStatic:getPoint()
            end
            if ctld.utils.getDistance("CTLDCrateManager:getCratesInRange", position, cratePos) <= radius then
                table.insert(result, crate)
            end
        end
    end
    return result
end

--- Put a crate straight into a transport's hold, with no static on the ground (a Fat Cow loadout).
-- @param descriptor table   crate descriptor
-- @param transport  Unit
-- @param spawnedBy  string   unit name of the requester
-- @return CTLDCrate
function CTLDCrateManager:loadIntoHold(descriptor, transport, spawnedBy)
    local crate = CTLDCrate:new({
        crateName   = string.format("CTLD_Hold_%d", ctld.utils.getNextUniqId()),
        descriptor  = descriptor,
        spawnMethod = CTLDCrate.SPAWN_METHOD.MENU_CTLD,
        position    = transport:getPoint(),
        coalition   = transport:getCoalition(),
        spawnedBy   = spawnedBy,
    })
    self:_register(crate)
    crate:load(transport)
    ctld.utils.updateTransportWeight(transport:getName())
    self:_publish("OnCrateLoaded", {
        crate           = crate,
        crateName       = crate.crateName,
        carrierUnitName = transport:getName(),
        coalition       = crate.coalition,
        descriptor      = descriptor,
        timestamp       = timer.getAbsTime(),
    })
    return crate
end

--- Load a crate into a transport unit.
-- Transitions crate: spawned|landed → loaded.
-- Publishes OnCrateLoaded.
-- @param crateName string
-- @param transport Unit
function CTLDCrateManager:loadCrate(crateName, transport)
    local crate = self.crates[crateName]
    if not crate then
        _log("WARNING", "%s", "CTLDCrateManager:loadCrate - crate not found: " .. tostring(crateName))
        return
    end
    if not crate:isOnGround() then
        _log("WARNING", "%s", "CTLDCrateManager:loadCrate - crate not on ground: " .. crateName)
        return
    end
    local pos = crate.position   -- capture before state change
    crate:load(transport)
    crate:destroy()              -- remove DCS static from ground
    ctld.utils.updateTransportWeight(transport:getName())
    self:_publish("OnCrateLoaded", {
        crate           = crate,
        crateName       = crateName,
        carrierUnitName = transport:getName(),
        coalition       = crate.coalition,
        descriptor      = crate.descriptor,
        timestamp       = timer.getAbsTime(),
    })
    self:_publish("OnCrateCleared", {
        crateName  = crateName,
        position   = pos,
        coalition  = crate.coalition,
        descriptor = crate.descriptor,
        reason     = "loaded",
        timestamp  = timer.getAbsTime(),
    })
end

--- Unload a crate to the ground (transport has landed).
-- Transitions crate: loaded → landed.
-- Publishes OnCrateUnloaded.
-- @param crateName string
-- @param position  vec3
-- @param method    string  "menu_ctld" | "dcs_native_unload"
function CTLDCrateManager:unloadCrate(crateName, position, method, heading)
    local crate = self.crates[crateName]
    if not crate then return end
    -- Capture transport name before unload clears loadedBy
    local transportName = crate.loadedBy and crate.loadedBy:getName()
    heading             = heading or self:_aircraftHeading(crate.loadedBy) -- the crate stands parallel to its carrier
    crate:unload(position)
    if transportName then ctld.utils.updateTransportWeight(transportName) end
    -- Recreate DCS static on the ground (was destroyed when loaded)
    self:_respawnStatic(crate, position, heading)
    -- Use the updated crateName (may have changed in _respawnStatic)
    local newName = crate.crateName
    self:_publish("OnCrateUnloaded", {
        crate           = crate,
        crateName       = newName,
        position        = position,
        coalition       = crate.coalition,
        method          = method or "menu_ctld",
        timestamp       = timer.getAbsTime(),
    })
    -- Crate returned to ground: notify nearby players it is loadable again.
    self:_publish("OnCrateSpawned", {
        crate      = crate,
        crateName  = newName,
        position   = position,
        coalition  = crate.coalition,
        descriptor = crate.descriptor,
        spawnedBy  = nil,
        spawnMethod = "unload",
        timestamp  = timer.getAbsTime(),
    })
end

--- True when forbidUnpackInLogisticZone is on and point lies inside a logistic zone of the coalition.
-- Applies to ordinary crates only (vehicles, equipment); the FOB and the scenes keep their own rules.
-- @param point  vec3
-- @param coa    number  coalition.side.*
-- @return boolean
function CTLDCrateManager:_isUnpackForbiddenAt(point, coa)
    if not ctld.gs("forbidUnpackInLogisticZone") then return false end
    return CTLDZoneManager.getInstance():getLogisticZoneAtPoint(point, coa) ~= nil
end

--- Unpack a crate (contents deployed).
-- Transitions crate: spawned|landed → unpacked.
-- Publishes OnCrateUnpacked.
-- Spawn logic is delegated to the relevant manager based on descriptor type.
-- @param crateName string
-- @param unpacker  Unit  player unit requesting unpack
-- @param groupName string|nil  the DCS group the unpack created, published as OnCrateUnpacked.groupName (issue #328)
function CTLDCrateManager:unpackCrate(crateName, unpacker, groupName)
    local crate = self.crates[crateName]
    if not crate then return end
    if not crate:isOnGround() then
        _log("WARNING", "%s", "CTLDCrateManager:unpackCrate - crate not on ground: " .. crateName)
        return
    end
    local pos = crate.position   -- capture before state change
    crate:unpack()
    self:_publish("OnCrateUnpacked", {
        crate           = crate,
        crateName       = crateName,
        groupName       = groupName,
        descriptor      = crate.descriptor,
        position        = pos,
        coalition       = crate.coalition,
        carrierUnitName = unpacker and unpacker:getName() or nil,
        timestamp       = timer.getAbsTime(),
    })
    self:_publish("OnCrateCleared", {
        crateName  = crateName,
        position   = pos,
        coalition  = crate.coalition,
        descriptor = crate.descriptor,
        reason     = "unpacked",
        timestamp  = timer.getAbsTime(),
    })
    crate:destroy()
    self:_unregister(crateName)
end

--- Destroy and remove a crate from the registry.
-- @param crateName string
function CTLDCrateManager:destroyCrate(crateName)
    local crate = self.crates[crateName]
    if not crate then return end
    local pos  = crate.position
    local coal = crate.coalition
    local desc = crate.descriptor
    crate:destroy()
    self:_unregister(crateName)
    self:_publish("OnCrateCleared", {
        crateName  = crateName,
        position   = pos,
        coalition  = coal,
        descriptor = desc,
        reason     = "destroyed",
        timestamp  = timer.getAbsTime(),
    })
end

--- Find a CTLD descriptor by the DCS unit field (vehicle typeName for pack lookup).
--- Returns all single-crate descriptors with isJTAC=true available to a coalition.
-- Used by CTLDJTACManager to populate the "Request JTAC Equipment" F10 menu.
-- Includes descriptors for all sides (side=nil), the given coalition, and ignores cratesRequired.
-- @param coalitionId number  coalition.side.RED (1) or coalition.side.BLUE (2)
-- @return table  list of descriptor tables (may be empty)
function CTLDCrateManager:getJTACDescriptors(coalitionId)
    local result = {}
    if not self._processedCrates then return result end
    for _, catData in pairs(self._processedCrates) do
        for _, entry in ipairs(catData.singleCrates or {}) do
            local sc = entry.singleCrate
            if sc and sc.isJTAC and (sc.side == nil or sc.side == coalitionId) then
                table.insert(result, sc)
            end
        end
    end
    return result
end

-- Uses self._weightIndex (singleCrates only) built by _processSpawnableCrates.
-- @param typeName string  DCS typeName (e.g. "M-1 Abrams")
-- @return descriptor table or nil
function CTLDCrateManager:findDescriptorByUnitType(typeName)
    if not typeName then return nil end
    if self._weightIndex then
        for _, descriptor in pairs(self._weightIndex) do
            if descriptor.unit == typeName then return descriptor end
        end
        return nil
    end
    -- Fallback: raw config scan (before _processSpawnableCrates ran)
    local spawnableCrates = ctld.gs("spawnableCrates")
    if not spawnableCrates then return nil end
    for _, category in pairs(spawnableCrates) do
        for _, descriptor in ipairs(category) do
            if descriptor.unit == typeName then return descriptor end
        end
    end
    return nil
end

--- Find a CTLD descriptor matching a DCS typeName (unit or type field).
-- Uses self._weightIndex (singleCrates only) built by _processSpawnableCrates.
-- @param typeName string  DCS typeName (e.g. "M92_Ammo_Pallet")
-- @return descriptor table or nil
function CTLDCrateManager:findDescriptorByTypeName(typeName)
    if not typeName then return nil end
    if self._weightIndex then
        for _, descriptor in pairs(self._weightIndex) do
            if descriptor.unit == typeName then
                return descriptor
            end
        end
        return nil
    end
    -- Fallback: raw config scan (before _processSpawnableCrates ran)
    local spawnableCrates = ctld.gs("spawnableCrates")
    if not spawnableCrates then return nil end
    for _, category in pairs(spawnableCrates) do
        for _, descriptor in ipairs(category) do
            if descriptor.unit == typeName then
                return descriptor
            end
        end
    end
    return nil
end

--- Check if enough crates of the same type are assembled nearby to unpack.
-- Searches for crates with the same descriptor.unit within radius, including crate itself.
-- @param crate   CTLDCrate  reference crate
-- @param radius  number     search radius in metres (default 100)
-- @return boolean, table    ready flag + list of assembled crates (length == cratesRequired)
function CTLDCrateManager:checkAssemblyReady(crate, radius)
    radius = radius or 100
    local required = (crate.descriptor and crate.descriptor.cratesRequired) or 1
    if required <= 1 then
        return true, { crate }
    end

    local function _livePos(c)
        if c.dcsStatic and c.dcsStatic:isExist() then return c.dcsStatic:getPoint() end
        return c.position
    end
    local refPos = _livePos(crate)

    local assembled = {}
    for _, c in pairs(self.crates) do
        if c:isOnGround()
            and c.descriptor
            and c.descriptor.unit == crate.descriptor.unit
            and ctld.utils.getDistance("CTLDCrateManager:checkAssemblyReady", refPos, _livePos(c)) <= radius
        then
            table.insert(assembled, c)
            if #assembled == required then
                return true, assembled
            end
        end
    end
    return false, assembled
end

--- S_EVENT_BIRTH handler: register cargo statics that spawn via late activation.
-- Registered in CTLDDCSEventBridge by CTLDCoreManager.
function CTLDCrateManager:onBirth(event)
    local obj = event.initiator
    if not (obj and obj.isExist and obj:isExist()) then return end
    if Object.getCategory(obj) ~= 6 then return end
    local desc = obj:getDesc()
    if not (desc and desc.attributes and desc.attributes.Cargos == true) then return end
    local unitName = obj:getName()
    -- Skip CTLD-managed crates: S_EVENT_BIRTH may fire before _register() is called
    -- (synchronous dispatch in some DCS versions), so the prefix check is more reliable
    -- than getCrateByName() alone.
    if string.sub(unitName, 1, 5) == "CTLD_" then return end
    if self:getCrateByName(unitName) then return end   -- already registered
    self:registerMMCrate(obj, desc)
end

--- Spawn the DCS object described by a crate descriptor and activate its post-spawn role.
-- Uniform path for all standard (non-AA, non-FOB) unpack outcomes:
--   build unitDef (ctld.utils.buildGroupUnitDef)
--   → spawn       (ctld.utils.spawnFromDescriptor)
--   → post-spawn  (_dispatchPostSpawn)
--   → refresh     (refreshLoadSectionForUnit on playerName)
-- JTAC_dropEnabled is checked here for air JTAC descriptors.
-- @param desc       table    crate descriptor { unit, spawnAs, isJTAC, … }
-- @param pos        vec3     world spawn position
-- @param coa        number   coalition.side.*
-- @param cId        number   country.id.*
-- @param playerName string   unit name of the player who unpacked (optional — triggers menu refresh)
-- @return boolean|nil  true when the group was created, false when DCS refused it (the player's group is told),
--                      nil when nothing was attempted (missing data, JTAC drop disabled, JTAC slot limit)
-- @return string|nil   the name of the created group, with true
function CTLDCrateManager:_spawnUnpacked(desc, pos, coa, cId, playerName)
    if not (desc and desc.unit and pos) then return end

    local spawnAs = desc.spawnAs or "GROUND"
    local isAir   = spawnAs ~= "GROUND" and spawnAs ~= "STATIC"

    if isAir and ctld.gs("JTAC_dropEnabled") == false then
        ctld.utils.log("INFO", "CTLDCrateManager:_spawnUnpacked — JTAC_dropEnabled=false, skipped")
        return
    end

    -- Consume one JTAC slot before spawning (quota is definitive — legacy behaviour); given back if DCS refuses.
    if desc.isJTAC then
        local ok, reason = CTLDJTACManager.getInstance():_consumeJTACSlot(coa)
        if not ok then
            ctld.utils.log("WARN", "CTLDCrateManager:_spawnUnpacked — JTAC slot limit: %s", tostring(reason))
            if playerName then
                local pObj = CTLDPlayerManager.getInstance()._players[playerName]
                if pObj then trigger.action.outTextForGroup(pObj.groupId, reason, 10) end
            end
            return
        end
    end

    local gid   = ctld.utils.getNextUniqId()
    local uid   = ctld.utils.getNextUniqId()
    local gname = isAir
        and string.format("CTLD_AIR_%d", gid)
        or  string.format("CTLD_UNP_%d", uid)

    local unitDef = ctld.utils.buildGroupUnitDef(desc, pos, gname, gid, uid)
    local ok, err = ctld.utils.spawnFromDescriptor(desc, cId, unitDef)
    if not ok then
        if desc.isJTAC then CTLDJTACManager.getInstance():_releaseJTACSlot(coa) end
        local errStr = type(err) == "table" and ctld.utils.p(err) or tostring(err)
        ctld.utils.log("WARNING", "CTLDCrateManager:_spawnUnpacked — spawn of %s failed (country=%s coalition=%s): %s",
            tostring(desc.unit), tostring(cId), tostring(coa), errStr)
        if playerName then
            local pObj = CTLDPlayerManager.getInstance()._players[playerName]
            if pObj then
                trigger.action.outTextForGroup(pObj.groupId,
                    ctld.tr("Unpack failed: the equipment could not be created."), 10)
            end
        end
        return false
    end

    if not isAir then
        EventDispatcher.getInstance():publish("OnGroundUnitSpawned", {
            vehicleType = desc.unit,
            position    = pos,
            coalitionId = coa,
            timestamp   = timer.getAbsTime(),
        })
    end

    self:_dispatchPostSpawn(desc, gname)

    if playerName then
        CTLDVehicleSpawner.getInstance():refreshLoadSectionForUnit(playerName)
        CTLDVehicleSpawner.getInstance():refreshPackSectionForUnit(playerName)
    end
    return true, gname
end

--- Activate post-spawn role behaviors for an unpacked crate.
-- Called after successful spawn regardless of unit type.
-- Add new role activations here as new crate types are introduced.
-- @param desc   table  crate descriptor
-- @param gname  string spawned DCS group name
function CTLDCrateManager:_dispatchPostSpawn(desc, gname)
    if desc.isJTAC then
        CTLDJTACManager.getInstance():startLase(gname)
        -- Register in CTLDVehicleSpawner so load/unload can suspend/resume JTAC lasing.
        CTLDVehicleSpawner.getInstance():registerJTACVehicle(gname, desc.unit, nil, nil)
    elseif (desc.spawnAs == nil or desc.spawnAs == "GROUND") and desc.unit then
        -- Register ground vehicles in CTLDVehicleSpawner so Load/Unload menu can track them.
        CTLDVehicleSpawner.getInstance():registerJTACVehicle(gname, desc.unit, nil, nil)
    end
end

--- Cleanup: destroy all tracked crates.
-- Called on mission end or full reset.
function CTLDCrateManager:cleanup()
    for crateName, _ in pairs(self.crates) do
        self:destroyCrate(crateName)
    end
    self.crates = {}
end

-- ============================================================
-- F10 Menu sections
-- ============================================================

--- Parachute all crates loaded by a transport.
-- Altitude AGL is checked at call time. If below parachuteMinAltitudeCrates, a message
-- is sent to the player's group and nothing else happens.
-- For each loaded crate: computes an independent landing position, schedules a timer
-- to land it after descent, fires events.
-- Publishes OnCrateParachuting immediately (per crate) and OnCrateParachuteLanded
-- after descentTime (per crate).
-- @param transport    Unit    DCS transport unit
-- @param playerObj    table   CTLDPlayer-like {groupId, unitName}
function CTLDCrateManager:parachuteCrates(transport, playerObj)
    local dropPos     = transport:getPoint()
    local groundUnder = land.getHeight({ x = dropPos.x, y = dropPos.z })
    local altAGL      = dropPos.y - groundUnder
    local minAlt      = ctld.gs("parachuteMinAltitudeCrates")

    if altAGL < minAlt then
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("Altitude too low for parachute drop. Minimum: %1m AGL (current: %2m AGL)",
                math.floor(minAlt), math.floor(altAGL)), 10)
        return
    end

    local descentRate = ctld.gs("parachuteDescentRateCrates")
    local loaded      = {}
    local transportName = ctld.utils.safeObjectName(transport)
    for _, crate in pairs(self.crates) do
        if crate:isLoadedByCTLD() and not crate.inTransitOnSlingload and self:isCarriedBy(crate, transportName) then
            table.insert(loaded, crate)
        end
    end

    if #loaded == 0 then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No crates loaded."), 8)
        return
    end

    -- Announce drop to the player group (estimate descent time from current altitude)
    local _, estDescentTime = ctld.utils.calcDropPosition(transport, descentRate)
    trigger.action.outTextForGroup(playerObj.groupId,
        ctld.tr("Parachuting %1 crate(s) — landing in ~%2s",
            #loaded, math.floor(estDescentTime)), 10)

    for _, crate in ipairs(loaded) do
        local landPos, descentTime = ctld.utils.calcDropPosition(transport, descentRate)
        crate:startParachute(altAGL)
        crate.droppedBy = playerObj.unitName

        local dropData = {
            type          = "crate",
            unitName      = crate.crateName,
            dropPosition  = dropPos,
            landPositions = { landPos },
            altitude      = altAGL,
            descentTime   = descentTime,
            transport     = transport,
            player        = playerObj.unitName,
        }
        self._parachuteEffect:onStart(dropData)

        self:_publish("OnCrateParachuting", {
            crate           = crate,
            crateName       = crate.crateName,
            descriptor      = crate.descriptor,
            dropPosition    = dropPos,
            landingPosition = landPos,
            altitude        = altAGL,
            descentTime     = descentTime,
            carrierUnitName = transport:getName(),
            player          = playerObj.unitName,
            timestamp       = timer.getAbsTime(),
        })

        -- Capture loop variables for the timer closure
        local _crate         = crate
        local _landPos       = landPos
        local _dropData      = dropData
        local _transportName = transport:getName()
        ctld.scheduler.schedule(function()
            _crate.fromParachute = true
            _crate:land(_landPos)
            ctld.utils.updateTransportWeight(_transportName)
            -- Recreate DCS static so the crate is visible on the ground.
            -- _respawnStatic re-registers the crate under a new name — capture it.
            self:_respawnStatic(_crate, _landPos)
            local newName = _crate.crateName
            -- Notify nearby players that a new ground crate appeared.
            self:_publish("OnCrateSpawned", {
                crate       = _crate,
                crateName   = newName,
                position    = _landPos,
                coalition   = _crate.coalition,
                descriptor  = _crate.descriptor,
                spawnedBy   = nil,
                spawnMethod = "parachute",
                timestamp   = timer.getAbsTime(),
            })
            self._parachuteEffect:onLanded(_dropData)
            self:_publish("OnCrateParachuteLanded", {
                crate           = _crate,
                crateName       = newName,
                descriptor      = _crate.descriptor,
                position        = _landPos,
                coalition       = _crate.coalition,
                startAltitude   = altAGL,
                carrierUnitName = _transportName,
                player          = playerObj.unitName,
                timestamp       = timer.getAbsTime(),
            })
            self:_checkAutoUnpack(_crate)
        end, {}, timer.getTime() + descentTime)
    end
    -- All crates are now FALLING: update transport weight immediately so the
    -- flight model reflects the drop at once (not delayed until each crate lands).
    ctld.utils.updateTransportWeight(transport:getName())
    -- Update flight-state menu (disable Parachute Crates).
    -- playerObj may be a raw arg table from the menu callback — fetch the real CTLDPlayer.
    local _pObj = CTLDPlayerManager.getInstance():getPlayer(playerObj.unitName)
    if _pObj then self:refreshCrateFlightSection(_pObj) end
end

--- Poll the DCS-simulated altitude of a natively parachuted crate until it lands.
-- Called when a crate leaves the on-board cargo list of a native-cargo aircraft (a C-130,
-- say) in flight, i.e. DCS released it with its own parachute. DCS physically animates the
-- descent; CTLD must NOT auto-unpack before the static actually touches the ground.
--
-- Polls every 1 s and follows the object: there is no timeout, a drop from high up lasts minutes (#395). The crate
-- has landed when ctld.utils.hasLanded says so (AGL <= 3 m), or when it has not gone down for 10 s (roof, bridge,
-- moving ship, trees). Then calls _checkAutoUnpack.
--
-- @param crate CTLDCrate   crate in STATE.FALLING with a live dcsStatic
function CTLDCrateManager:_scheduleParachuteLandingPoll(crate)
    local POLL_INTERVAL = 1.0   -- seconds between altitude checks
    local STILL_TIME    = 10    -- seconds without going down: at rest above the ground
    local STILL_DROP    = 1     -- metres
    local anchorY, anchorTime   -- height and time of the last descent seen

    local function poll(_, t)
        -- Crate already transitioned out of FALLING (unpacked, reloaded, destroyed…)
        if crate.state ~= CTLDCrate.STATE.FALLING then return nil end

        -- DCS static destroyed mid-fall (e.g. enemy fire) — silently abandon
        if not (crate.dcsStatic and crate.dcsStatic:isExist()) then
            ctld.utils.log("INFO",
                "CTLDCrateManager:_scheduleParachuteLandingPoll: dcsStatic gone for %s — landing cancelled",
                crate.crateName)
            crate.state = CTLDCrate.STATE.LANDED
            return nil
        end

        local p = crate.dcsStatic:getPoint()
        local landed, agl = ctld.utils.hasLanded(p)
        crate.position = { x = p.x, y = p.y, z = p.z }
        -- Height only: a crate resting on a ship still moves with it.
        if not anchorY or anchorY - p.y > STILL_DROP then
            anchorY, anchorTime = p.y, t
        end

        if landed or t - anchorTime >= STILL_TIME then
            crate.state = CTLDCrate.STATE.LANDED
            ctld.utils.log("INFO",
                "CTLDCrateManager:_scheduleParachuteLandingPoll: %s landed at (%.0f,%.0f) AGL=%.1f m",
                crate.crateName, p.x, p.z, agl)
            CTLDCrateManager.getInstance():_checkAutoUnpack(crate)
            return nil
        end

        return t + POLL_INTERVAL
    end

    ctld.utils.log("INFO",
        "CTLDCrateManager:_scheduleParachuteLandingPoll: tracking %s (DCS native parachute)",
        crate.crateName)
    ctld.scheduler.schedule(poll, {}, timer.getTime() + POLL_INTERVAL)
end

--- Shows `text` to the player flying `unitName`; nothing when that unit is no tracked player (or nil).
function CTLDCrateManager:_tellPlayer(unitName, text, duration)
    local player = unitName and CTLDPlayerManager.getInstance()._players[unitName]
    if player then trigger.action.outTextForGroup(player.groupId, text, duration) end
end

--- Auto-unpack a set of parachuted crates when all required crates have landed.
-- Called after each parachuted crate lands (CTLD virtual or DCS-native airborne release).
-- Scans self.crates for LANDED + fromParachute=true crates of the same descriptor.unit
-- within autoUnpackRadiusParachute. If count >= cratesRequired the vehicle is spawned at
-- the centroid of the collected crates. No player is required.
-- @param landedCrate CTLDCrate  the crate that just landed
function CTLDCrateManager:_checkAutoUnpack(landedCrate)
    local desc = landedCrate.descriptor
    if not desc or not desc.unit then return end

    -- AA system parts and repair crates stay on the ground, to be assembled from the menu: unpacked one by one,
    -- a single launcher or radar would appear and the system could never be built.
    if CTLDCrateAssemblyManager.getInstance():getTemplateForUnit(desc.unit, desc._repairFor, desc.weight) then
        local dropper = landedCrate.droppedBy
            and CTLDPlayerManager.getInstance():getPlayer(landedCrate.droppedBy)
        if dropper then
            trigger.action.outTextForGroup(dropper.groupId,
                ctld.tr("%1 has landed: assemble it from the Unpack menu.", desc.desc or desc.unit), 10)
        end
        return
    end

    -- Explicit opt-out: equipment descriptors with autoUnpack=false are skipped.
    if desc.autoUnpack == false then return end
    -- Scene opt-out: check model.crate.autoUnpack=false.
    local _sm = CTLDSceneManager.getInstance()
    local _m  = _sm:getModel(desc.unit)
    if _m and _m.crate and _m.crate.autoUnpack == false then return end

    local required = desc.cratesRequired or 1
    local radius   = ctld.gs("autoUnpackRadiusParachute")
    local refPos   = landedCrate.position
    if not refPos then return end

    -- Collect eligible crates: LANDED + fromParachute=true + same unit type + in radius
    local candidates = {}
    for _, crate in pairs(self.crates) do
        if crate.fromParachute
            and CTLDCrateManager.isUsableBy(crate, landedCrate.coalition)
            and crate:isOnGround()
            and crate.canBeUnpacked
            and crate.descriptor
            and crate.descriptor.unit == desc.unit
        then
            local cp = crate.position
            if cp then
                local dx = cp.x - refPos.x
                local dz = cp.z - refPos.z
                if math.sqrt(dx*dx + dz*dz) <= radius then
                    table.insert(candidates, crate)
                end
            end
        end
    end

    if #candidates < required then
        ctld.utils.log("INFO", "CTLDCrateManager: auto-unpack of %s waits: %d of %d crate(s) within %d m of %s",
            tostring(desc.unit), #candidates, required, radius, tostring(landedCrate.crateName))
        return
    end

    -- Take the first N crates (required count)
    local toUnpack = {}
    for i = 1, required do
        toUnpack[i] = candidates[i]
    end

    -- Compute centroid of selected crates
    local sumX, sumY, sumZ = 0, 0, 0
    for _, c in ipairs(toUnpack) do
        sumX = sumX + c.position.x
        sumY = sumY + c.position.y
        sumZ = sumZ + c.position.z
    end
    local centroid = {
        x = sumX / required,
        y = sumY / required,
        z = sumZ / required,
    }

    -- Determine country from coalition: no unit here, a country the coalition holds
    local coa = landedCrate.coalition
    local cId = ctld.utils.resolveCountryId(coa)

    -- Dispatch: scene crates → CTLDSceneManager:playSceneAtPos;
    --           equipment crates (vehicle, static, JTAC) → _spawnUnpacked.
    -- desc.unit is a registered scene name for scene crates, or a DCS type for equipment crates.
    local sm    = CTLDSceneManager.getInstance()
    local model = sm:getModel(desc.unit)
    if model then
        if model.crate and model.crate.fobCompatible then
            -- FOB scene: run spatial guards BEFORE consuming crates.
            local guardOk, guardReason = CTLDFOBManager.getInstance():checkSpatialGuards(centroid, coa)
            if not guardOk then
                ctld.utils.log("WARN",
                    "CTLDCrateManager: auto-unpack (parachute) FOB blocked — %s centroid=(%.0f,%.0f)",
                    tostring(guardReason), centroid.x, centroid.z)
                -- The dropper is told what the menu would have said (nil for a DCS-native release).
                if guardReason == "inside_lgz" then
                    self:_tellPlayer(landedCrate.droppedBy,
                        ctld.tr("You can't deploy a FOB inside a logistic zone. Move out of it, at least %1 m away.",
                            ctld.gs("fobMinDistanceFromZones")), 20)
                else
                    self:_tellPlayer(landedCrate.droppedBy,
                        ctld.tr("FOB deployment blocked: move at least %1 m away from any logistic zone or FOB under construction.",
                            ctld.gs("fobMinDistanceFromZones")), 20)
                end
                return
            end
            -- Guards passed: collect cratesUsed, destroy crates, start scene with full params.
            local cratesUsed = {}
            for _, c in ipairs(toUnpack) do
                cratesUsed[#cratesUsed + 1] = { crateName = c.crateName, descriptor = c.descriptor }
            end
            for _, c in ipairs(toUnpack) do
                self:unpackCrate(c.crateName, nil)
            end
            local fobManager = CTLDFOBManager.getInstance()
            local site = fobManager:reserveSite(centroid, coa)
            local scene = sm:playSceneAtPos(desc.unit, centroid, coa, cId, {
                centroid    = centroid,
                site        = site,
                player      = "auto-unpack",
                coalitionId = coa,
                countryId   = cId,
                cratesUsed  = cratesUsed,
            })
            if not scene then fobManager:releaseSite(site) end
            ctld.utils.log("INFO",
                "CTLDCrateManager: auto-unpack (parachute) FOB — name=%s required=%d centroid=(%.0f,%.0f,%.0f)",
                desc.unit, required, centroid.x, centroid.y, centroid.z)
        else
            -- Generic scene (FARP, etc.): extract repackData, destroy crates, play at centroid.
            local repackData = nil
            for _, c in ipairs(toUnpack) do
                if c.metadata and c.metadata.warehouseSnapshot and not repackData then
                    repackData = { warehouseSnapshot = c.metadata.warehouseSnapshot }
                end
            end
            for _, c in ipairs(toUnpack) do
                self:unpackCrate(c.crateName, nil)
            end
            sm:playSceneAtPos(desc.unit, centroid, coa, cId,
                repackData and { repackData = repackData } or nil)
            ctld.utils.log("INFO",
                "CTLDCrateManager: auto-unpack (parachute) SCENE — name=%s required=%d centroid=(%.0f,%.0f,%.0f)",
                desc.unit, required, centroid.x, centroid.y, centroid.z)
        end
    else
        -- Optional guard (forbidUnpackInLogisticZone): equipment does not unpack by itself inside a friendly logistic zone.
        if self:_isUnpackForbiddenAt(centroid, coa) then
            ctld.utils.log("INFO",
                "CTLDCrateManager: auto-unpack (parachute) blocked — %s centroid=(%.0f,%.0f) is inside a logistic zone",
                desc.unit, centroid.x, centroid.z)
            self:_tellPlayer(landedCrate.droppedBy,
                ctld.tr("You can't unpack that here! Take it to where it's needed!"), 10)
            return
        end
        -- Equipment crate (vehicle, static, JTAC): spawn, then consume the crates once the equipment exists
        -- (ADR 0028); a refusal leaves them on the ground.
        -- The dropper (nil for a DCS-native release) is the player _spawnUnpacked tells if the equipment
        -- cannot be created: the DCS refusal, the JTAC limit.
        local spawned, groupName = self:_spawnUnpacked(desc, centroid, coa, cId, landedCrate.droppedBy)
        if spawned == true then
            for _, c in ipairs(toUnpack) do
                self:unpackCrate(c.crateName, nil, groupName)
            end
            ctld.utils.log("INFO",
                "CTLDCrateManager: auto-unpack (parachute) EQUIPMENT — type=%s required=%d centroid=(%.0f,%.0f,%.0f)",
                desc.unit, required, centroid.x, centroid.y, centroid.z)
        else
            ctld.utils.log("WARNING",
                "CTLDCrateManager: auto-unpack (parachute) EQUIPMENT — type=%s: equipment not created (%s), %d crate(s) kept",
                desc.unit, spawned == false and "DCS refused the group" or "nothing attempted", required)
        end
    end
end

--- Returns true if a crate descriptor entry has the JTAC role.
-- For single crates: checks desc.isJTAC == true.
-- For multi-crates:  resolves each weight to its descriptor; true if any has isJTAC == true.
-- @param desc  table  entry from spawnableCrates (may have .unit or .multiple)
local function _crateIsJTAC(desc)
    if desc.isJTAC then return true end
    if desc.multiple then
        local mgr = CTLDCrateManager.getInstance()
        for _, w in ipairs(desc.multiple) do
            local d = mgr:findDescriptorByWeight(w)
            if d and d.isJTAC then return true end
        end
    end
    return false
end

--- Key of a set of logistics zones ("" when none), used to tell whether the zones at a position changed.
function ctld._lgzZoneKey(zones)
    if not next(zones) then return "" end
    local names = {}
    for _, z in ipairs(zones) do names[#names + 1] = z:registryKey() end
    table.sort(names)
    return table.concat(names, ",")
end

--- Build "Request Equipment" + "Crate Commands" F10 submenus for a player.
-- Requires enableCrates = true (configKey gate) AND unitActions.crates = true.
-- Sub-entries:
--   Request Equipment → per LGZ → per category → per crate (filtered by coalition + JTAC flag)
--   Crate Commands → Load/Drop/Unpack/List
--                  → List FOBs         if enabledFOBBuilding
--                  → Pack Vehicle (container, populated dynamically) if enablePackingVehicles
-- @param playerObj CTLDPlayer
-- @param menu      ctld.Menu
--- Rebuild the "Request Equipment" submenu branch for playerObj.
-- Shows only logistic zones where the player is currently located (cratesPickup).
-- Called on build, land, and takeoff.
-- @param playerObj CTLDPlayer
function CTLDCrateManager:refreshRequestEquipmentSection(playerObj)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.cratesEnabled) then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root     = CTLDPlayerManager.menuRoot(playerObj)
    local spawnSub = ctld.tr("Request Equipment")
    menu:clearBranch({ root, spawnSub })

    local transport = Unit.getByName(playerObj.unitName)
    if not (transport and transport:isExist()) or ctld.utils.inAir(transport) then
        menu:addCommand({ root, spawnSub }, ctld.tr("Land near logistics to request equipment"),
            function() end, {})
        menu:refresh()
        return
    end

    local zm      = CTLDZoneManager.getInstance()
    local lgZones = zm:getLogisticZonesAtPoint(transport:getPoint(), playerObj.coalition, "cratesPickup")
    playerObj._lgzKey = ctld._lgzZoneKey(lgZones)  -- what this section shows: the poller rebuilds only on a change from it

    if not next(lgZones) then
        menu:addCommand({ root, spawnSub }, ctld.tr("No logistics in range"),
            function() end, {})
        menu:refresh()
        return
    end

    local jtacOk      = ctld.gs("JTAC_dropEnabled") == true
    local showSets    = ctld.gs("enableAllCrates") ~= false
    local processed   = self._processedCrates or {}

    -- Feature Q: pre-compute loadable whole-vehicle types for this transport (nil when not
    -- capable). Restored from b1ddfe4 — commit 0a15814 (DCS-cargo fix) dropped this list and
    -- hardcoded spawnAsVehicle=false, silently disabling whole-vehicle spawn from Request
    -- Equipment (regression confirmed by FullGas; scenario_fq_vehicle_whole_transport F-Q-5).
    local loadableList = nil
    if caps.canTransportWholeVehicle then
        loadableList = (playerObj.coalition == coalition.side.RED)
            and caps.loadableVehiclesRED
            or  caps.loadableVehiclesBLUE
    end

    -- Shared spawn callback: handles both single crate (arg.unit) and set (arg.multiple).
    local function spawnFn(arg)
        local t = Unit.getByName(arg.unitName)
        if not (t and t:isExist()) then return end
        if ctld.utils.inAir(t) then
            trigger.action.outTextForGroup(ctld.utils.getGroupId(t),
                ctld.tr("You must be landed to request a crate."), 10)
            return
        end
        local selZone = CTLDZoneManager.getInstance():getLogisticZone(arg.zoneName)
        if not (selZone and selZone.active and selZone:isAlive()
                and selZone:isInZone(t:getPoint())) then
            trigger.action.outTextForGroup(ctld.utils.getGroupId(t),
                ctld.tr("You are not close enough to friendly logistics to get a crate!"), 10)
            return
        end
        local safeDist = (ctld.utils.getSecureDistanceFromUnit(arg.unitName) or 10) + 5
        local mgr      = CTLDCrateManager.getInstance()
        local gid      = ctld.utils.getGroupId(t)
        -- A request that produces nothing must say so and leave a trace: it used to do nothing at all.
        local function failed(reason)
            ctld.utils.log("ERROR", "Request Equipment: nothing brought out for '%s' (unit=%s zone=%s): %s",
                tostring(arg.desc or arg.unit or "crate set"), tostring(arg.unitName), tostring(arg.zoneName), reason)
            trigger.action.outTextForGroup(gid,
                ctld.tr("Request failed: the equipment could not be brought out."), 10)
        end
        if arg.multiple then
            local descriptors = {}
            for _, weight in ipairs(arg.multiple) do
                local d = mgr:findDescriptorByWeight(weight)
                if d then table.insert(descriptors, d) end
            end
            local spawned, spawnInfo = mgr:spawnCratesAligned(
                descriptors, t, arg.coalition, arg.unitName, CTLDCrate.SPAWN_METHOD.MENU_CTLD)
            if spawned > 0 then
                if spawned < #arg.multiple then
                    ctld.utils.log("WARNING", "Request Equipment: only %d of %d crates brought out (unit=%s zone=%s)",
                        spawned, #arg.multiple, tostring(arg.unitName), tostring(arg.zoneName))
                end
                trigger.action.outTextForGroup(gid,
                    ctld.tr("%1 crates have been brought out at your %2 o'clock",
                        spawned, spawnInfo.clock), 20)
            else
                failed("no crate of the set was created")
            end
        elseif arg.spawnAsVehicle then
            -- Feature Q: spawn a whole vehicle WAITING (no crate)
            local vs = CTLDVehicleSpawner.getInstance()
            if vs:spawnVehicleForTransport(arg.unit, t, selZone) then
                trigger.action.outTextForGroup(gid,
                    ctld.tr("Vehicle ready for loading", arg.desc), 20)
            else
                failed("the vehicle was not created")
            end
        else
            local mKey      = mgr:_crateModelKey(t)
            -- By weight, the key of every catalogue entry, as the sets do: a "… Repair" crate has no unit (#324).
            local descriptor = mgr:findDescriptorByWeight(arg.weight)
            if not descriptor then
                failed("no crate descriptor for this item")
            else
                local spawned, spawnInfo
                if mgr:getCrateRowPlan(t, mKey) then
                    -- A type that declares where its crates spawn: a set of one, so it stands exactly where
                    -- the first crate of a wave would (ADR 0024).
                    local count, info = mgr:spawnCratesAligned({ descriptor }, t, arg.coalition, arg.unitName,
                        CTLDCrate.SPAWN_METHOD.MENU_CTLD)
                    spawned, spawnInfo = count > 0, info
                else
                    spawnInfo = ctld.utils.getSpawnObjectPositions(t, 1, safeDist)
                    spawned   = mgr:spawnCrate(descriptor, spawnInfo.positions[1], arg.coalition, arg.unitName,
                        CTLDCrate.SPAWN_METHOD.MENU_CTLD, ctld.utils.resolveCountryId(arg.coalition, t), mKey,
                        mgr:_aircraftHeading(t))
                end
                if spawned then
                    trigger.action.outTextForGroup(gid,
                        ctld.tr("A %1 crate weighing %2 kg has been brought out and is at your %3 o'clock ",
                            descriptor.desc, descriptor.weight, spawnInfo.clock), 20)
                else
                    failed("the crate was not created")
                end
            end
        end
    end

    -- FEAT-CRATE-SECTION-VISIBILITY: a section gets a submenu only when it is not hidden and offers this player
    -- at least one entry (an empty section, the other coalition's crates only, or JTAC crates only while JTAC
    -- drops are off would otherwise give an empty submenu).
    local hiddenSections = self._hiddenSections or {}
    if not self._hiddenChecked then
        self._hiddenChecked = true
        for name in pairs(hiddenSections) do
            -- The scene sections are never unknown: a scene may create one after this.
            if not (processed[name] or name == "Both" or name == "BLUE" or name == "RED") then
                ctld.utils.log("WARNING", "hiddenCrateSections: '%s' is not a crate section, ignored", tostring(name))
            end
        end
    end
    local function offered(c)
        return ((c.side == nil) or (c.side == playerObj.coalition)) and (not _crateIsJTAC(c) or jtacOk)
    end
    local function sectionOffersSomething(data)
        for _, entry in ipairs(data.singleCrates) do
            if offered(entry.singleCrate) then return true end
        end
        if showSets then
            for _, ms in ipairs(data.mixedSets) do
                if offered(ms) then return true end
            end
        end
        return false
    end
    local shownSections = {}
    for category, data in pairs(processed) do
        if not hiddenSections[category] and sectionOffersSomething(data) then shownSections[category] = data end
    end

    for _, lgz in ipairs(lgZones) do
        local lgzName = lgz:registryKey()   -- label and callback key: the full name, never the short one
        menu:addSubMenu({ root, spawnSub }, lgzName)
        for category, data in pairs(shownSections) do
            menu:addSubMenu({ root, spawnSub, lgzName }, category)
            local crateOrder = 0

            -- singleCrates, each immediately followed by its singleTypeSet (if visible)
            for _, entry in ipairs(data.singleCrates) do
                local sc     = entry.singleCrate
                local sideOk = (sc.side == nil) or (sc.side == playerObj.coalition)
                if sideOk and (not _crateIsJTAC(sc) or jtacOk) then
                    -- Feature Q: detect if this item should spawn a whole vehicle
                    local spawnAsVehicle = false
                    if loadableList then
                        for _, ltype in ipairs(loadableList) do
                            if ltype == sc.unit then spawnAsVehicle = true; break end
                        end
                    end
                    crateOrder = crateOrder + 1
                    menu:addCommand({ root, spawnSub, lgzName, category }, sc.desc,
                        spawnFn,
                        { unit = sc.unit, weight = sc.weight, desc = sc.desc, zoneName = lgzName,
                          unitName = playerObj.unitName, coalition = playerObj.coalition,
                          spawnAsVehicle = spawnAsVehicle },
                        { order = crateOrder })

                    local sts = entry.singleTypeSet
                    if sts and (not _crateIsJTAC(sts) or jtacOk) then
                        crateOrder = crateOrder + 1
                        menu:addCommand({ root, spawnSub, lgzName, category }, sts.desc,
                            spawnFn,
                            { multiple = sts.multiple, zoneName = lgzName, unitName = playerObj.unitName,
                              coalition = playerObj.coalition },
                            { order = crateOrder })
                    end
                end
            end

            -- mixedSets at the end (shown only when enableAllCrates is true)
            if showSets then
                for _, ms in ipairs(data.mixedSets) do
                    local sideOk = (ms.side == nil) or (ms.side == playerObj.coalition)
                    if sideOk and (not _crateIsJTAC(ms) or jtacOk) then
                        crateOrder = crateOrder + 1
                        menu:addCommand({ root, spawnSub, lgzName, category }, ms.desc,
                            spawnFn,
                            { multiple = ms.multiple, zoneName = lgzName, unitName = playerObj.unitName,
                              coalition = playerObj.coalition },
                            { order = crateOrder })
                    end
                end
            end
        end
    end
    menu:refresh()
end

--- Refresh Crate Commands visibility based on flight state (ground vs in-air).
-- Ground-only: Load Crate, Drop Crate(s), Unpack Crate, List Nearby Crates, Pack Vehicle.
-- Air-only:    Parachute Crates (caps.canParachuteDrop + CTLD crates onboard),
--              Release Slingload, Cut Slingload (caps.canSlingload + slingloaded crate active).
-- Called from buildMenuSection, onTakeoff, and onLand.
-- @param playerObj CTLDPlayer
function CTLDCrateManager:refreshCrateFlightSection(playerObj, overrideInAir)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.cratesEnabled) then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root      = CTLDPlayerManager.menuRoot(playerObj)
    local cratesSub = ctld.tr("Crate Commands")

    local transport = Unit.getByName(playerObj.unitName)
    -- overrideInAir: true = force flight, false = force ground, nil = use _isFlying flag / inAir().
    -- _isFlying is set by onTakeoff / onLand to bridge the gap before inAir() threshold settles.
    local inAir
    if overrideInAir ~= nil then
        inAir = overrideInAir
    elseif playerObj._isFlying ~= nil then
        inAir = playerObj._isFlying
    else
        inAir = transport and transport:isExist() and ctld.utils.inAir(transport) or false
    end

    -- Ground-only: visible only when landed
    if ctld.gs("loadCrateFromMenu") then
        menu:setBranchEnabled({ root, cratesSub, ctld.tr("Load Crate") }, not inAir)
    end
    menu:setBranchEnabled({ root, cratesSub, ctld.tr("Drop Crate(s)") },      not inAir)
    menu:setBranchEnabled({ root, cratesSub, ctld.tr("Unpack Crate") },       not inAir)
    menu:setBranchEnabled({ root, cratesSub, ctld.tr("List Nearby Crates") }, not inAir)
    -- Fit parachute (types that hand DCS cargo-UI loads over to CTLD): offered while DCS holds a crate of this aircraft
    -- awaiting that hand-over, on the ground.
    if caps.convertNativeLoadToCTLD then
        menu:setBranchEnabled({ root, cratesSub, ctld.tr("Fit parachute") },
            not inAir and #self:cratesAwaitingHandOver(playerObj.unitName) > 0)
    end
    self:refreshPackEquiptSection(playerObj, inAir, true)  -- noRefresh: final refresh() below covers it

    -- Parachute Crates: enabled only in air + virtual-carry crates loaded (a native-carry crate is
    -- parachuted through the DCS cargo UI)
    if caps.canParachuteDrop and ctld.gs("enableParachuteDrop") then
        local onboard = 0
        if transport and transport:isExist() then
            for _, c in pairs(self.crates) do
                if c:isLoadedByCTLD()
                        and not c.inTransitOnSlingload
                        and self:isCarriedBy(c, playerObj.unitName) then
                    onboard = onboard + 1
                end
            end
        end
        menu:setBranchEnabled({ root, cratesSub, ctld.tr("Parachute Crates") },
            inAir and onboard > 0)
    end

    -- Release / Cut Slingload: enabled only in air + slingloaded crate active
    if caps.canSlingload then
        local hasSlingload = false
        if inAir and transport and transport:isExist() then
            hasSlingload = self:_getSlingloadedCrate(transport) ~= nil
        end
        menu:setBranchEnabled({ root, cratesSub, ctld.tr("Release Slingload") }, hasSlingload)
        menu:setBranchEnabled({ root, cratesSub, ctld.tr("Cut Slingload") },     hasSlingload)
    end

    menu:refresh()
end

--- Refresh Crate Commands flight visibility for a player by unit name.
-- @param unitName string
function CTLDCrateManager:refreshCrateFlightSectionForUnit(unitName)
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if playerObj then self:refreshCrateFlightSection(playerObj) end
end

function CTLDCrateManager:buildMenuSection(playerObj, menu)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.cratesEnabled) then return end

    local root     = CTLDPlayerManager.menuRoot(playerObj)
    local spawnSub = ctld.tr("Request Equipment")
    -- order=25: after Troop Commands (20), before Vehicle Commands (30)
    menu:addSubMenu({ root }, spawnSub, { order = 25 })
    self:refreshRequestEquipmentSection(playerObj)

    -- Crate Commands
    local cratesSub = ctld.tr("Crate Commands")
    menu:addSubMenu({ root }, cratesSub, { order = 40 })

    if ctld.gs("loadCrateFromMenu") then
        local loadSub = ctld.tr("Load Crate")
        menu:addSubMenu({ root, cratesSub }, loadSub, { order = 10 })
        self:refreshLoadCrateSection(playerObj)
    end

    menu:addCommand({ root, cratesSub }, ctld.tr("Drop Crate(s)"),
        function(arg)
            local t = Unit.getByName(arg.unitName)
            if not (t and t:isExist()) then return end
            local gid = ctld.utils.getGroupId(t)
            if ctld.utils.inAir(t) then
                trigger.action.outTextForGroup(gid,
                    ctld.tr("You must land before dropping crates!"), 10)
                return
            end
            -- Collect all CTLD-managed crates loaded on this transport
            -- (DCS-native loads keep dcsStatic alive → excluded, must unload via DCS)
            local mgr     = CTLDCrateManager.getInstance()
            local loaded  = {}
            for _, c in pairs(mgr.crates) do
                if c:isLoadedByCTLD() and mgr:isCarriedBy(c, t:getName()) then
                    table.insert(loaded, c)
                end
            end
            if #loaded == 0 then
                trigger.action.outTextForGroup(gid,
                    ctld.tr("No crates on board to drop."), 10)
                return
            end
            -- Same placement rule as Request Equipment (one position per crate)
            local spawnInfo = mgr:getCrateDropPositions(t, loaded)
            for i, c in ipairs(loaded) do
                local pos = spawnInfo.positions[i]
                if pos then
                    local groundY = land.getHeight({ x = pos.x, y = pos.z })
                    mgr:unloadCrate(c.crateName, { x = pos.x, y = groundY, z = pos.z }, "drop")
                end
            end
            trigger.action.outTextForGroup(gid,
                ctld.tr("%1 crate(s) dropped at your %2 o'clock", #loaded, spawnInfo.clock), 10)
        end,
        { unitName = playerObj.unitName }, { order = 15 })

    -- Fit parachute: hands a crate DCS holds after a cargo-UI load over to CTLD (types with convertNativeLoadToCTLD only);
    -- enabled by refreshCrateFlightSection while such a crate waits.
    if caps.convertNativeLoadToCTLD then
        menu:addCommand({ root, cratesSub }, ctld.tr("Fit parachute"),
            function(arg) CTLDCrateManager.getInstance():fitParachute(arg) end,
            { unitName = playerObj.unitName }, { order = 17 })
    end

    local unpackSub = ctld.tr("Unpack Crate")
    menu:addSubMenu({ root, cratesSub }, unpackSub, { order = 20 })
    self:refreshUnpackSection(playerObj, true)  -- noRefresh: buildMenu calls refresh() at end

    menu:addCommand({ root, cratesSub }, ctld.tr("List Nearby Crates"),
        function(arg)
            local t = Unit.getByName(arg.unitName)
            if not (t and t:isExist()) then return end
            local gid  = ctld.utils.getGroupId(t)
            local mgr  = CTLDCrateManager.getInstance()
            local nearby = mgr:getCratesInRange(t:getPoint(), ctld.gs("unpackSearchRadius"),
                t:getCoalition())

            -- Group by descriptor.unit (or desc for crates with no vehicle)
            local byUnit    = {}   -- [key] = { desc, count, required }
            local unitOrder = {}
            for _, c in ipairs(nearby) do
                if c.descriptor then
                    local key      = c.descriptor.unit or c.descriptor.desc or "?"
                    local desc     = c.descriptor.desc or key
                    local required = c.descriptor.cratesRequired or 1
                    if not byUnit[key] then
                        byUnit[key] = { desc = desc, count = 0, required = required }
                        table.insert(unitOrder, key)
                    end
                    byUnit[key].count = byUnit[key].count + 1
                end
            end

            if #unitOrder == 0 then
                trigger.action.outTextForGroup(gid,
                    ctld.tr("No crates within %1m.", ctld.gs("unpackSearchRadius")), 10)
                return
            end

            local lines = { ctld.tr("Crates within %1m:", ctld.gs("unpackSearchRadius")) }
            for _, key in ipairs(unitOrder) do
                local info = byUnit[key]
                if info.count >= info.required then
                    table.insert(lines, ctld.tr("  %1: %2/%3 — READY", info.desc, info.count, info.required))
                else
                    table.insert(lines, ctld.tr("  %1: %2/%3 — incomplete", info.desc, info.count, info.required))
                end
            end
            trigger.action.outTextForGroup(gid, table.concat(lines, "\n"), 15)
        end,
        { unitName = playerObj.unitName })

    self:refreshPackEquiptSection(playerObj, nil, true)  -- noRefresh: buildMenu calls refresh() at end

    -- Parachute Crates: added when cap allows; visibility managed by refreshCrateFlightSection.
    if caps.canParachuteDrop and ctld.gs("enableParachuteDrop") then
        menu:addCommand({ root, cratesSub }, ctld.tr("Parachute Crates"),
            function(arg)
                local transport = Unit.getByName(arg.unitName)
                if not transport then return end
                CTLDCrateManager.getInstance():parachuteCrates(transport, arg)
            end,
            { unitName = playerObj.unitName, groupId = playerObj.groupId })
    end

    -- Release / Cut Slingload: added when cap allows; visibility managed by refreshCrateFlightSection.
    if caps.canSlingload then
        menu:addCommand({ root, cratesSub }, ctld.tr("Release Slingload"),
            function(arg)
                local t = Unit.getByName(arg.unitName)
                if not t then return end
                CTLDCrateManager.getInstance():releaseSlingload(t, arg)
            end,
            { unitName = playerObj.unitName, groupId = playerObj.groupId })

        menu:addCommand({ root, cratesSub }, ctld.tr("Cut Slingload"),
            function(arg)
                local t = Unit.getByName(arg.unitName)
                if not t then return end
                CTLDCrateManager.getInstance():cutSlingload(t, arg)
            end,
            { unitName = playerObj.unitName, groupId = playerObj.groupId })
    end

    self:refreshCrateFlightSection(playerObj)
end

--- Build "Smoke" F10 submenu for a player.
-- Gated by enableSmokeDrop = true (configKey) and nothing else: smoke is built for **every**
-- pilot, transport or not. doSmoke() drops at the player's own position and reads no cargo,
-- no crate, no transport state — marking a position from a fighter is exactly what it is for.
-- @param playerObj CTLDPlayer
-- @param menu      ctld.Menu
function CTLDCrateManager:buildSmokeSection(playerObj, menu)
    local root     = CTLDPlayerManager.menuRoot(playerObj)
    local smokeSub = ctld.tr("Smoke")
    menu:addSubMenu({ root }, smokeSub, { order = 80 })

    local smMgr = CTLDSmokeManager.getInstance()

    local uName = playerObj.unitName

    local function doSmoke(arg)
        local unit = Unit.getByName(arg.unitName)
        if not (unit and unit:isExist()) then return end
        local pt  = unit:getPoint()
        local pos = { x = pt.x, y = land.getHeight({ x = pt.x, y = pt.z }), z = pt.z }
        trigger.action.smoke(pos, arg.color)
        local announce = {
            RED    = ctld.tr("%1 dropped red smoke.", arg.unitName),
            BLUE   = ctld.tr("%1 dropped blue smoke.", arg.unitName),
            ORANGE = ctld.tr("%1 dropped orange smoke.", arg.unitName),
            GREEN  = ctld.tr("%1 dropped green smoke.", arg.unitName),
        }
        trigger.action.outTextForCoalition(unit:getCoalition(), announce[arg.colorName], 10)
        ctld.utils.log("INFO", "CTLDCrateManager:dropSmoke — %s %s", arg.unitName, arg.colorName)
        -- Feature H: always track the smoke so auto-resume can fire it
        -- even if the player activates the toggle after the drop.
        smMgr:registerSmoke(arg.unitName, pos, arg.color)
    end

    local function doToggleAutoResume(arg)
        local newState = smMgr:toggle(arg.unitName)
        local interval = ctld.gs("smokeAutoResumeInterval")
        local msgKey   = newState
            and "Smoke auto-resume ON (%1s interval)"
            or  "Smoke auto-resume OFF"
        local msg = ctld.tr(msgKey):gsub("%%1", tostring(interval))
        local u = Unit.getByName(arg.unitName)
        local gid = ctld.utils.getGroupId(u)
        trigger.action.outTextForGroup(gid, msg, 10)
        ctld.utils.log("INFO", "CTLDSmokeManager: toggle for '%s' active=%s", arg.unitName, tostring(newState))
        -- Rebuild the full menu model (not just DCS layer) so the toggle label updates.
        -- refreshForUnit only replays the frozen memory model — buildMenu reconstructs it.
        local pm = CTLDPlayerManager.getInstance()
        if pm then
            local pObj = pm:getPlayer(arg.unitName)
            if pObj then pm:buildMenu(pObj) end
        end
    end

    menu:addCommand({ root, smokeSub }, ctld.tr("Drop Red Smoke"),    doSmoke,
        { unitName = uName, color = trigger.smokeColor.Red,    colorName = "RED" })
    menu:addCommand({ root, smokeSub }, ctld.tr("Drop Blue Smoke"),   doSmoke,
        { unitName = uName, color = trigger.smokeColor.Blue,   colorName = "BLUE" })
    menu:addCommand({ root, smokeSub }, ctld.tr("Drop Orange Smoke"), doSmoke,
        { unitName = uName, color = trigger.smokeColor.Orange, colorName = "ORANGE" })
    menu:addCommand({ root, smokeSub }, ctld.tr("Drop Green Smoke"),  doSmoke,
        { unitName = uName, color = trigger.smokeColor.Green,  colorName = "GREEN" })

    -- Feature H: toggle auto-resume (label reflects current state per unit)
    local toggleLabel = smMgr:isActive(uName)
        and ctld.tr("Smoke Auto-Resume [deactivate]")
        or  ctld.tr("Smoke Auto-Resume [activate]")
    menu:addCommand({ root, smokeSub }, toggleLabel, doToggleAutoResume, { unitName = uName })
end

-- ============================================================
-- Legacy-compatible public API (called by compat/legacy_api.lua)
-- ============================================================

--- Find a crate descriptor by weight number.
-- Uses self._weightIndex (O(1)) built by _processSpawnableCrates (singleCrates only).
-- @param weight number
-- @return table|nil  descriptor
function CTLDCrateManager:findDescriptorByWeight(weight)
    if not weight then return nil end
    if self._weightIndex then
        return self._weightIndex[weight]
    end
    -- Fallback: raw config scan (before _processSpawnableCrates ran)
    local spawnableCrates = ctld.gs("spawnableCrates")
    if not spawnableCrates then return nil end
    for _, category in pairs(spawnableCrates) do
        for _, descriptor in ipairs(category) do
            if descriptor.weight == weight then return descriptor end
        end
    end
    return nil
end

--- Spawn a crate at a DCS trigger zone (MM DO SCRIPT).
-- @param side   string   "red" | "blue"
-- @param weight number   crate weight (lookup key in spawnableCrates)
-- @param zone   string   DCS trigger zone name
-- @return CTLDCrate|nil
function CTLDCrateManager:spawnCrateAtZone(side, weight, zone)
    local trig = trigger.misc.getZone(zone)
    if not trig then
        ctld.utils.log("ERROR", "CTLDCrateManager:spawnCrateAtZone — zone not found: %s", tostring(zone))
        return nil
    end
    local descriptor = self:findDescriptorByWeight(weight)
    if not descriptor then
        ctld.utils.log("ERROR", "CTLDCrateManager:spawnCrateAtZone — no descriptor for weight=%s", tostring(weight))
        return nil
    end
    local p2  = { x = trig.point.x, y = trig.point.z }
    local pt  = { x = p2.x, y = land.getHeight(p2), z = p2.y }
    local cId = ctld.utils.sideOf(side)
    return self:spawnCrate(descriptor, pt, cId, nil, CTLDCrate.SPAWN_METHOD.MISSION_MAKER)
end

--- Spawn a crate at a Vec3 point (MM DO SCRIPT).
-- @param side   string   "red" | "blue"
-- @param weight number   crate weight
-- @param point  table    vec3 {x, y, z}
-- @param hdg    number   heading in degrees
-- @return CTLDCrate|nil
function CTLDCrateManager:spawnCrateAtPoint(side, weight, point, hdg)
    local descriptor = self:findDescriptorByWeight(weight)
    if not descriptor then
        ctld.utils.log("ERROR", "CTLDCrateManager:spawnCrateAtPoint — no descriptor for weight=%s", tostring(weight))
        return nil
    end
    local cId = ctld.utils.sideOf(side)
    return self:spawnCrate(descriptor, point, cId, nil, CTLDCrate.SPAWN_METHOD.MISSION_MAKER)
end

--- Start a recurring watcher that counts crates in a DCS zone and sets a DCS flag.
-- Reschedules every 5 seconds. Call once from a DO SCRIPT trigger.
-- @param zoneName   string          DCS trigger zone name
-- @param flagNumber number|string   DCS user flag to set to crate count
function CTLDCrateManager:startCrateCountWatcher(zoneName, flagNumber)
    local trig = trigger.misc.getZone(zoneName)
    if not trig then
        ctld.utils.log("ERROR", "CTLDCrateManager:startCrateCountWatcher — zone not found: %s", tostring(zoneName))
        return
    end
    local center = { x = trig.point.x, y = trig.point.y, z = trig.point.z }
    local radius = trig.radius
    local self_ref = self
    local function _tick()
        local count = 0
        for _, crate in pairs(self_ref.crates) do
            if crate:isOnGround() then
                if ctld.utils.getDistance("crateWatcher", crate.position, center) <= radius then
                    count = count + 1
                end
            end
        end
        -- Mission cargo that is no CTLD crate: counted while it exists, is whole and lies in the zone.
        for name in pairs(self_ref._missionCargo or {}) do
            local obj = StaticObject.getByName(name)
            if obj and obj:isExist() and obj:getLife() > 0 and not ctld.utils.inAir(obj)
                and ctld.utils.getDistance("crateWatcher", obj:getPoint(), center) <= radius then
                count = count + 1
            end
        end
        trigger.action.setUserFlag(flagNumber, count)
        ctld.scheduler.schedule(function()
            self_ref:startCrateCountWatcher(zoneName, flagNumber)
        end, nil, timer.getTime() + 5)
    end
    _tick()
end

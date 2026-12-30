-- ============================================================
-- CTLD_jtac.lua
-- CTLDJTAC entity + CTLDJTACDetector helpers + CTLDJTACManager singleton
--
-- Dependencies : CTLDConfig (ctld.gs), CTLDUtils, EventDispatcher
-- DCS API      : coalition.addGroup, Group, Unit, Spot, land, world,
--                atmosphere, trigger.action, timer
--
-- JTAC is a feature, not a unit type. It applies to:
--   - ground infantry  (loadable group with jtac=N soldier)
--   - ground vehicle   (crate descriptor with jtac=true)
--   - flying AI drone  (crate descriptor with jtac=true, isFlying=true)
--
-- JTAC lifecycle states:
--   idle       : spawned, no target acquired
--   lasing     : actively lasing a target
--   orbiting   : flying JTAC orbiting a target (implies lasing)
--   in_transit : ground JTAC embarked in a transport
--   dead       : unit destroyed
--
-- Detection: crate descriptor.jtac == true   (no separate jtacUnitTypes table)
-- Laser pool: 1111–1688 without a 0 or a 9 (assigned on spawn, freed on death);
--             an imposed code leaves the pool for good
-- Timings   : JTAC_laseIntervalSeconds / JTAC_searchIntervalSeconds (config)
-- DCS bug   : coalition.addGroup leaves group empty for ~1s →
--             first _autoLaseLoop is delayed +1s (preserved from source)
-- ============================================================

---@diagnostic disable
ctld = ctld or {}

-- ============================================================
-- CTLDJTAC  (entity)
-- ============================================================

CTLDJTAC = class()

CTLDJTAC.STATE = {
    IDLE       = "idle",
    LASING     = "lasing",
    ORBITING   = "orbiting",
    IN_TRANSIT = "in_transit",
    DEAD       = "dead",
}

-- Reasons passed to stopLase() and _stopLaseAndPublish()
CTLDJTAC.STOP_REASON = {
    TARGET_LOST   = "target_lost",
    TARGET_DESTROYED = "target_destroyed",
    STANDBY_MODE  = "standby_mode",
    IN_TRANSIT    = "jtac_in_transit",
    DEAD          = "jtac_dead",
    CODE_CHANGED  = "code_changed",
    TARGET_SELECTION = "target_selection",
    UNIT_REPLACED = "unit_replaced",   -- its DCS object is about to be recreated: no message to the players
}

-- Lock mode values (mirrors JTAC_lock config)
CTLDJTAC.LOCK_MODE = {
    ALL     = "all",
    VEHICLE = "vehicle",
    TROOP   = "troop",
}

--- Constructor.
-- @param data table:
--   groupName    (string)   DCS group name
--   laserCode    (number)   assigned laser code (1111-1688)
--   isFlying     (boolean)  drone/aircraft vs ground
--   isInfantry   (boolean)  infantry vs vehicle (ground only)
--   coalitionId  (number)   coalition.side.*
--   smokeEnabled (boolean)  auto-smoke on target
--   smokeColor   (number)   trigger.smokeColor.*
--   lockMode     (string)   "all" | "vehicle" | "troop"
--   codeImposed  (boolean)  laserCode was imposed by the caller, not drawn from the pool
--   radio        (table|nil) { freq, mod, name, ... } supplied by the caller (nil = code-derived)
function CTLDJTAC:init(data)
    self.groupName    = data.groupName
    -- unitName: set for infantry JTACs within a composite troop group (unit-keyed registry).
    -- nil for drone/vehicle JTACs (group-keyed registry). Drives Unit.getByName() path in _autoLaseLoop.
    self.unitName     = data.unitName    or nil
    self.laserCode    = data.laserCode
    self.isFlying     = data.isFlying    or false
    self.isInfantry   = data.isInfantry  or false
    self.coalitionId  = data.coalitionId
    self.smokeEnabled = data.smokeEnabled or false
    self.smokeColor   = data.smokeColor  or trigger.smokeColor.Red
    self.lockMode     = data.lockMode    or "all"
    self.state        = CTLDJTAC.STATE.IDLE
    self.codeImposed  = data.codeImposed == true

    -- Legacy parity (ctld.JTACAutoLase): a supplied radio is used as given, only its name defaulted;
    -- the code-derived one only when none is supplied.
    self.radioSupplied = data.radio ~= nil
    if self.radioSupplied then
        self.radio = {}
        for k, v in pairs(data.radio) do self.radio[k] = v end
        if self.radio.freq ~= nil then self.radio.freq = tostring(self.radio.freq) end
        self.radio.name = self.radio.name or data.groupName
    else
        self.radio = CTLDJTACDetector.calculateFMRadio(data.groupName, data.laserCode)
    end

    self.currentTarget  = nil   -- { unitName, unitType, unitId, position, laseStartTime }
    self.laserSpot      = nil
    self.irSpot         = nil

    -- Flying JTACs only: spawn position, captured so the orbit can be rebuilt on target loss.
    -- Orbit geometry itself comes from the JTAC_drone* settings, not from the crate.
    self.initialPosition      = nil   -- captured at T+2s after spawn
    self.initialRoute         = nil   -- waypoint table built by _setOrbitRoute; replayed on target loss
    self.initialRouteAssigned = false -- true once _setOrbitRoute has been called; prevents re-assignment on every tick
    self.orbitStartTime       = nil
    -- onTargetOrbit: true only while drone executes a Circle pushTask on top of its initial Mission route
    -- (i.e. state==ORBITING, = "orbitingToFollowLasedTarget"). false = drone on initial waypoint loop (IDLE).
    self.onTargetOrbit        = false
    self._routeRefreshId      = nil

    -- Target selection (1 = auto mode, string = manually selected unitName)
    self.selectedTarget = 1

    -- Per-JTAC special options (toggled via F10 menu)
    self.standbyMode         = false
    self.laseSpotCorrections = false
end

--- Begin lasing a new target.
-- @param target    table  { dcsUnit, unitName, unitType, unitId, position }
-- @param laserSpot DCS Spot object (laser)
-- @param irSpot    DCS Spot object (IR)
function CTLDJTAC:startLase(target, laserSpot, irSpot)
    self.currentTarget = {
        unitName      = target.unitName,
        unitType      = target.unitType,
        unitId        = target.unitId,
        position      = target.position,
        laseStartTime = timer.getAbsTime(),
    }
    self.laserSpot = laserSpot
    self.irSpot    = irSpot
    -- Keep ORBITING state if already orbiting; otherwise go LASING
    if self.state ~= CTLDJTAC.STATE.ORBITING then
        self.state = CTLDJTAC.STATE.LASING
    end
end

--- Stop lasing and destroy DCS spots.
-- @param reason string  CTLDJTAC.STOP_REASON.*
function CTLDJTAC:stopLase(reason)
    if self.laserSpot then self.laserSpot:destroy(); self.laserSpot = nil end
    if self.irSpot    then self.irSpot:destroy();    self.irSpot    = nil end
    self.currentTarget = nil
    -- Keep ORBITING state intact — _orbitLoop handles the ORBITING→IDLE transition
    if self.state == CTLDJTAC.STATE.LASING then
        self.state = CTLDJTAC.STATE.IDLE
    end
end

--- Update laser/IR spot position (moving target).
-- @param targetPos table {x, y, z}
function CTLDJTAC:updateLaseSpot(targetPos)
    if self.laserSpot then self.laserSpot:setPoint(targetPos) end
    if self.irSpot    then self.irSpot:setPoint(targetPos)    end
    if self.currentTarget then
        self.currentTarget.position = targetPos
    end
end

--- Flying JTAC: begin orbiting.
-- @param t number  timer.getTime() at orbit start
function CTLDJTAC:startOrbit(t)
    self.state        = CTLDJTAC.STATE.ORBITING
    self.orbitStartTime = t or timer.getTime()
end

--- Flying JTAC: stop orbiting, return to IDLE.
function CTLDJTAC:stopOrbit()
    self.state          = CTLDJTAC.STATE.IDLE
    self.orbitStartTime = nil
end

--- Ground JTAC: mark as embarked in a transport.
function CTLDJTAC:setInTransit()
    self:stopLase(CTLDJTAC.STOP_REASON.IN_TRANSIT)
    self.state = CTLDJTAC.STATE.IN_TRANSIT
end

--- Mark JTAC as dead and clean up spots.
function CTLDJTAC:kill()
    self:stopLase(CTLDJTAC.STOP_REASON.DEAD)
    self.state = CTLDJTAC.STATE.DEAD
end

--- Destroy DCS group + spots.
function CTLDJTAC:destroy()
    self:stopLase(CTLDJTAC.STOP_REASON.DEAD)
    local g = Group.getByName(self.groupName)
    if g then g:destroy() end
end


-- ============================================================
-- Laser code bounds are now MM-configurable:
-- ctld.gs("jtacLaserCodeMin") / ctld.gs("jtacLaserCodeMax").

-- CTLDJTACDetector  (static helpers — no instance)
-- ============================================================

CTLDJTACDetector = {}

--- Compute FM radio frequency from laser code.
-- Formula from CTLD_jtac.lua source (ctld.JTACAutoLase, lines 72-74):
--   freq = 30 + floor((code-1000)/100) + ((code-1000) mod 100) * 0.05
-- Range: laser 1111–1688 → FM ~31.5–40.4 MHz
-- @param groupName string
-- @param laserCode number
-- @return table { name, freq (string MHz), mod } or nil
function CTLDJTACDetector.calculateFMRadio(groupName, laserCode)
    local code = tonumber(laserCode)
    if not code or code < ctld.gs("jtacLaserCodeMin") or code > ctld.gs("jtacLaserCodeMax") then return nil end
    local laserB  = math.floor((code - 1000) / 100)
    local laserCD = code - 1000 - laserB * 100
    local freq    = tostring(30 + laserB + laserCD * 0.05)
    return { name = groupName, freq = freq, mod = "fm" }
end

--- A unit a JTAC may lase: active and on the ground or water, never an aircraft in flight (v1).
function CTLDJTACDetector.isGroundTarget(unit)
    if unit.isActive and not unit:isActive() then return false end
    return not ctld.utils.inAir(unit)   -- a parked CH-47 can read "in the air"
end

--- The one measure of JTAC range, for a new target and for the one already lased: straight line, as the search.
function CTLDJTACDetector.inRange(from, to, maxDistance)
    if not maxDistance then return true end
    local dx, dy, dz = to.x - from.x, to.y - from.y, to.z - from.z
    return dx * dx + dy * dy + dz * dz <= maxDistance * maxDistance
end

--- Find all visible enemies for a JTAC unit, sorted by priority then distance.
-- Uses world.searchObjects (sphere) + land.isVisible (LOS, +2m Y offset).
-- Priority tiers: hpriority(1) > priority(2) > Air Defence(3) > standard(4).
-- Returns a sorted list so callers can iterate for target deconfliction.
-- API: world.searchObjects — verified Hoggit 2026-04-01
-- API: land.isVisible      — verified CTLD_jtac.lua source
-- @param jtacUnit    DCS Unit object
-- @param lockMode    string  "all" | "vehicle" | "troop"
-- @param maxDistance number  metres
-- @return table  sorted array of { dcsUnit, unitName, unitType, unitId, position, priority, distance }
function CTLDJTACDetector.findAllVisibleEnemies(jtacUnit, lockMode, maxDistance)
    if not jtacUnit or not jtacUnit:isExist() then return {} end

    local jtacPos  = jtacUnit:getPoint()
    local jtacCoal = jtacUnit:getCoalition()
    local offsetA  = { x = jtacPos.x, y = jtacPos.y + 2, z = jtacPos.z }
    local results  = {}

    world.searchObjects(
        Object.Category.UNIT,
        { id = world.VolumeType.SPHERE, params = { point = jtacPos, radius = maxDistance } },
        function(unit, _)
            if unit:getCoalition() == jtacCoal then return true end
            if not unit:isExist() or unit:getLife() <= 1 then return true end
            if not CTLDJTACDetector.isGroundTarget(unit) then return true end

            local attrs      = unit:getDesc().attributes or {}
            local isVehicle  = attrs["Vehicles"] == true or attrs["Armored vehicles"] == true
            local isInfantry = attrs["Infantry"] == true
            if lockMode == CTLDJTAC.LOCK_MODE.VEHICLE and not isVehicle  then return true end
            if lockMode == CTLDJTAC.LOCK_MODE.TROOP   and not isInfantry then return true end

            -- LOS check (+2m height offset — avoids terrain/hull occlusion at ground level)
            local unitPos = unit:getPoint()
            if not CTLDJTACDetector.inRange(jtacPos, unitPos, maxDistance) then return true end
            local offsetB = { x = unitPos.x, y = unitPos.y + 2, z = unitPos.z }
            if not land.isVisible(offsetA, offsetB) then return true end

            local dist     = ctld.utils.getDistance("CTLDJTACDetector.findAllVisibleEnemies", jtacPos, unitPos)
            local name     = unit:getName()
            local typeName = unit:getTypeName()
            local priority
            if string.find(name, "hpriority") or string.find(typeName, "hpriority") then
                priority = 1
            elseif string.find(name, "priority") or string.find(typeName, "priority") then
                priority = 2
            elseif attrs["Air Defence"] == true then
                priority = 3
            else
                priority = 4
            end

            results[#results + 1] = {
                dcsUnit  = unit,
                unitName = name,
                unitType = typeName,
                unitId   = unit:getID(),
                position = unitPos,
                priority = priority,
                distance = dist,
            }
            return true
        end,
        nil
    )

    table.sort(results, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        return a.distance < b.distance
    end)

    return results
end

--- Find the nearest visible enemy for a JTAC unit.
-- Thin wrapper around findAllVisibleEnemies — returns only the first (best) candidate.
-- @param jtacUnit    DCS Unit object
-- @param lockMode    string  "all" | "vehicle" | "troop"
-- @param maxDistance number  metres
-- @return table or nil  { dcsUnit, unitName, unitType, unitId, position, priority, distance }
function CTLDJTACDetector.findNearestVisibleEnemy(jtacUnit, lockMode, maxDistance)
    return CTLDJTACDetector.findAllVisibleEnemies(jtacUnit, lockMode, maxDistance)[1]
end

--- Line-of-sight check (convenience wrapper).
-- API: land.isVisible — verified CTLD_jtac.lua source
-- @param posA table {x,y,z}
-- @param posB table {x,y,z}
-- @return boolean
function CTLDJTACDetector.checkLOS(posA, posB)
    return land.isVisible(posA, posB)
end

--- Compute predictive laser-spot correction for a moving target.
-- Compensates target velocity (+1.0s anticipation) and wind (-1.05s).
-- API: atmosphere.getWind — verified CTLD_jtac.lua source
-- @param targetPos      table {x,y,z}
-- @param targetVelocity table {x,y,z}  Unit:getVelocity()
-- @param wind           table {x,y,z}  atmosphere.getWind(pos)
-- @return table {x,y,z}
function CTLDJTACDetector.calculateCorrectedSpot(targetPos, targetVelocity, wind)
    return {
        x = targetPos.x + targetVelocity.x * 1.0 - wind.x * 1.05,
        y = targetPos.y,
        z = targetPos.z + targetVelocity.z * 1.0 - wind.z * 1.05,
    }
end


-- ============================================================
-- CTLDJTACMessage  (static — message builder)
-- ============================================================

CTLDJTACMessage = {}

--- Build short + full notification strings from a structured context.
-- All i18n calls are co-located here. No message logic elsewhere.
--
-- Supported events:
--   "new_target"        JTAC locks a new target
--   "target_reacquired" manually-selected target back in LOS
--   "target_lost"       target alive but LOS broken
--   "target_destroyed"  target confirmed dead
--   "kia"               JTAC unit destroyed
--   "no_targets"        search loop found nothing (optional use)
--   "code_changed"      JTAC re-coded because its code was imposed on another JTAC
--
-- @param ctx table:
--   event       (string)       one of the events above
--   jtacName    (string)       JTAC group name
--   targetType  (string|nil)   DCS typeName of target
--   laserCode   (number|nil)   assigned laser code
--   positionStr (string|nil)   pre-formatted MGRS/DMS string
--   wasSelected (boolean)      target was manually selected by player
--   standby     (boolean)      standby mode active (laser off)
--   radio       (table|nil)    JTAC radio { freq, mod } (code_changed and nine_line)
--   "nine_line"         the 9-line sheet a player asks for (targetType nil = no target)
--
-- @return table { short (string), full (string) }
--   short : concise, suitable for SRS read-out (no coords)
--   full  : detailed, displayed on screen (includes code + position)
function CTLDJTACMessage.build(ctx)
    local name  = ctx.jtacName   or "JTAC"
    local ttype = ctx.targetType or ctld.tr("unknown")
    local code  = ctx.laserCode  and tostring(ctx.laserCode) or ctld.tr("UNKNOWN")
    local pos   = ctx.positionStr or ""

    local codePosStr = ctld.tr(". CODE: %1. POSITION: %2", code, pos)

    local short, full

    if ctx.event == "new_target" then
        local verb = ctx.standby
            and ctld.tr("standing by on")
            or  ctld.tr("lasing")
        if ctx.wasSelected then
            short = ctld.tr("%1, selected %2 %3", name, verb, ttype)
        else
            short = ctld.tr("%1, %2 new target, %3", name, verb, ttype)
        end
        full = short .. codePosStr

    elseif ctx.event == "target_reacquired" then
        short = ctld.tr("%1, selected target reacquired, %2", name, ttype)
        full  = short .. codePosStr

    elseif ctx.event == "target_lost" then
        if ctx.wasSelected then
            short = ctld.tr("%1, selected target lost, temporarily lasing %2", name, ttype)
        else
            short = ctld.tr("%1, target lost.", name)
        end
        full = short

    elseif ctx.event == "target_destroyed" then
        if ctx.wasSelected then
            short = ctld.tr("%1, selected target destroyed.", name)
        else
            short = ctld.tr("%1, target destroyed.", name)
        end
        full = short

    elseif ctx.event == "kia" then
        short = ctld.tr("JTAC %1 KIA!", name)
        full  = short

    elseif ctx.event == "no_targets" then
        short = ctld.tr("%1, no targets in range.", name)
        full  = short

    elseif ctx.event == "nine_line" then
        local head
        if ctx.radio and ctx.radio.freq then
            head = ctld.tr("%1, available on %2 %3.", name, ctx.radio.freq, string.upper(ctx.radio.mod or "FM"))
        else
            head = name .. "."
        end
        local state
        if ctx.targetType then
            state = ctx.wasSelected and ctld.tr("Target: %1 (selected).", ttype) or ctld.tr("Target: %1.", ttype)
            if ctx.standby then state = state .. " " .. ctld.tr("Laser off (standby).") end
        elseif ctx.standby then
            state = ctld.tr("Laser off (standby).")
        else
            state = ctld.tr("No target, searching.")
        end
        short = head .. " " .. state .. " " .. ctld.tr("Laser code %1.", code)
        full  = head .. "\n" .. state .. "\n" .. ctld.tr("CODE: %1", code)
        if pos ~= "" then full = full .. "\n" .. ctld.tr("POSITION: %1", pos) end

    elseif ctx.event == "code_changed" then
        if ctx.radio and ctx.radio.freq then
            short = ctld.tr("%1, laser code changed to %2, now on %3 %4.",
                name, code, ctx.radio.freq, string.upper(ctx.radio.mod or "FM"))
        else
            short = ctld.tr("%1, laser code changed to %2.", name, code)
        end
        full = short

    else
        short = name .. " " .. tostring(ctx.event)
        full  = short
    end

    return { short = short, full = full }
end


-- ============================================================
-- CTLDJTACManager  (singleton)
-- ============================================================

CTLDJTACManager = class()
CTLDJTACManager._instance = nil

--- Return (or create) the singleton instance.
function CTLDJTACManager.getInstance()
    if not CTLDJTACManager._instance then
        local o          = setmetatable({}, CTLDJTACManager)
        o.jtacs          = {}
        o._laserPool     = {}
        o._pendingJTACs  = {}
        o._orbitScheduleId = nil
        -- Target deconfliction: { [enemyUnitName] = jtacKey } — tracks targets currently being lased.
        -- Prevents multiple concurrent JTACs from lasing the same target.
        o._claimedTargets = {}
        -- JTAC quota counters: number of JTAC objects spawned by players (definitive, non-refillable).
        -- Keyed by coalition.side (1=RED, 2=BLUE). Does NOT count MM JTACs or infantry JTAC soldiers.
        o._jtacSlotsUsed  = { [1] = 0, [2] = 0 }
        o:_initLaserPool()
        CTLDJTACManager._instance = o
        CTLDPlayerManager.getInstance():registerMenuSection({
            key       = "jtac",
            manager   = o,
            method    = "buildMenuSection",
            configKey = "JTAC_jtacStatusF10",
            order     = 90,
        })
    end
    return CTLDJTACManager._instance
end
--- Backward-compatibility alias — prefer getInstance() in new code.
CTLDJTACManager.get = CTLDJTACManager.getInstance

--- Spawn a JTAC from an unpacked crate.
-- The DCS group must already exist in the world (spawned by CTLDCrateManager).
-- DCS bug workaround: first _autoLaseLoop is delayed +1s (group units empty on spawn).
-- @param groupName string   DCS group name
-- @param cfg       table    { laserCode, smokeEnabled, smokeColor, lockMode, radio }  (all optional)
-- @param spawner   table    { playerName, unitName, unitId, coalition }
-- @return CTLDJTAC or nil
function CTLDJTACManager:spawnJTAC(groupName, cfg, spawner)
    local dcsGroup = Group.getByName(groupName)
    if not dcsGroup then
        ctld.logError("CTLDJTACManager:spawnJTAC — group not found: " .. tostring(groupName))
        return nil
    end

    -- Resolve or assign laser code
    local laserCode, codeImposed = self:_resolveLaserCode(groupName, cfg and cfg.laserCode)
    if not laserCode then
        ctld.logError("CTLDJTACManager:spawnJTAC — laser code pool exhausted")
        return nil
    end

    local coalitionId = dcsGroup:getCoalition()

    -- Unit may be nil for ~1s after spawn (DCS bug); classify defensively
    local dcsUnit    = dcsGroup:getUnits()[1]
    local isFlying   = false
    local isInfantry = false
    if dcsUnit then
        local attrs  = dcsUnit:getDesc().attributes or {}
        isFlying     = attrs["Planes"] == true or attrs["Helicopters"] == true
        isInfantry   = attrs["Infantry"] == true
    end

    -- Explicit false from caller must not be overridden by config (boolean or-pattern trap)
    local smokeEnabled
    if cfg and cfg.smokeEnabled ~= nil then
        smokeEnabled = cfg.smokeEnabled
    elseif coalitionId == coalition.side.RED then
        smokeEnabled = ctld.gs("JTAC_smokeOn_RED")
    else
        smokeEnabled = ctld.gs("JTAC_smokeOn_BLUE")
    end
    local smokeColor
    if cfg and cfg.smokeColor ~= nil then
        smokeColor = cfg.smokeColor
    elseif coalitionId == coalition.side.RED then
        smokeColor = ctld.gs("JTAC_smokeColour_RED")
    else
        smokeColor = ctld.gs("JTAC_smokeColour_BLUE")
    end
    local lockMode = (cfg and cfg.lockMode) or ctld.gs("JTAC_lock")

    local jtac = CTLDJTAC:new({
        groupName    = groupName,
        laserCode    = laserCode,
        codeImposed  = codeImposed,
        isFlying     = isFlying,
        isInfantry   = isInfantry,
        coalitionId  = coalitionId,
        smokeEnabled = smokeEnabled,
        smokeColor   = smokeColor,
        lockMode     = lockMode,
        radio        = cfg and cfg.radio,
    })

    self.jtacs[groupName] = jtac
    self:_logRegistered(groupName, jtac)

    -- DCS bug: coalition.addGroup leaves the group empty for ~1s after spawn.
    -- isFlying may be false if the unit wasn't readable yet. Schedule a T+2s retry
    -- that re-classifies the unit and starts orbit loop if needed.
    local function _tryInitFlying()
        local mgr = CTLDJTACManager.getInstance()
        local j   = mgr.jtacs[groupName]
        if not j then return end
        local g = Group.getByName(groupName)
        if not g then return end
        local u = g:getUnits()[1]
        if not u then return end

        -- Re-classify if isFlying was missed at registration time
        if not j.isFlying then
            local attrs = u:getDesc().attributes or {}
            if attrs["Planes"] == true or attrs["Helicopters"] == true then
                j.isFlying = true
            end
        end

        -- Capture initial position
        if j.isFlying and not j.initialPosition then
            j.initialPosition = u:getPoint()
        end

        -- Start orbit loop if not already running
        if j.isFlying and not mgr._orbitScheduleId then
            mgr._orbitScheduleId = ctld.scheduler.schedule(
                function(_, t) return CTLDJTACManager.getInstance():_orbitLoop(t) end,
                nil,
                timer.getTime() + 3
            )
        end
    end

    _tryInitFlying()
    -- Always schedule retry: covers DCS 1s delay even when immediate call succeeds partially
    ctld.scheduler.schedule(function() _tryInitFlying() end, nil, timer.getTime() + 2)

    -- DCS spawn bug: delay first auto-lase loop by 1s so group:getUnits()[1] is populated
    ctld.scheduler.schedule(
        function(gn, t) return CTLDJTACManager.getInstance():_autoLaseLoopFor(jtac, gn, t) end,
        groupName,
        timer.getTime() + 1
    )

    -- Publish event (dcsUnit may be nil within the 1s DCS spawn window — acceptable)
    self:_publishEvent("OnJTACSpawned", {
        jtac = {
            groupName  = groupName,
            groupId    = dcsGroup:getID(),
            unitName   = dcsUnit and dcsUnit:getName()    or groupName,
            unitId     = dcsUnit and dcsUnit:getID()      or nil,
            unitType   = dcsUnit and dcsUnit:getTypeName() or nil,
            coalition  = coalitionId,
            position   = dcsUnit and dcsUnit:getPoint()   or nil,
            isFlying   = isFlying,
            isInfantry = isInfantry,
            route      = jtac.initialRoute,
        },
        spawner      = spawner,
        laserCode    = laserCode,
        smokeEnabled = smokeEnabled,
        smokeColor   = smokeColor,
        lockMode     = lockMode,
        radio        = jtac.radio,
        timestamp    = timer.getAbsTime(),
    })

    -- Rebuild player menus so the new per-JTAC submenu appears immediately.
    CTLDPlayerManager.getInstance():refreshAll()

    return jtac
end

--- Get a JTAC entity by DCS group name.
-- @param groupName string
-- @return CTLDJTAC or nil
function CTLDJTACManager:getJTACByName(groupName)
    return self.jtacs[groupName]
end

--- Mark a ground JTAC as in-transit (called by CTLDTroopManager / CTLDVehicleSpawner).
-- @param groupName string   JTAC group name
-- @param transport table    { unitName, playerName }
function CTLDJTACManager:setJTACInTransit(groupName, transport)
    local jtac = self.jtacs[groupName]
    if not jtac or jtac.state == CTLDJTAC.STATE.DEAD then return end

    jtac:setInTransit()
    self:_releaseAllTargetsFor(jtac.unitName or groupName)

    self:_publishEvent("OnJTACInTransit", {
        jtac      = { groupName = groupName, coalition = jtac.coalitionId },
        transport = transport,
        timestamp = timer.getAbsTime(),
    })
end

--- Sets a group halted for lasing back on its route, unless another JTAC of that group is still lasing.
-- @param jtac CTLDJTAC
function CTLDJTACManager:_resumeMovement(jtac)
    local groupName = jtac.haltedGroup
    if not groupName then return end
    jtac.haltedGroup = nil
    for _, other in pairs(self.jtacs) do
        if other ~= jtac and other.haltedGroup == groupName and other.currentTarget then return end
    end
    local group = Group.getByName(groupName)
    if group and group:isExist() then trigger.action.groupContinueMoving(group) end
end

--- Silently deregister a JTAC (vehicle repacked into crates).
-- Stops lasing, frees laser code, removes from registry.
-- Does NOT publish OnJTACDead — repack is not a combat death.
-- @param groupName string
function CTLDJTACManager:deregisterJTAC(groupName)
    local jtac = self.jtacs[groupName]
    if not jtac then return end
    -- Release active target claim (stopLase below does not call _stopLaseAndPublish)
    local jtacKey = jtac.unitName or groupName
    if jtac.currentTarget then
        self:_releaseTarget(jtac.currentTarget.unitName, jtacKey)
    end
    self:_releaseAllTargetsFor(jtacKey)  -- belt-and-suspenders: clear any stale claims
    jtac:stopLase(CTLDJTAC.STOP_REASON.IN_TRANSIT)
    self:_resumeMovement(jtac)
    if not jtac.codeImposed then self:_freeLaserCode(jtac.laserCode) end
    self.jtacs[groupName] = nil
    ctld.utils.log("INFO", "CTLDJTACManager:deregisterJTAC — '%s' silently deregistered", groupName)
    -- Rebuild player menus to remove the deregistered JTAC submenu.
    CTLDPlayerManager.getInstance():refreshAll()
end

--- Move a group's JTAC to the new group of the vehicle that holds its role (same registry entry, code and settings).
-- @param oldName string
-- @param newName string
function CTLDJTACManager:moveJTAC(oldName, newName)
    local jtac = self.jtacs[oldName]
    if not jtac or jtac.unitName then return end
    if jtac.currentTarget then self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.IN_TRANSIT) end
    self:_releaseAllTargetsFor(oldName)
    self.jtacs[oldName] = nil
    self.jtacs[newName] = jtac
    jtac.groupName = newName
    jtac._targetTypes = nil
    -- The loop of the old name stops by itself: it finds nothing registered under it.
    ctld.scheduler.schedule(
        function(gn, t) return CTLDJTACManager.getInstance():_autoLaseLoopFor(jtac, gn, t) end,
        newName,
        timer.getTime() + 1
    )
    CTLDPlayerManager.getInstance():refreshAll()
end

--- Resume auto-lase for a JTAC after vehicle unload.
-- Restores state to IDLE; the _autoLaseLoop, still running, takes over.
-- @param groupName string
function CTLDJTACManager:resumeJTAC(groupName)
    local jtac = self.jtacs[groupName]
    if not jtac then return end
    -- A group that kept working while one of its vehicles was carried has nothing to resume.
    if jtac.state ~= CTLDJTAC.STATE.IN_TRANSIT then return end
    jtac.state = CTLDJTAC.STATE.IDLE
    ctld.utils.log("INFO", "CTLDJTACManager:resumeJTAC — '%s' resumed after unload", groupName)
end

--- Smoke current target on demand (F10 menu action).
-- Applies JTAC_smokeMarginOfError offset.
-- @param groupName string
function CTLDJTACManager:requestSmoke(groupName)
    local jtac = self.jtacs[groupName]
    if not jtac or not jtac.currentTarget then return end

    local targetPos = jtac.currentTarget.position
    local margin    = ctld.gs("JTAC_smokeMarginOfError")
    local smokePos  = {
        x = targetPos.x + (ctld.gs("JTAC_smokeOffset_x")) + math.random(-margin, margin),
        y = targetPos.y + (ctld.gs("JTAC_smokeOffset_y")),
        z = targetPos.z + (ctld.gs("JTAC_smokeOffset_z")) + math.random(-margin, margin),
    }

    trigger.action.smoke(smokePos, jtac.smokeColor)

    self:_publishEvent("OnJTACSmokeTarget", {
        jtac          = { groupName = groupName, coalition = jtac.coalitionId },
        target        = { unitName = jtac.currentTarget.unitName, position = targetPos },
        smokePosition = smokePos,
        smokeColor    = jtac.smokeColor,
        timestamp     = timer.getAbsTime(),
    })
end

--- Called when a JTAC unit is destroyed (routed from CTLDDCSEventBridge / S_EVENT_DEAD).
-- @param groupName string
-- @param killer    table or nil  { unitName, playerName }
function CTLDJTACManager:killJTAC(groupName, killer)
    local jtac = self.jtacs[groupName]
    if not jtac then return end

    local lastTarget = jtac.currentTarget
    jtac:kill()
    self:_releaseAllTargetsFor(jtac.unitName or groupName)

    local kiaMsg = CTLDJTACMessage.build({ event = "kia", jtacName = groupName })
    ctld.utils.notifyCoalition(kiaMsg.full, 10, jtac.coalitionId, jtac.radio, kiaMsg.short)

    self:_publishEvent("OnJTACDead", {
        jtac = {
            groupName = groupName,
            coalition = jtac.coalitionId,
            laserCode = jtac.laserCode,
        },
        killer      = killer,
        lastTarget  = lastTarget,
        timestamp   = timer.getAbsTime(),
    })

    if not jtac.codeImposed then self:_freeLaserCode(jtac.laserCode) end
    self.jtacs[groupName] = nil
    -- Rebuild player menus to remove the dead JTAC submenu.
    CTLDPlayerManager.getInstance():refreshAll()
end

-- ============================================================
-- Legacy-compatible public API (called by compat/legacy_api.lua)
-- ============================================================

--- Spawn a flying JTAC from an unpacked crate and start auto-lase.
-- Orchestrates: ctld.utils.buildGroupUnitDef → spawnFromDescriptor → startLase.
-- Can also be called from legacy DO SCRIPT (ctld.JTACAutoLase wrapper path).
-- @param transport  Unit    transport unit (player helicopter)
-- @param position   vec3    horizontal spawn position {x, y, z} (y = ground level)
-- @param descriptor table   crate descriptor { unit, spawnAs, isJTAC, ... }
-- @param countryId  number  country.id.*
-- @return boolean  true if spawn succeeded
function CTLDJTACManager:deployAirJTAC(transport, position, descriptor, countryId)
    if ctld.gs("JTAC_dropEnabled") == false then
        ctld.utils.log("INFO", "CTLDJTACManager:deployAirJTAC — JTAC_dropEnabled=false, skipped")
        return false
    end
    -- Default spawnAs to "AIRPLANE" when field absent (legacy compat)
    local desc  = descriptor.spawnAs and descriptor or { spawnAs = "AIRPLANE", unit = descriptor.unit, isJTAC = true }
    local gid   = ctld.utils.getNextUniqId()
    local uid   = ctld.utils.getNextUniqId()
    local gname = string.format("CTLD_AIR_%d", gid)
    local unitDef = ctld.utils.buildGroupUnitDef(desc, position, gname, gid, uid)
    local cId = countryId or ctld.utils.resolveCountryId(
        transport and transport:getCoalition() or coalition.side.BLUE, transport)
    local ok, err = ctld.utils.spawnFromDescriptor(desc, cId, unitDef)
    if not ok then
        local errStr = type(err) == "table" and ctld.utils.p(err) or tostring(err)
        ctld.utils.log("WARNING",
            "CTLDJTACManager:deployAirJTAC — spawnFromDescriptor failed: " .. errStr)
        return false
    end
    self:startLase(gname)
    ctld.utils.log("INFO",
        string.format("CTLDJTACManager:deployAirJTAC — spawned %s as %s spawnAs=%s",
            gname, descriptor.unit, desc.spawnAs))
    return true
end

--- Activate auto-lase for an existing DCS JTAC group (MM DO SCRIPT).
-- Equivalent to legacy ctld.JTACAutoLase(). Wraps spawnJTAC with converted params.
-- @param groupName  string   DCS group name
-- @param laserCode  number   laser code 1111-1688 (nil = auto-assigned)
-- @param smoke      boolean  enable smoke on target
-- @param lock       string   "all" | "vehicle" | "troop" (nil = "all")
-- @param colour     number   trigger.smokeColor.* (nil = Red)
-- @param radio      table    { freq, mod, name } (nil = auto)
-- @return CTLDJTAC|nil
function CTLDJTACManager:autoLase(groupName, laserCode, smoke, lock, colour, radio)
    if self.jtacs[groupName] then
        ctld.utils.log("WARN", "CTLDJTACManager:autoLase — JTAC already active: %s", groupName)
        return self.jtacs[groupName]
    end
    -- A late-activated group is retried until it is active, as in v1.
    local group = Group.getByName(groupName)
    local first = group and group:getUnits()[1]
    if first and first.isActive and not first:isActive() then
        self._waiting = self._waiting or {}
        local token = {}
        self._waiting[groupName] = token   -- stopAutoLase drops it
        ctld.scheduler.schedule(function()
            local jm = CTLDJTACManager.getInstance()
            if jm._waiting and jm._waiting[groupName] == token then
                jm:autoLase(groupName, laserCode, smoke, lock, colour, radio)
            end
        end, nil, timer.getTime() + CTLDJTACManager._INACTIVE_RETRY)
        return nil
    end

    local cfg = {
        laserCode    = laserCode and tonumber(laserCode) or nil,
        smokeEnabled = smoke == true,
        lockMode     = (lock == "vehicle" or lock == "troop") and lock or "all",
        smokeColor   = colour or trigger.smokeColor.Red,
        radio        = radio,
    }
    return self:spawnJTAC(groupName, cfg, nil)
end

CTLDJTACManager._INACTIVE_RETRY = 30   -- seconds

--- Activate auto-lase with a 1-second delay (legacy ctld.JTACStart behaviour).
-- @param groupName  string
-- @param laserCode  number
-- @param smoke      boolean
-- @param lock       string
-- @param colour     number
-- @param radio      table
function CTLDJTACManager:startLase(groupName, laserCode, smoke, lock, colour, radio)
    ctld.scheduler.schedule(
        function(args, t)
            CTLDJTACManager.getInstance():autoLase(
                args[1], args[2], args[3], args[4], args[5], args[6])
        end,
        { groupName, laserCode, smoke, lock, colour, radio },
        timer.getTime() + 1
    )
end

--- Register and start auto-lase for a JTAC infantry unit within a composite troop group.
-- Unlike spawnJTAC/startLase (which operate on single-unit DCS groups keyed by groupName),
-- this function targets a specific DCS unit by unitName (part of a composite group).
-- Registry key: unitName. Auto-lase loop uses Unit.getByName() instead of Group.getByName().
-- Death detection: handled by S_EVENT_DEAD → CTLDTroopManager:onUnitDead → killJTAC.
-- @param unitName  string   DCS unit name (JTAC-role infantry in a composite troop group)
-- @param cfg       table    { laserCode, smokeEnabled, smokeColor, lockMode } (all optional)
-- @return CTLDJTAC or nil
function CTLDJTACManager:startLaseTroopUnit(unitName, cfg)
    if self.jtacs[unitName] then
        ctld.utils.log("WARN", "CTLDJTACManager:startLaseTroopUnit — already active: %s", unitName)
        return self.jtacs[unitName]
    end

    local dcsUnit = Unit.getByName(unitName)
    if not dcsUnit or not dcsUnit:isExist() then
        ctld.utils.log("WARN", "CTLDJTACManager:startLaseTroopUnit — unit not found: %s", tostring(unitName))
        return nil
    end

    local laserCode, codeImposed = self:_resolveLaserCode(unitName, cfg and cfg.laserCode)
    if not laserCode then
        ctld.logError("CTLDJTACManager:startLaseTroopUnit — laser code pool exhausted")
        return nil
    end

    local coalitionId = dcsUnit:getCoalition()
    local attrs       = dcsUnit:getDesc().attributes or {}
    local isInfantry  = attrs["Infantry"] == true

    local smokeEnabled
    if cfg and cfg.smokeEnabled ~= nil then
        smokeEnabled = cfg.smokeEnabled
    elseif coalitionId == coalition.side.RED then
        smokeEnabled = ctld.gs("JTAC_smokeOn_RED")
    else
        smokeEnabled = ctld.gs("JTAC_smokeOn_BLUE")
    end

    local smokeColor
    if cfg and cfg.smokeColor ~= nil then
        smokeColor = cfg.smokeColor
    elseif coalitionId == coalition.side.RED then
        smokeColor = ctld.gs("JTAC_smokeColour_RED")
    else
        smokeColor = ctld.gs("JTAC_smokeColour_BLUE")
    end

    local lockMode = (cfg and cfg.lockMode) or ctld.gs("JTAC_lock")

    local jtac = CTLDJTAC:new({
        groupName    = unitName,   -- registry key (= unitName for troop JTACs)
        unitName     = unitName,   -- marks as unit-keyed; drives Unit.getByName() in _autoLaseLoop
        laserCode    = laserCode,
        codeImposed  = codeImposed,
        isFlying     = false,
        isInfantry   = isInfantry,
        coalitionId  = coalitionId,
        smokeEnabled = smokeEnabled,
        smokeColor   = smokeColor,
        lockMode     = lockMode,
    })

    self.jtacs[unitName] = jtac

    ctld.scheduler.schedule(
        function(un, t) return CTLDJTACManager.getInstance():_autoLaseLoopFor(jtac, un, t) end,
        unitName,
        timer.getTime() + 1
    )

    self:_publishEvent("OnJTACSpawned", {
        jtac = {
            groupName  = unitName,
            unitName   = unitName,
            laserCode  = laserCode,
            coalition  = coalitionId,
            isFlying   = false,
            isInfantry = isInfantry,
        },
        timestamp = timer.getAbsTime(),
    })

    self:_logRegistered(unitName, jtac)
    return jtac
end

--- Stop auto-lase for a JTAC group and deregister it, without firing the Dead event (v1 JTACAutoLaseStop, which
-- cleaned the JTAC up). A following autoLase under the same name registers it afresh (#333).
-- @param groupName string
function CTLDJTACManager:stopAutoLase(groupName)
    if self._waiting and self._waiting[groupName] then
        self._waiting[groupName] = nil   -- not yet activated: the retry is cancelled
        if not self.jtacs[groupName] then return end
    end
    if not self.jtacs[groupName] then
        ctld.utils.log("WARN", "CTLDJTACManager:stopAutoLase — JTAC not found: %s", tostring(groupName))
        return
    end
    ctld.utils.log("INFO", "CTLDJTACManager:stopAutoLase — '%s' stopped", groupName)
    self:deregisterJTAC(groupName)
end

--- Destroy all active JTACs and reset state.
function CTLDJTACManager:cleanup()
    for _, jtac in pairs(self.jtacs) do
        jtac:destroy()
    end
    self.jtacs           = {}
    self._claimedTargets = {}
    self._laserPool      = {}
    self:_initLaserPool()
    self._orbitScheduleId = nil
end


-- ──────────────────────────────────────────────────
-- Private
-- ──────────────────────────────────────────────────

--- The unit a group's JTAC observes and lases from: the first live one that is not inside an aircraft (DCS cargo
-- leaves a carried vehicle in its group).
-- @return Unit|nil, boolean  nil with true when every live unit is carried
function CTLDJTACManager:_groupObserver(group)
    local carried = false
    local vehicles = CTLDVehicleSpawner.getInstance()
    for _, unit in ipairs(group:getUnits()) do
        if unit:isExist() then
            local name = unit:getName()
            if not vehicles:isNativelyCarried(name) then return unit, false end
            carried = carried or not vehicles:hasLeftGroup(name)
        end
    end
    return nil, carried
end

--- The auto-lase loop of one registry entry: it stops as soon as the entry under its name is absent or another one,
-- so a JTAC deregistered then registered again under the same name runs a single loop, its new one (#333).
-- @param jtac      CTLDJTAC  the entry the loop was started for
-- @param groupName string    its registry key
-- @param t         number
-- @return number or nil
function CTLDJTACManager:_autoLaseLoopFor(jtac, groupName, t)
    if self.jtacs[groupName] ~= jtac then return nil end
    return self:_autoLaseLoop(groupName, t)
end

--- Main auto-lase loop for one JTAC. Self-rescheduling via timer.scheduleFunction.
-- Interval: JTAC_laseIntervalSeconds when lasing, JTAC_searchIntervalSeconds when searching.
-- @param groupName string
-- @param t         number  timer.getTime() at call time (provided by scheduleFunction)
-- @return number or nil    next schedule time (nil stops the loop)
function CTLDJTACManager:_autoLaseLoop(groupName, t)
    local jtac = self.jtacs[groupName]
    if not jtac then return nil end
    if jtac.state == CTLDJTAC.STATE.DEAD then return nil end

    local searchInterval = ctld.gs("JTAC_searchIntervalSeconds")
    local laseInterval   = ctld.gs("JTAC_laseIntervalSeconds")

    -- In transit: unit intentionally absent from map — do not probe DCS group existence.
    -- (virtual load: unit destroyed; dcs_native load: unit inside aircraft — both absent from ground)
    if jtac.state == CTLDJTAC.STATE.IN_TRANSIT then
        return t + searchInterval
    end

    -- Standby mode: stop lasing if active, wait
    if jtac.standbyMode then
        if jtac.currentTarget then
            self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.STANDBY_MODE)
        end
        self:_resumeMovement(jtac)
        return t + searchInterval
    end

    -- Resolve JTAC unit:
    --   unit-keyed (infantry in composite troop group): Unit.getByName(jtac.unitName)
    --   group-keyed (drone, vehicle — single-unit DCS group): Group.getByName():getUnits()[1]
    local jtacUnit
    if jtac.unitName then
        jtacUnit = Unit.getByName(jtac.unitName)
        if not jtacUnit or not jtacUnit:isExist() then
            -- Unit dead — S_EVENT_DEAD → onUnitDead → killJTAC already handles cleanup.
            -- Just stop the loop; do NOT call killJTAC (would destroy the whole composite group).
            return nil
        end
    else
        local dcsGroup = Group.getByName(groupName)
        if not dcsGroup or not dcsGroup:isExist() then
            self:killJTAC(groupName, nil)
            return nil
        end
        local carriedOnly
        jtacUnit, carriedOnly = self:_groupObserver(dcsGroup)
        if not jtacUnit then
            if carriedOnly then
                -- Nothing left to lase from until a vehicle lands: no spot nor claim is left behind.
                if jtac.currentTarget then self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.IN_TRANSIT) end
                return t + searchInterval
            end
            -- Unit gone but group still reported alive — treat as dead
            self:killJTAC(groupName, nil)
            return nil
        end
    end

    -- ── Manual target selection (F10 > JTAC > <name> > Target Selection) ──
    -- A selected unit that is gone for good puts the JTAC back in automatic mode. One that is alive but
    -- out of sight is waited for (the JTAC works on another target meanwhile, as in v1); as soon as
    -- it is seen again the JTAC switches to it.
    local candidates
    if type(jtac.selectedTarget) == "string" then
        local selectedUnit = Unit.getByName(jtac.selectedTarget)
        if not selectedUnit or not selectedUnit:isExist() or selectedUnit:getLife() <= 1 then
            jtac.selectedTarget = 1
        elseif jtac.currentTarget and jtac.currentTarget.unitName ~= jtac.selectedTarget then
            candidates = CTLDJTACDetector.findAllVisibleEnemies(
                jtacUnit, jtac.lockMode, ctld.gs("JTAC_maxDistance"))
            for _, candidate in ipairs(candidates) do
                if candidate.unitName == jtac.selectedTarget then
                    self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.TARGET_SELECTION)
                    break
                end
            end
        end
    end

    -- ── Check existing target ──────────────────────────────────
    if jtac.currentTarget then
        local targetUnit = Unit.getByName(jtac.currentTarget.unitName)

        -- The unit the spot comes from has left the group (packed, loaded, destroyed): the next one takes over.
        if jtac.laseSourceName and jtac.laseSourceName ~= jtacUnit:getName() then
            self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.UNIT_REPLACED)
            -- Fall through to search below
        -- Target destroyed?
        elseif not targetUnit or not targetUnit:isExist() or targetUnit:getLife() <= 1 then
            self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.TARGET_DESTROYED)
            -- Fall through to search below
        else
            -- LOS still valid?
            local jtacPos   = jtacUnit:getPoint()
            local targetPos = targetUnit:getPoint()
            local offsetA   = { x = jtacPos.x,   y = jtacPos.y   + 2, z = jtacPos.z   }
            local offsetB   = { x = targetPos.x, y = targetPos.y + 2, z = targetPos.z }

            if not CTLDJTACDetector.checkLOS(offsetA, offsetB)
                or not CTLDJTACDetector.isGroundTarget(targetUnit)
                or not CTLDJTACDetector.inRange(jtacPos, targetPos, ctld.gs("JTAC_maxDistance")) then
                self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.TARGET_LOST)
                -- Fall through to search below
            else
                -- Target still valid — update spot position
                local correctedPos = targetPos
                if jtac.laseSpotCorrections then
                    local vel  = targetUnit:getVelocity()
                    local wind = atmosphere.getWind(targetPos)
                    correctedPos = CTLDJTACDetector.calculateCorrectedSpot(targetPos, vel, wind)
                end
                jtac:updateLaseSpot(correctedPos)

                self:_publishEvent("OnJTACTargetLased", {
                    jtac   = { groupName = groupName, unitName = jtacUnit:getName(), coalition = jtac.coalitionId },
                    target = { unitName = jtac.currentTarget.unitName, position = correctedPos },
                    laserCode = jtac.laserCode,
                    timestamp = timer.getAbsTime(),
                })
                return t + laseInterval
            end
        end
    end

    -- ── Search for new target (with deconfliction) ────────────
    -- findAllVisibleEnemies returns candidates sorted by priority then distance.
    -- With deconfliction enabled, iterate until a non-claimed target is found.
    -- jtacKey identifies this JTAC's slot in _claimedTargets.
    local jtacKey    = jtac.unitName or groupName
    candidates = candidates or CTLDJTACDetector.findAllVisibleEnemies(
        jtacUnit, jtac.lockMode, ctld.gs("JTAC_maxDistance"))
    local found = nil

    -- The target the players selected comes first, claimed by another JTAC or not.
    if type(jtac.selectedTarget) == "string" then
        for _, candidate in ipairs(candidates) do
            if candidate.unitName == jtac.selectedTarget then
                found = candidate
                break
            end
        end
    end

    if not found then
        if ctld.gs("JTAC_targetDeconfliction") ~= false then
            for _, candidate in ipairs(candidates) do
                if not self._claimedTargets[candidate.unitName] then
                    found = candidate
                    break
                end
            end
        else
            found = candidates[1]
        end
    end

    if not found then
        self:_resumeMovement(jtac)
        return t + searchInterval
    end

    -- Claim the target before creating DCS spots — prevents a concurrent JTAC loop
    -- from selecting the same target in the same scheduler tick.
    self:_claimTarget(jtacKey, found.unitName)

    -- Stop ground unit movement while lasing.
    -- Use jtacUnit:getGroup() — works for both unit-keyed (infantry) and group-keyed (vehicle/drone)
    -- paths, because dcsGroup is scoped to the else-block above and not accessible here.
    if not jtac.isFlying then
        local stopGroup = jtacUnit:getGroup()
        if stopGroup then
            trigger.action.groupStopMoving(stopGroup)
            jtac.haltedGroup = stopGroup:getName()
        end
    end

    -- Compute lase position (with correction if enabled)
    local lasePos = found.position
    if jtac.laseSpotCorrections then
        local vel  = found.dcsUnit:getVelocity()
        local wind = atmosphere.getWind(found.position)
        lasePos = CTLDJTACDetector.calculateCorrectedSpot(found.position, vel, wind)
    end

    -- Create DCS Spot objects
    -- API: Spot.createLaser, Spot.createInfraRed — verified CTLD_jtac.lua source
    local spotOffset = { x = 0, y = 2, z = 0 }
    local laserSpot  = Spot.createLaser(jtacUnit, spotOffset, lasePos, jtac.laserCode)
    local irSpot     = Spot.createInfraRed(jtacUnit, spotOffset, lasePos)
    self:_logLaseStart(groupName, jtac, jtacUnit:getPoint(), found, lasePos, laserSpot)

    jtac:startLase(found, laserSpot, irSpot)
    jtac.laseSourceName = jtacUnit:getName()

    -- Auto-smoke on target
    if jtac.smokeEnabled then
        trigger.action.smoke(lasePos, jtac.smokeColor)
    end

    -- Build and send player notification
    local wasSelected = (jtac.selectedTarget == found.unitName)
    local msg = CTLDJTACMessage.build({
        event       = "new_target",
        jtacName    = groupName,
        targetType  = found.unitType,
        laserCode   = jtac.laserCode,
        positionStr = ctld.utils.getPositionString(found.dcsUnit),
        wasSelected = wasSelected,
        standby     = jtac.standbyMode,
    })
    ctld.utils.notifyCoalition(msg.full, 10, jtac.coalitionId, jtac.radio, msg.short)
    -- the list of targets in the F10 menu follows what the JTAC sees
    self:_rebuildJTACCommandBranch(groupName, true)

    self:_publishEvent("OnJTACLaseStart", {
        jtac = {
            groupName = groupName,
            unitName  = jtacUnit:getName(),
            position  = jtacUnit:getPoint(),
            coalition = jtac.coalitionId,
        },
        target = {
            unitName            = found.unitName,
            unitId              = found.unitId,
            unitType            = found.unitType,
            coalition           = found.dcsUnit:getCoalition(),
            position            = found.position,
            priority            = found.priority,
            selectionMethod     = wasSelected and "manual" or "auto_nearest",
            wasManuallySelected = wasSelected,
        },
        laserCode   = jtac.laserCode,
        lockMode    = jtac.lockMode,
        distance    = found.distance,
        lineOfSight = true,
        radio       = jtac.radio,
        message     = msg,
        timestamp   = timer.getAbsTime(),
    })

    return t + laseInterval
end

--- Shared orbit loop for all flying JTACs. Runs every 3 seconds.
-- Handles: orbit start, orbit update (every 60s), orbit stop + backToRoute.
-- API: Unit:getController():popTask(), Group:getController():pushTask()
--      verified CTLD_jtac.lua source (ctld.StartOrbitGroup / backToRoute)
-- @param t number  timer.getTime()
-- @return number or nil
function CTLDJTACManager:_orbitLoop(t)
    if ctld.gs("enableAutoOrbitingFlyingJtacOnTarget") == false then
        return t + 3  -- autoOrbit disabled
    end
    local hasFlying = false
    for groupName, jtac in pairs(self.jtacs) do
        if jtac.isFlying and jtac.state ~= CTLDJTAC.STATE.DEAD then
            self:_updateOrbit(groupName, jtac, t)
            hasFlying = true
        end
    end
    if not hasFlying then
        self._orbitScheduleId = nil
        return nil
    end
    return t + 3
end

--- Update orbit state for one flying JTAC.
-- Legacy pattern (pushTask/popTask):
--   • spawn → setTask(Mission loop) — initial circular route with SwitchWaypoint
--   • target acquired → pushTask(Orbit/Circle) — stacks on top of route
--   • target lost     → popTask()              — DCS restores the Mission route underneath
-- jtac.onTargetOrbit tracks which mode is active.
function CTLDJTACManager:_updateOrbit(groupName, jtac, t)
    local hasCurrent    = jtac.currentTarget ~= nil
    local inOrbit       = jtac.state == CTLDJTAC.STATE.ORBITING
    local onTargetOrbit = jtac.onTargetOrbit == true

    local dcsGroup = Group.getByName(groupName)
    if not dcsGroup then return end
    local jtacUnit = dcsGroup:getUnits()[1]
    if not jtacUnit then return end

    -- onTargetOrbit (not inOrbit/state) is the discriminator for all branches:
    --   false = drone on initial waypoint loop (or just spawned)
    --   true  = drone has a Circle pushTask on top of its initial Mission route

    if hasCurrent and not onTargetOrbit then
        -- Target acquired (or re-acquired after recovery) — pushTask Circle on initial route
        local targetUnit = Unit.getByName(jtac.currentTarget.unitName)
        if not targetUnit or not targetUnit:isExist() then return end

        local rOnLase = ctld.gs("JTAC_droneRadiusOnLase")
        self:_setOrbitTask(dcsGroup, jtacUnit, targetUnit:getPoint(), rOnLase)
        jtac.onTargetOrbit = true
        jtac:startOrbit(t)

        self:_publishEvent("OnJTACOrbitStart", {
            jtac      = { groupName = groupName, coalition = jtac.coalitionId },
            target    = { unitName = jtac.currentTarget.unitName, position = jtac.currentTarget.position },
            timestamp = timer.getAbsTime(),
        })

    elseif hasCurrent and onTargetOrbit then
        -- Already on target orbit — update centre every 60s if target moved
        if jtac.orbitStartTime and (t - jtac.orbitStartTime) >= 60 then
            local targetUnit = Unit.getByName(jtac.currentTarget.unitName)
            if targetUnit and targetUnit:isExist() then
                local rOnLase = ctld.gs("JTAC_droneRadiusOnLase")
                self:_setOrbitTask(dcsGroup, jtacUnit, targetUnit:getPoint(), rOnLase)
                jtac.orbitStartTime = t
            end
        end

    elseif not hasCurrent and onTargetOrbit then
        -- Target lost/destroyed:
        --   1. popTask on group controller → removes the pushed Circle orbit
        --   2. setTask(Mission) on group controller → replays stored initial route
        -- Both operate on group controller (same level as pushTask in _setOrbitTask).
        dcsGroup:getController():popTask()
        if jtac.initialRoute then
            dcsGroup:getController():setTask({
                id     = "Mission",
                params = { route = { points = jtac.initialRoute } },
            })
            ctld.utils.log("INFO", "[JTAC] _updateOrbit: target lost, route restored for %s", groupName)
        end
        jtac.onTargetOrbit = false
        jtac:stopOrbit()   -- back to IDLE: ORBITING is reserved for "following a lased target"

    elseif not hasCurrent and not inOrbit and not jtac.initialRouteAssigned then
        -- Just spawned, initialPosition captured — assign initial looping route (once only)
        if jtac.initialPosition then
            local rNoLase = ctld.gs("JTAC_droneRadiusNoLase")
            self:_setOrbitRoute(dcsGroup, groupName, jtac.initialPosition, rNoLase)
            jtac.initialRouteAssigned = true
            jtac.onTargetOrbit        = false
            -- state stays IDLE: drone is "on route", not orbiting a target
        end
    end
end

--- Build and assign a looping circular Mission route as initial orbit.
-- Uses SwitchWaypoint on last WP to loop back to WP 1 (same as legacy editor route).
-- @param dcsGroup    DCS Group
-- @param groupName   string
-- @param center      vec3 or vec2  orbit center (= initialPosition)
-- @param radius      number meters (informational — DCS turn physics control effective radius)
local ORBIT_ROUTE_PTS = 8   -- 8 waypoints = 45° segments, reasonable turn radius
function CTLDJTACManager:_setOrbitRoute(dcsGroup, groupName, center, radius)
    local speedKmh = ctld.gs("JTAC_droneSpeed")
    local altiAGL  = ctld.gs("JTAC_droneAltitude")
    local vec2     = ctld.utils.makeVec2FromVec3OrVec2("_setOrbitRoute", center)
    local cx, cz   = vec2.x, vec2.y
    local terrainH = land.getHeight({ x = cx, y = cz })
    local altASL   = terrainH + altiAGL
    local speedMs  = speedKmh / 3.6
    local n        = ORBIT_ROUTE_PTS

    -- Find nearest WP to drone current position → start there
    local u = dcsGroup:getUnits()[1]
    local nearestIdx = 1
    if u then
        local upos = u:getPoint()
        local minD = math.huge
        for i = 1, n do
            local angle = 2 * math.pi * (i - 1) / n
            local dx = (cx + radius * math.cos(angle)) - upos.x
            local dz = (cz + radius * math.sin(angle)) - upos.z
            local d  = dx*dx + dz*dz
            if d < minD then minD = d; nearestIdx = i end
        end
    end

    -- Build n WPs with empty tasks, then rotate so nearest WP is first.
    -- SwitchWaypoint is placed on rotated[n] AFTER rotation so it always lands
    -- on the physically-last WP regardless of nearestIdx.
    local pts = {}
    for i = 1, n do
        local angle = 2 * math.pi * (i - 1) / n
        pts[i] = {
            x            = cx + radius * math.cos(angle),
            y            = cz + radius * math.sin(angle),
            alt          = altASL,
            alt_type     = "BARO",
            speed        = speedMs,
            speed_locked = true,
            type         = "Turning Point",
            action       = "Turning Point",
            ETA          = 0,
            ETA_locked   = false,
            task         = { id = "ComboTask", params = { tasks = {} } },
        }
    end

    -- Rotate so nearest WP is first → drone heads straight to it
    local rotated = {}
    for i = 1, n do
        rotated[i] = pts[((nearestIdx + i - 2) % n) + 1]
    end

    -- Attach SwitchWaypoint to the last rotated WP so the full circle loops correctly
    rotated[n].task = {
        id     = "ComboTask",
        params = {
            tasks = {
                [1] = {
                    enabled = true,
                    auto    = false,
                    id      = "WrappedAction",
                    number  = 1,
                    params  = {
                        action = {
                            id     = "SwitchWaypoint",
                            params = { goToWaypointIndex = 1, fromWaypointIndex = n },
                        },
                    },
                },
            },
        },
    }

    -- Store route for explicit replay on target loss (popTask is unreliable)
    local jtac = self.jtacs[groupName]
    if jtac then jtac.initialRoute = rotated end

    dcsGroup:getController():setTask({
        id     = "Mission",
        params = { route = { points = rotated } },
    })
    ctld.utils.log("INFO", "[JTAC] _setOrbitRoute %s center(%.0f,%.0f) r=%d altASL=%.0f start_wp=%d",
        groupName, cx, cz, radius, altASL, nearestIdx)
end

--- Push an Orbit/Circle task on top of the initial Mission route (legacy pushTask pattern).
-- popTask() first removes any previously pushed orbit, then pushTask() adds the new one.
-- The initial Mission route remains in the task stack — popTask() restores it on target loss.
-- @param dcsGroup    DCS Group
-- @param jtacUnit    DCS Unit  (used for popTask on the unit controller)
-- @param center      vec3 or vec2  orbit center (target position)
-- @param _radius     number  unused (DCS Circle radius is speed-controlled)
function CTLDJTACManager:_setOrbitTask(dcsGroup, jtacUnit, center, _radius)
    local orbitPoint = ctld.utils.makeVec2FromVec3OrVec2("_setOrbitTask", center)
    local speedKmh = ctld.gs("JTAC_droneSpeed")
    local altiAGL  = ctld.gs("JTAC_droneAltitude")
    local terrainH = land.getHeight({ x = orbitPoint.x, y = orbitPoint.y })
    local orbit = {
        id     = "Orbit",
        params = {
            pattern  = "Circle",
            point    = orbitPoint,
            altitude = terrainH + altiAGL,
            speed    = speedKmh / 3.6,
        },
    }
    -- Push orbit on GROUP controller so GROUP setTask(Mission) can cleanly replace it.
    -- popTask on UNIT first removes any stale unit-level task before group-level push.
    jtacUnit:getController():popTask()
    dcsGroup:getController():pushTask(orbit)
end

--- Log the code and the radio a JTAC registers with, and whether the code was imposed or drawn from
-- the pool: a "no spot on my code" report is settled from the log (FEAT-JTAC-LOG-REAL-LASER-CODE).
-- @param jtacKey string  registry key of the JTAC
-- @param jtac    CTLDJTAC
function CTLDJTACManager:_logRegistered(jtacKey, jtac)
    local radio = jtac.radio or {}
    ctld.utils.log("INFO", "[JTAC] register: '%s', code %d (%s), radio %s %s", jtacKey, jtac.laserCode,
        jtac.codeImposed and "imposed" or "pool", tostring(radio.freq), string.upper(radio.mod or "FM"))
end

--- Log a lase as DCS got it: the code the spot carries, the target, the slant range from the JTAC,
-- the JTAC's altitude, and whether Spot.createLaser returned a spot (FEAT-JTAC-LOG-REAL-LASER-CODE).
-- @param jtacKey   string  registry key of the JTAC
-- @param jtac      CTLDJTAC
-- @param jtacPos   table   JTAC unit position (Vec3)
-- @param target    table   candidate from findAllVisibleEnemies
-- @param lasePos   table   point the spot was created on (Vec3)
-- @param laserSpot DCS Spot or nil
function CTLDJTACManager:_logLaseStart(jtacKey, jtac, jtacPos, target, lasePos, laserSpot)
    local dx, dy, dz = lasePos.x - jtacPos.x, lasePos.y - jtacPos.y, lasePos.z - jtacPos.z
    ctld.utils.log("INFO", "[JTAC] lase: '%s', code %d on '%s' (%s), range %d m, JTAC at %d m, %s",
        jtacKey, jtac.laserCode, target.unitName, tostring(target.unitType),
        math.floor(math.sqrt(dx * dx + dy * dy + dz * dz) + 0.5), math.floor(jtacPos.y + 0.5),
        laserSpot and "spot created" or "NO spot")
end

--- Record that jtacKey is actively lasing enemyUnitName.
-- Prevents other JTACs from selecting the same target.
-- @param jtacKey      string  unitName (infantry) or groupName (vehicle/drone)
-- @param enemyUnitName string  DCS unit name of the lased target
function CTLDJTACManager:_claimTarget(jtacKey, enemyUnitName)
    -- A target chosen in the menu is lased without taking the claim of the JTAC already on it.
    if self._claimedTargets[enemyUnitName] then return end
    self._claimedTargets[enemyUnitName] = jtacKey
    ctld.utils.log("INFO", "[JTAC] claim: '%s' → '%s'", jtacKey, enemyUnitName)
end

--- Release the claim jtacKey holds on a target (called when its lasing stops for any reason).
-- Another JTAC still lasing that target takes the claim over.
-- @param enemyUnitName string
-- @param jtacKey string
function CTLDJTACManager:_releaseTarget(enemyUnitName, jtacKey)
    if self._claimedTargets[enemyUnitName] ~= jtacKey then return end
    ctld.utils.log("INFO", "[JTAC] release claim on '%s' (was: '%s')", enemyUnitName, tostring(jtacKey))
    self._claimedTargets[enemyUnitName] = nil
    for groupName, other in pairs(self.jtacs) do
        local key = other.unitName or groupName
        if key ~= jtacKey and other.currentTarget and other.currentTarget.unitName == enemyUnitName then
            self:_claimTarget(key, enemyUnitName)
            return
        end
    end
end

--- Release all target claims owned by jtacKey (called on deregister/cleanup).
-- Collects keys first to avoid mutating the table during iteration (Lua 5.1).
-- @param jtacKey string
function CTLDJTACManager:_releaseAllTargetsFor(jtacKey)
    local toRemove = {}
    for enemyUnitName, owner in pairs(self._claimedTargets) do
        if owner == jtacKey then
            toRemove[#toRemove + 1] = enemyUnitName
        end
    end
    for _, enemyUnitName in ipairs(toRemove) do
        self:_releaseTarget(enemyUnitName, jtacKey)
    end
    if #toRemove > 0 then
        ctld.utils.log("INFO", "[JTAC] _releaseAllTargetsFor '%s': %d claim(s) released", jtacKey, #toRemove)
    end
end

--- Stop lasing and publish OnJTACLaseStop event.
-- @param jtac   CTLDJTAC
-- @param reason string
function CTLDJTACManager:_stopLaseAndPublish(jtac, reason)
    local prevTarget = jtac.currentTarget
    -- Release target claim before stopLase() nils currentTarget
    if prevTarget then
        self:_releaseTarget(prevTarget.unitName, jtac.unitName or jtac.groupName)
    end
    jtac:stopLase(reason)

    -- Notify player on target events (not on internal transitions like standby/transit)
    if reason == CTLDJTAC.STOP_REASON.TARGET_LOST or reason == CTLDJTAC.STOP_REASON.TARGET_DESTROYED then
        local msg = CTLDJTACMessage.build({
            event       = reason,
            jtacName    = jtac.groupName,
            targetType  = prevTarget and prevTarget.unitType or nil,
            wasSelected = prevTarget ~= nil and (prevTarget.unitName == jtac.selectedTarget),
        })
        ctld.utils.notifyCoalition(msg.full, 10, jtac.coalitionId, jtac.radio, msg.short)
        self:_rebuildJTACCommandBranch(jtac.groupName, true)
    end

    self:_publishEvent("OnJTACLaseStop", {
        jtac = {
            groupName = jtac.groupName,
            coalition = jtac.coalitionId,
            laserCode = jtac.laserCode,
        },
        target = prevTarget and {
            unitName          = prevTarget.unitName,
            unitType          = prevTarget.unitType,
            lastKnownPosition = prevTarget.position,
        } or nil,
        reason    = reason,
        timestamp = timer.getAbsTime(),
    })
end

--- Attempt to consume one JTAC slot for a coalition.
-- The quota is definitive (legacy behaviour): slots are never refilled when a JTAC dies.
-- Does NOT apply to MM JTACs (registerMMJTAC) or infantry JTAC soldiers.
-- @param coalitionId number  coalition.side.RED (1) or BLUE (2)
-- @return boolean, string|nil   true on success; false + i18n message when limit reached
function CTLDJTACManager:_consumeJTACSlot(coalitionId)
    local key   = (coalitionId == coalition.side.RED) and "JTAC_LIMIT_RED" or "JTAC_LIMIT_BLUE"
    local limit = ctld.gs(key) or 10
    local used  = self._jtacSlotsUsed[coalitionId] or 0
    if used >= limit then
        return false, ctld.tr("JTAC limit reached for your coalition.")
    end
    self._jtacSlotsUsed[coalitionId] = used + 1
    return true
end

--- Give back a slot taken for a spawn DCS refused.
function CTLDJTACManager:_releaseJTACSlot(coalitionId)
    self._jtacSlotsUsed[coalitionId] = math.max((self._jtacSlotsUsed[coalitionId] or 0) - 1, 0)
end

--- Fill the laser pool with the codes of [jtacLaserCodeMin, jtacLaserCodeMax] a DCS laser accepts.
-- Called at init and cleanup.
-- A code with a 0 or a 9 is left out: the digits after the first run 1-8 (legacy ctld.generateLaserCode,
-- which also left out 8 to be safe). To verify in game: is 1199 refused?
function CTLDJTACManager:_initLaserPool()
    self._laserPool = {}
    for code = ctld.gs("jtacLaserCodeMin"), ctld.gs("jtacLaserCodeMax") do
        if not tostring(code):find("[09]") then
            self._laserPool[#self._laserPool + 1] = code
        end
    end
end

--- Resolve the laser code of a JTAC being registered.
-- An imposed code leaves the pool for good; a JTAC holding it automatically is re-coded; another
-- JTAC holding it imposed keeps it (the caller's explicit choice), with a WARN.
-- @param jtacKey string       registry key of the JTAC being registered
-- @param imposed number|nil   code imposed by the caller (nil = draw from the pool)
-- @return number|nil code, boolean imposed  (nil code = pool exhausted)
function CTLDJTACManager:_resolveLaserCode(jtacKey, imposed)
    if not imposed then
        return self:_assignLaserCode(), false
    end
    for i = #self._laserPool, 1, -1 do
        if self._laserPool[i] == imposed then table.remove(self._laserPool, i) end
    end
    for key, other in pairs(self.jtacs) do
        if key ~= jtacKey and other.laserCode == imposed then
            if other.codeImposed then
                ctld.utils.log("WARN", "CTLDJTACManager — laser code %d imposed on both '%s' and '%s'",
                    imposed, key, jtacKey)
            elseif other.state ~= CTLDJTAC.STATE.DEAD then
                self:_recodeJTAC(other)
            end
        end
    end
    return imposed, true
end

--- Give a JTAC holding an automatic code a new one from the pool, its code having been imposed on
-- another JTAC. The old code is not returned (it is now imposed). A lasing JTAC stops, and lases
-- again with the new code on its next loop. The change is announced on the radio the coalition
-- was listening to.
-- @param jtac CTLDJTAC
function CTLDJTACManager:_recodeJTAC(jtac)
    local newCode = self:_assignLaserCode()
    if not newCode then
        ctld.logError("CTLDJTACManager:_recodeJTAC — laser code pool exhausted, '"
            .. tostring(jtac.groupName) .. "' keeps code " .. tostring(jtac.laserCode))
        return
    end
    -- Stop first, so OnJTACLaseStop carries the code the spot was lased on
    if jtac.currentTarget then
        self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.CODE_CHANGED)
    end
    local oldCode, oldRadio = jtac.laserCode, jtac.radio
    jtac.laserCode = newCode
    if not jtac.radioSupplied then
        jtac.radio = CTLDJTACDetector.calculateFMRadio(jtac.groupName, newCode)
    end
    local msg = CTLDJTACMessage.build({
        event     = "code_changed",
        jtacName  = jtac.groupName,
        laserCode = newCode,
        radio     = jtac.radio,
    })
    ctld.utils.notifyCoalition(msg.full, 10, jtac.coalitionId, oldRadio, msg.short)
    ctld.utils.log("INFO", "CTLDJTACManager:_recodeJTAC — '%s' re-coded %d -> %d",
        jtac.groupName, oldCode, newCode)
end

--- Assign next laser code from the pool. O(1) — removes from tail.
-- @return number or nil  (nil = pool exhausted)
function CTLDJTACManager:_assignLaserCode()
    return table.remove(self._laserPool)
end

--- Return a laser code to the pool.
-- @param code number
function CTLDJTACManager:_freeLaserCode(code)
    if code then
        self._laserPool[#self._laserPool + 1] = code
    end
end

--- Publish an event via EventDispatcher.
function CTLDJTACManager:_publishEvent(eventName, payload)
    EventDispatcher.getInstance():publish(eventName, payload)
end

--- Register a pre-placed MM JTAC group (reuses spawnJTAC logic).
-- Called by CTLDCoreManager:_initMMJTACs() for active groups,
-- and by onBirth() for late-activation groups.
-- @param group Group  DCS group object (must be active and exist)
-- @return CTLDJTAC or nil
function CTLDJTACManager:registerMMJTAC(group)
    return self:spawnJTAC(group:getName(), nil, "mission_maker")
end

--- Mark a JTAC group as pending late activation.
-- @param groupName string
function CTLDJTACManager:markPendingJTAC(groupName)
    self._pendingJTACs[groupName] = true
end

--- Return true if groupName is marked as pending.
-- @param groupName string
-- @return boolean
function CTLDJTACManager:_isPendingJTAC(groupName)
    return self._pendingJTACs[groupName] == true
end

--- Clear the pending flag for groupName.
-- @param groupName string
function CTLDJTACManager:_clearPendingJTAC(groupName)
    self._pendingJTACs[groupName] = nil
end

--- S_EVENT_BIRTH handler: activate pending late-activation JTAC groups.
-- Registered in CTLDDCSEventBridge by CTLDCoreManager.
function CTLDJTACManager:onBirth(event)
    local unit = event.initiator
    if not unit then return end
    local group = (unit.getGroup and unit:getGroup()) or nil
    if not group then return end
    local groupName = group:getName()
    if self:_isPendingJTAC(groupName) then
        self:registerMMJTAC(group)
        self:_clearPendingJTAC(groupName)
    end
end

-- ============================================================
-- F10 Menu section
-- ============================================================

--- Rebuild the "Request JTAC Equipment" dynamic submenu for playerObj.
-- Shows available types when landed in a logistics zone; placeholder otherwise.
-- Called from buildMenuSection and on landing/takeoff/FOB events.
-- @param playerObj CTLDPlayer
function CTLDJTACManager:refreshJtacEquipmentSection(playerObj)
    if ctld.gs("JTAC_dropEnabled") == false then return end
    if not playerObj.isTransport then return end

    -- Derive available JTAC types from spawnableCrates descriptors (isJTAC=true)
    -- rather than a separate JTAC_unitTypeNames list — single source of truth.
    local descs = CTLDCrateManager.getInstance():getJTACDescriptors(playerObj.coalition)
    if #descs == 0 then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root    = CTLDPlayerManager.menuRoot(playerObj)
    local jtacSub = ctld.tr("JTAC")
    local reqSub  = ctld.tr("Request JTAC Equipment")
    menu:clearBranch({ root, jtacSub, reqSub })

    local transport = Unit.getByName(playerObj.unitName)
    if not (transport and transport:isExist()) or ctld.utils.inAir(transport) then
        menu:addCommand({ root, jtacSub, reqSub },
            ctld.tr("Land near logistics to request equipment"), function() end, {})
        menu:refresh()
        return
    end

    local zm   = CTLDZoneManager.getInstance()
    local zone = zm:getLogisticZoneAtPoint(transport:getPoint(), playerObj.coalition)
    if not zone then
        menu:addCommand({ root, jtacSub, reqSub },
            ctld.tr("No logistics in range"), function() end, {})
        menu:refresh()
        return
    end

    for _, desc in ipairs(descs) do
        menu:addCommand({ root, jtacSub, reqSub }, desc.desc,
            function(arg)
                local t = Unit.getByName(arg.unitName)
                if not (t and t:isExist()) then return end
                local z = CTLDZoneManager.getInstance()
                    :getLogisticZoneAtPoint(t:getPoint(), arg.coalition)
                if not z then
                    trigger.action.outTextForGroup(arg.groupId,
                        ctld.tr("You are not close enough to friendly logistics."), 10)
                    return
                end
                local result = CTLDVehicleSpawner.getInstance()
                    :spawnJTACFromDescriptor(arg.desc, t, z)
                if result then
                    trigger.action.outTextForGroup(arg.groupId,
                        ctld.tr("%1 is ready for pickup.", arg.desc.desc), 10)
                end
            end,
            { unitName  = playerObj.unitName,
              groupId   = playerObj.groupId,
              coalition = playerObj.coalition,
              desc      = desc })
    end
    menu:refresh()
end

--- Build the "JTAC" F10 submenu for a player.
--- Toggle standby mode for a JTAC.
-- standbyMode=false → true : stop lasing (STANDBY_MODE reason), announce deactivated.
-- standbyMode=true  → false: the running loop resumes lasing, announce activated.
-- Rebuilds the per-JTAC command branch for all coalition players.
-- @param groupName string
-- @param groupId   number  player group id for confirmation message
function CTLDJTACManager:toggleStandby(groupName, groupId)
    local jtac = self.jtacs[groupName]
    if not jtac then
        trigger.action.outTextForGroup(groupId, ctld.tr("JTAC not found."), 8)
        return
    end
    if jtac.standbyMode then
        jtac.standbyMode = false   -- its loop is running: it takes a target at its next turn
        trigger.action.outTextForGroup(groupId,
            ctld.tr("Lasing activated: %1", groupName), 8)
    else
        jtac.standbyMode = true
        if jtac.currentTarget then
            self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.STANDBY_MODE)
        end
        trigger.action.outTextForGroup(groupId,
            ctld.tr("Lasing deactivated (standby): %1", groupName), 8)
    end
    self:_rebuildJTACCommandBranch(groupName)
end

--- Toggle spot corrections for a JTAC.
-- @param groupName string
-- @param groupId   number  player group id for confirmation message
function CTLDJTACManager:toggleSpotCorrections(groupName, groupId)
    local jtac = self.jtacs[groupName]
    if not jtac then
        trigger.action.outTextForGroup(groupId, ctld.tr("JTAC not found."), 8)
        return
    end
    jtac.laseSpotCorrections = not jtac.laseSpotCorrections
    local msg = jtac.laseSpotCorrections
        and ctld.tr("Spot corrections activated: %1", groupName)
        or  ctld.tr("Spot corrections deactivated: %1", groupName)
    trigger.action.outTextForGroup(groupId, msg, 8)
    self:_rebuildJTACCommandBranch(groupName)
end

--- Rebuild the per-JTAC command submenu for all coalition players of this JTAC.
-- Called after toggleStandby / toggleSpotCorrections to update dynamic labels.
-- @param jtacGroupName string
-- @param refreshTargets boolean  look again at what the JTAC sees instead of using the list of the last few seconds
function CTLDJTACManager:_rebuildJTACCommandBranch(jtacGroupName, refreshTargets, onlyGroupId)
    local jtac = self.jtacs[jtacGroupName]
    if not jtac then return end
    if refreshTargets then jtac._targetTypes = nil end
    local mm      = ctld.MenuManager:getInstance()
    local jtacSub = ctld.tr("JTAC")
    for _, playerObj in pairs(CTLDPlayerManager.getInstance()._players) do
        if playerObj.coalition == jtac.coalitionId and (not onlyGroupId or playerObj.groupId == onlyGroupId) then
            local root = CTLDPlayerManager.menuRoot(playerObj)
            local menu = mm:getMenuByGroupId(playerObj.groupId)
            if menu then
                menu:clearBranch({ root, jtacSub, jtacGroupName })
                self:_buildJTACCommandsForGroup(jtacGroupName, jtac, menu, playerObj.groupId, root)
                menu:refresh()
            end
        end
    end
end

--- Build (or rebuild) the commands inside a per-JTAC submenu.
-- Labels for Toggle Lasing and Spot Corrections are dynamic (state-dependent).
-- @param groupName    string
-- @param jtac         CTLDJTAC
-- @param menu         ctld.Menu
-- @param playerGroupId number
function CTLDJTACManager:_buildJTACCommandsForGroup(groupName, jtac, menu, playerGroupId, root)
    root = root or ctld.tr("CTLD")
    local jtacSub = ctld.tr("JTAC")

    if ctld.gs("JTAC_allowStandbyMode") then
        local label = jtac.standbyMode
            and ctld.tr("Lasing [activate]")
            or  ctld.tr("Lasing [deactivate]")
        menu:addCommand({ root, jtacSub, groupName }, label,
            function(arg)
                CTLDJTACManager.getInstance():toggleStandby(arg.groupName, arg.groupId)
            end,
            { groupName = groupName, groupId = playerGroupId })
    end

    if ctld.gs("JTAC_laseSpotCorrections") ~= nil then
        local label = jtac.laseSpotCorrections
            and ctld.tr("Spot Corrections [deactivate]")
            or  ctld.tr("Spot Corrections [activate]")
        menu:addCommand({ root, jtacSub, groupName }, label,
            function(arg)
                CTLDJTACManager.getInstance():toggleSpotCorrections(arg.groupName, arg.groupId)
            end,
            { groupName = groupName, groupId = playerGroupId })
    end

    if ctld.gs("JTAC_allowSmokeRequest") then
        menu:addCommand({ root, jtacSub, groupName }, ctld.tr("Request Smoke on Target"),
            function(arg)
                CTLDJTACManager.getInstance():requestSmoke(arg.groupName)
            end,
            { groupName = groupName })
    end

    if ctld.gs("JTAC_allow9Line") then
        menu:addCommand({ root, jtacSub, groupName }, ctld.tr("Request 9-Line"),
            function(arg)
                CTLDJTACManager.getInstance():request9Line(arg.groupName, arg.groupId)
            end,
            { groupName = groupName, groupId = playerGroupId })
    end

    self:_buildTargetSelection(groupName, jtac, menu, playerGroupId, root)
end

--- The 9-line sheet of a JTAC: shown to the requesting group only, read on the JTAC's radio (no coordinates).
-- @param groupName string
-- @param groupId   number  player group id that asked
function CTLDJTACManager:request9Line(groupName, groupId)
    local jtac = self.jtacs[groupName]
    if not jtac then
        trigger.action.outTextForGroup(groupId, ctld.tr("JTAC not found."), 8)
        return
    end
    if jtac.state == CTLDJTAC.STATE.DEAD then
        trigger.action.outTextForGroup(groupId, ctld.tr("%1 is down.", groupName), 8)
        return
    end
    local target, posStr = jtac.currentTarget, nil
    if target then
        local unit = Unit.getByName(target.unitName)
        if unit and unit:isExist() then posStr = ctld.utils.getPositionString(unit) end
    end
    local msg = CTLDJTACMessage.build({
        event       = "nine_line",
        jtacName    = groupName,
        targetType  = target and target.unitType or nil,
        laserCode   = jtac.laserCode,
        positionStr = posStr,
        wasSelected = target ~= nil and jtac.selectedTarget == target.unitName,
        standby     = jtac.standbyMode,
        radio       = jtac.radio or nil,
    })
    trigger.action.outTextForGroup(groupId, msg.full, 20)
    ctld.utils.speakCoalition(msg.short, jtac.coalitionId, jtac.radio)
end

--- The enemy types a JTAC sees, with their count and the first unit of each (it is the one a click selects).
-- Computed from what the JTAC sees now; the result is kept a few seconds so that rebuilding the menu of every
-- player does not search the world once per player.
-- @param jtac CTLDJTAC
-- @return table  array of { typeName, count, unitName }, in the order the JTAC would take them
function CTLDJTACManager:_listTargetTypes(jtac)
    local now = timer.getTime()
    if jtac._targetTypes and now - jtac._targetTypes.time < 5 then
        return jtac._targetTypes.list
    end
    local list = {}
    local jtacUnit
    if jtac.unitName then
        jtacUnit = Unit.getByName(jtac.unitName)
    else
        local g = Group.getByName(jtac.groupName)
        jtacUnit = g and (self:_groupObserver(g))
    end
    if jtacUnit and jtacUnit:isExist() then
        local byType = {}
        local candidates = CTLDJTACDetector.findAllVisibleEnemies(
            jtacUnit, jtac.lockMode, ctld.gs("JTAC_maxDistance"))
        for _, candidate in ipairs(candidates) do
            local entry = byType[candidate.unitType]
            if entry then
                entry.count = entry.count + 1
            else
                entry = { typeName = candidate.unitType, count = 1, unitName = candidate.unitName }
                byType[candidate.unitType] = entry
                list[#list + 1] = entry
            end
        end
    end
    jtac._targetTypes = { time = now, list = list }
    return list
end

--- The "Target Selection" submenu of one JTAC: back to automatic, refresh, and one entry per visible enemy type.
-- @param groupName     string
-- @param jtac          CTLDJTAC
-- @param menu          ctld.Menu
-- @param playerGroupId number
function CTLDJTACManager:_buildTargetSelection(groupName, jtac, menu, playerGroupId, root)
    root = root or ctld.tr("CTLD")
    local jtacSub = ctld.tr("JTAC")
    local selSub  = ctld.tr("Target Selection")
    local path    = { root, jtacSub, groupName, selSub }

    menu:addSubMenu({ root, jtacSub, groupName }, selSub)
    menu:addCommand(path, ctld.tr("Reset TGT Selection"),
        function(arg)
            CTLDJTACManager.getInstance():setSelectedTarget(arg.groupName, nil, arg.groupId)
        end,
        { groupName = groupName, groupId = playerGroupId })
    menu:addCommand(path, ctld.tr("Refresh Target List"),
        function(arg)
            -- Only the menu of the pilots who asked.
            CTLDJTACManager.getInstance():_rebuildJTACCommandBranch(arg.groupName, true, arg.groupId)
        end,
        { groupName = groupName, groupId = playerGroupId })
    -- The label and the order are stable (an entry is keyed by them, ADR 0027): the type alone, in the order the
    -- types first appeared. The unit aimed at is read again at each refresh.
    local rank = jtac._typeRank or { n = 0 }
    jtac._typeRank = rank
    local entries = {}
    for _, entry in ipairs(self:_listTargetTypes(jtac)) do
        if not rank[entry.typeName] then
            rank.n = rank.n + 1
            rank[entry.typeName] = rank.n
        end
        entries[#entries + 1] = entry
    end
    table.sort(entries, function(x, y) return rank[x.typeName] < rank[y.typeName] end)
    for _, entry in ipairs(entries) do
        menu:addCommand(path, entry.typeName,
            function(arg)
                CTLDJTACManager.getInstance():setSelectedTarget(arg.groupName, arg.targetName, arg.groupId)
            end,
            { groupName = groupName, targetName = entry.unitName, groupId = playerGroupId })
    end
end

--- Select the unit a JTAC lases, or (targetName nil) give the choice back to the JTAC.
-- A selected unit is lased as soon as the JTAC sees it, whatever the automatic priorities say.
-- @param groupName  string
-- @param targetName string|nil  DCS unit name of the target; nil = automatic choice
-- @param groupId    number|nil  player group id for the "not found" message
function CTLDJTACManager:setSelectedTarget(groupName, targetName, groupId)
    local jtac = self.jtacs[groupName]
    if not jtac then
        if groupId then trigger.action.outTextForGroup(groupId, ctld.tr("JTAC not found."), 8) end
        return
    end
    local msg
    if targetName == nil then
        jtac.selectedTarget = 1
        msg = ctld.tr("%1, target selection reset.", groupName)
    else
        jtac.selectedTarget = targetName
        local targetUnit = Unit.getByName(targetName)
        msg = ctld.tr("%1, target selected: %2.", groupName,
            targetUnit and targetUnit:getTypeName() or targetName)
    end
    if jtac.currentTarget and jtac.currentTarget.unitName ~= targetName then
        self:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.TARGET_SELECTION)
    end
    ctld.utils.notifyCoalition(msg, 10, jtac.coalitionId, jtac.radio, msg)
    self:_rebuildJTACCommandBranch(groupName, true)
end

-- Requires JTAC_jtacStatusF10 = true (configKey gate).
-- Adds "JTAC Status" command + per-active-JTAC submenus for player coalition.
-- On JTAC state changes (spawn/dead/transit), CTLDPlayerManager:refreshAll()
-- triggers a full wipe+rebuild, keeping this content current.
-- @param playerObj CTLDPlayer
-- @param menu      ctld.Menu
function CTLDJTACManager:buildMenuSection(playerObj, menu)
    local root    = CTLDPlayerManager.menuRoot(playerObj)
    local jtacSub = ctld.tr("JTAC")
    menu:addSubMenu({ root }, jtacSub, { order = 90 })

    -- Request JTAC Equipment: dynamic section rebuilt on landing/takeoff/FOB events.
    -- Populated from spawnableCrates descriptors with isJTAC=true (no separate type list).
    if ctld.gs("JTAC_dropEnabled") ~= false and playerObj.isTransport then
        local descs = CTLDCrateManager.getInstance():getJTACDescriptors(playerObj.coalition)
        if #descs > 0 then
            menu:addSubMenu({ root, jtacSub }, ctld.tr("Request JTAC Equipment"))
            self:refreshJtacEquipmentSection(playerObj)
        end
    end

    menu:addCommand({ root, jtacSub }, ctld.tr("JTAC Status"),
        function(arg)
            local mgr   = CTLDJTACManager.getInstance()
            local lines = {}
            local states = {
                idle = ctld.tr("idle"), lasing = ctld.tr("lasing"),
                orbiting = ctld.tr("orbiting"), in_transit = ctld.tr("in transit"),
            }
            for gname, j in pairs(mgr.jtacs) do
                if j.coalitionId == arg.coalition and j.state ~= CTLDJTAC.STATE.DEAD then
                    local target = j.currentTarget and j.currentTarget.unitName or ctld.tr("no target")
                    local radio = j.radio and j.radio.freq
                        and string.format(" %s %s", j.radio.freq, string.upper(j.radio.mod or "FM")) or ""
                    table.insert(lines, ctld.tr("%1 [%2] → %3 (code %4)%5",
                        gname, states[j.state] or tostring(j.state), target, tostring(j.laserCode or "?"), radio))
                end
            end
            local msg = #lines > 0 and table.concat(lines, "\n") or ctld.tr("No active JTACs.")
            trigger.action.outTextForGroup(arg.groupId, msg, 15)
        end,
        { groupId = playerObj.groupId, coalition = playerObj.coalition })

    -- Per-active-JTAC submenus for this coalition
    for groupName, jtac in pairs(self.jtacs) do
        if jtac.coalitionId == playerObj.coalition and jtac.state ~= CTLDJTAC.STATE.DEAD then
            menu:addSubMenu({ root, jtacSub }, groupName)
            self:_buildJTACCommandsForGroup(groupName, jtac, menu, playerObj.groupId, root)
        end
    end
end

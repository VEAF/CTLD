-- ============================================================
-- CTLD_vehicle.lua
-- CTLDVehicle entity + CTLDVehicleSpawner singleton
--
-- Vehicle lifecycle:
--   WAITING   — spawned on the ground, awaiting pick-up
--   LOADED    — loaded into a transport (virtual: DCS unit destroyed; native: unit kept by DCS and
--               listed on the aircraft's on-board cargo list)
--   FALLING   — released in flight by the DCS native cargo system; the unit stays alive and lands,
--               then the vehicle is WAITING again
--   DELIVERED — unloaded from transport (DCS unit respawned)
--
-- Load methods:
--   "menu_ctld"  — virtual load via CTLD F10 menu: unit destroyed on load,
--                  respawned on unload using the original group / unit names
--   "dcs_native" — the vehicle appears on the DCS on-board cargo list of a player aircraft
--                  (unit:getCargosOnBoard(), ADR 0022)
--
-- Unload methods:
--   "menu_ctld"  — virtual unload: unit respawned near transport
--   "dcs_native" — the vehicle leaves the on-board cargo list while the transport is on the ground
--   "parachute"  — the vehicle leaves the on-board cargo list while the transport is airborne
--
-- Spawn position for spawnVehicleForTransport / unloadVehicle:
--   Uses the transport's own bounding box to compute a collision-free offset
--   (same logic as ctld.getSecureDistanceFromUnit), then places the unit in the
--   front sector (±45 ° of heading) of the transport.
--
-- Group / unit naming:
--   spawnVehicleForTransport assigns  groupName = "CTLD_VEH_<type>_<id>"
--   and                               unitName  = same as groupName
--   These names are preserved in spawnData and reused verbatim on unload so
--   that the unit re-appears under its original name on the F10 map.
--
-- Events published:
--   OnVehicleSpawnedForTransport  — vehicle spawned by spawnVehicleForTransport
--   OnVehicleLoaded               — vehicle loaded into a transport
--   OnVehicleUnloaded             — vehicle unloaded / dropped from a transport
--   OnVehicleDead                 — tracked vehicle destroyed (combat / accident)
--
-- Dependencies: class (lib/class.lua), ctld.utils, ctld.gs,
--               EventDispatcher, CTLDDCSEventBridge
-- DCS API: coalition, Group, Unit, land.getHeight, timer,
--          Unit:getTransformation, Unit:getDesc
-- ============================================================

---@diagnostic disable
ctld = ctld or {}

-- ============================================================
-- CTLDVehicle  (entity)
-- ============================================================

CTLDVehicle = class()

--- Valid states (class-level constants).
CTLDVehicle.STATE = {
    WAITING   = "WAITING",
    LOADED    = "LOADED",
    DELIVERED = "DELIVERED",
    -- Released in flight by the DCS native cargo system: the unit stays alive and falls under
    -- its DCS parachute; back to WAITING once landed (ADR 0022).
    FALLING   = "FALLING",
}

--- Constructor.
-- @param data table
--   Required: id (string), vehicleType (string), spawner (DCS Unit),
--             logisticZone (CTLDLogisticZone|nil), countryId (number),
--             coalitionId (number), spawnData (table — see below)
--   spawnData:  { groupName, unitName, vehicleType, countryId, coalitionId }
--   Optional:   unit (DCS Unit)   — the live DCS unit when in WAITING state
function CTLDVehicle:init(data)
    self.id           = data.id
    self.vehicleType  = data.vehicleType
    self.state        = CTLDVehicle.STATE.WAITING
    self.unit         = data.unit         or nil
    self.spawner      = data.spawner      or nil
    self.logisticZone = data.logisticZone or nil
    self.spawnData    = data.spawnData           -- preserved for respawn on unload
    self.spawnTime    = timer.getTime()
    self.loadTime     = nil
    self.loadMethod   = nil
    self.loadTransportName = nil
end

--- Transition to a new state.  No validation — callers are responsible.
-- @param newState string  CTLDVehicle.STATE.*
function CTLDVehicle:setState(newState)
    self.state = newState
end

--- Returns the current state string.
function CTLDVehicle:getState()
    return self.state
end


-- ============================================================
-- CTLDVehicleSpawner  (singleton)
-- ============================================================

CTLDVehicleSpawner = class()
CTLDVehicleSpawner._instance = nil

function CTLDVehicleSpawner.getInstance()
    if not CTLDVehicleSpawner._instance then
        local o = setmetatable({}, CTLDVehicleSpawner)
        o:init()
        CTLDVehicleSpawner._instance = o
    end
    return CTLDVehicleSpawner._instance
end

function CTLDVehicleSpawner:init()
    self._vehicles        = {}   -- id         → CTLDVehicle
    self._unitToVehicle   = {}   -- unitName   → vehicleId   (reverse lookup)
    self._vehicleCount    = 0
    self._parachuteEffect = CTLDNullParachuteEffect:new()
    -- Aircraft types whose on-board cargo list could not be read: warned once, then not watched.
    self._unreadableCargoTypes = {}
    -- On-board cargo names already traced as "not a tracked vehicle" (one debug line each).
    self._ignoredCargoNames = {}

    local ok, bridge = pcall(CTLDDCSEventBridge.getInstance)
    if ok and bridge then
        bridge:register(self, world.event.S_EVENT_DEAD, "onDead")
    end

    -- Start periodic native-load detection (1 s cadence)
    ctld.scheduler.schedule(function(_, t)
        local inst = CTLDVehicleSpawner._instance
        if inst then inst:_checkNativeLoading() end
        return t + 1
    end, nil, timer.getTime() + 1)

    CTLDPlayerManager.getInstance():registerMenuSection({
        key     = "vehicles",
        manager = self,
        method  = "buildMenuSection",
        order   = 30,
    })

    -- Pack menu refresh: detect inAir→landed transition every 3 s
    self._prevInAir = {}
    ctld.scheduler.schedule(function(_, t)
        local inst = CTLDVehicleSpawner._instance
        if inst then inst:_checkPackingLanding() end
        return t + 3
    end, nil, timer.getTime() + 3)

    -- Hover hint: notify player to land when hovering in slingload window above a WAITING vehicle
    self._hoverHintSent = {}  -- unitName → last hint time
    ctld.scheduler.schedule(function(_, t)
        local inst = CTLDVehicleSpawner._instance
        if inst then inst:_checkVehicleHoverHint() end
        return t + 5
    end, nil, timer.getTime() + 5)

    -- Auto-refresh Pack Vehicle menu when ground units appear or disappear nearby
    local ed = EventDispatcher.getInstance()
    ed:subscribe("OnGroundUnitSpawned", function(payload)
        if payload and payload.position then
            CTLDVehicleSpawner.getInstance():_refreshNearbyPackPlayers(payload.position)
        end
    end)
    ed:subscribe("OnGroundUnitRemoved", function(payload)
        if payload and payload.position then
            CTLDVehicleSpawner.getInstance():_refreshNearbyPackPlayers(payload.position)
        end
    end)
    -- Request Vehicle also triggers a pack-menu refresh (vehicle appears on ground)
    ed:subscribe("OnVehicleSpawnedForTransport", function(payload)
        if payload and payload.position then
            CTLDVehicleSpawner.getInstance():_refreshNearbyPackPlayers(payload.position)
        end
    end)

    -- Load / Unload vehicle: refresh all vehicle submenus for the transport player
    ed:subscribe("OnVehicleLoaded", function(payload)
        local t = payload and payload.transportUnitObject
        if t then CTLDVehicleSpawner.getInstance():refreshVehicleMenuSectionsForUnit(t:getName()) end
    end)
    ed:subscribe("OnVehicleUnloaded", function(payload)
        local t = payload and payload.transportUnitObject
        if t then CTLDVehicleSpawner.getInstance():refreshVehicleMenuSectionsForUnit(t:getName()) end
    end)

    ctld.utils.log("INFO", "CTLDVehicleSpawner: init complete")
end

-- ============================================================
-- Helpers (module-local)
-- ============================================================

--- Secure spawn offset in metres derived from the transport's bounding box.
-- The minimum collision-free distance for a ±45° sector is the bounding box
-- diagonal sqrt(halfLen² + halfWid²).  A safety factor of ×2 is applied so
-- the spawned vehicle clears both the airframe and the rotor disk.
-- Falls back to 60 m if desc.box is unavailable.
local function _secureOffset(transport)
    local ok, box = pcall(function() return transport:getDesc().box end)
    if ok and box then
        local halfLen = math.max(math.abs(box.max.x), math.abs(box.min.x))
        local halfWid = math.max(math.abs(box.max.z), math.abs(box.min.z))
        return math.sqrt(halfLen * halfLen + halfWid * halfWid) * 2 + 10
    end
    return 60
end

--- Compute a spawn position near transport.
-- @param transport  DCS Unit
-- @param rearSector boolean  true = rear sector (behind transport, safe for AI takeoff)
-- @return vec3
local function _computeSpawnPosition(transport, rearSector, extraDistance)
    local hdg    = ctld.utils.getHeadingInRadians("CTLDVehicleSpawner._computeSpawnPosition",
                       transport, true)
    -- Rear sector: 180° offset so vehicle appears behind the helicopter,
    -- clear of the takeoff path when the AI resumes its route.
    local baseHdg = rearSector and (hdg + math.pi) or hdg
    local offset = _secureOffset(transport) + (extraDistance or 0)
    local angle  = ctld.utils.RandomReal("CTLDVehicleSpawner._computeSpawnPosition",
                       baseHdg - math.pi / 4, baseHdg + math.pi / 4)
    local pos    = transport:getPoint()
    local px     = pos.x + math.cos(angle) * offset
    local pz     = pos.z + math.sin(angle) * offset
    local py     = land.getHeight({ x = px, y = pz })
    return { x = px, y = py, z = pz }
end

--- Public wrapper around _computeSpawnPosition for use by CTLDCoreManager.
-- @param transport  DCS Unit
-- @param rearSector boolean  true = rear sector
-- @return vec3
function CTLDVehicleSpawner:computeSafeDropPos(transport, rearSector)
    return _computeSpawnPosition(transport, rearSector)
end

-- ============================================================
-- spawnVehicleForTransport
-- ============================================================

--- Spawn a vehicle on the ground near a transport, in the front sector.
-- Creates a CTLDVehicle in WAITING state and publishes OnVehicleSpawnedForTransport.
--
-- @param vehicleType  string        DCS type name (e.g. "M1045 HMMWV TOW")
-- @param spawner      DCS Unit      transport aircraft requesting the vehicle
-- @param logisticZone table|nil     CTLDLogisticZone from which the request is made
-- @return CTLDVehicle or nil on spawn failure
function CTLDVehicleSpawner:spawnVehicleForTransport(vehicleType, spawner, logisticZone)
    self._vehicleCount = self._vehicleCount + 1
    local id       = string.format("veh_%d", self._vehicleCount)
    local baseName = string.format("CTLD_VEH_%s_%s", vehicleType, id)
    -- Replace characters that DCS does not accept in group/unit names
    baseName = baseName:gsub("[%s/\\]", "_")

    local spawnPos   = _computeSpawnPosition(spawner)
    local countryId  = spawner:getCountry()
    local spawnHdg   = ctld.utils.getHeadingInRadians(
                           "CTLDVehicleSpawner:spawnVehicleForTransport", spawner, true)

    local groupData = {
        visible  = true,
        hidden   = false,
        category = Group.Category.GROUND,
        country  = countryId,
        name     = baseName,
        task     = {},
        units    = {
            {
                type           = vehicleType,
                name           = baseName,
                x              = spawnPos.x,
                y              = spawnPos.z,   -- dynAdd: y == world Z
                heading        = spawnHdg,
                skill          = "Random",
                playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive(),
            }
        },
    }

    local result = ctld.utils.dynAdd("CTLDVehicleSpawner:spawnVehicleForTransport", groupData)
    if not result then
        ctld.utils.log("ERROR",
            "CTLDVehicleSpawner: dynAdd failed for vehicle type=" .. tostring(vehicleType))
        return nil
    end

    local spawnedGroup = Group.getByName(result.name)
    local spawnedUnit  = spawnedGroup and spawnedGroup:getUnit(1) or nil

    local spawnData = {
        groupName   = baseName,
        unitName    = baseName,
        vehicleType = vehicleType,
        countryId   = countryId,
        coalitionId = spawner:getCoalition(),
    }

    local vehicle = CTLDVehicle:new({
        id           = id,
        vehicleType  = vehicleType,
        unit         = spawnedUnit,
        spawner      = spawner,
        logisticZone = logisticZone,
        spawnData    = spawnData,
    })

    self._vehicles[id] = vehicle
    if spawnedUnit then
        self._unitToVehicle[spawnedUnit:getName()] = id
    end

    EventDispatcher.getInstance():publish("OnVehicleSpawnedForTransport", {
        vehicleId    = id,
        vehicle      = spawnedUnit,
        vehicleType  = vehicleType,
        spawner      = spawner,
        logisticZone = logisticZone,
        spawnMethod  = "request_vehicle",
        position     = spawnPos,
        timestamp    = timer.getAbsTime(),
    })

    ctld.utils.log("INFO", string.format(
        "CTLDVehicleSpawner: spawned %s id=%s at (%.0f,%.0f,%.0f)",
        vehicleType, id, spawnPos.x, spawnPos.y, spawnPos.z))

    return vehicle
end

--- A vehicle an AI transport delivers from its virtual stock: its own group and unit names, registered like any
-- other vehicle (it can be packed or loaded again).
-- @param vehicleType string   DCS type name
-- @param transport   Unit     the delivering transport
-- @param position    vec3     where the vehicle stands
-- @return string|nil  the DCS group name, nil when the vehicle is not on the field
-- @return string|nil  then the reason, translated
function CTLDVehicleSpawner:spawnDeliveredVehicle(vehicleType, transport, position)
    local name = ("CTLD_VEH_%s_ai%d"):format(vehicleType, ctld.utils.getNextUniqId()):gsub("[%s/\\]", "_")
    local result = ctld.utils.dynAdd("CTLDVehicleSpawner:spawnDeliveredVehicle", {
        visible = true, hidden = false, category = Group.Category.GROUND, country = transport:getCountry(),
        name = name, task = {},
        units = { { type = vehicleType, name = name, x = position.x, y = position.z, heading = 0, skill = "Random",
                    playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive() } },
    })
    -- addGroup can also refuse without raising: the group itself is the proof.
    local group = result and Group.getByName(name)
    if not group then
        ctld.utils.log("WARN", "AI delivery: DCS refused to create vehicle type '%s'", vehicleType)
        return nil, ctld.tr("DCS refused to create it")
    end
    -- DCS does not refuse a type it does not know: it puts a placeholder (a Leopard-2) in its place.
    local unit = group:getUnit(1)
    if unit and unit:getTypeName() == "Leopard-2" and vehicleType ~= "Leopard-2" then
        ctld.utils.log("WARN", "AI delivery: unknown vehicle type '%s' (DCS made a '%s')", vehicleType,
            unit:getTypeName())
        group:destroy()
        return nil, ctld.tr("unknown vehicle type")
    end
    self:registerJTACVehicle(name, vehicleType, transport, nil)   -- the registry of a spawned group, JTAC or not
    EventDispatcher.getInstance():publish("OnGroundUnitSpawned", {
        vehicleType = vehicleType, position = position, coalitionId = transport:getCoalition(),
        timestamp = timer.getAbsTime(),
    })
    self:_refreshNearbyPackPlayers(position)
    return name
end

--- Register an externally-spawned JTAC vehicle (from unpack or Request JTAC Equipment)
-- into the CTLDVehicleSpawner registry so that load/unload can track it.
-- @param groupName   string   DCS group name of the spawned unit
-- @param vehicleType string   DCS type name
-- @param spawner     DCS Unit transport that requested it (or nil for unpack)
-- @param logisticZone table|nil
-- @return CTLDVehicle or nil
function CTLDVehicleSpawner:registerJTACVehicle(groupName, vehicleType, spawner, logisticZone)
    self._vehicleCount = self._vehicleCount + 1
    local id      = string.format("veh_%d", self._vehicleCount)
    local g       = Group.getByName(groupName)
    local unit    = g and g:getUnit(1) or nil
    local coa     = unit and unit:getCoalition() or (spawner and spawner:getCoalition() or 2)
    local country = unit and unit:getCountry()   or ctld.utils.resolveCountryId(coa, spawner)

    local spawnData = {
        groupName   = groupName,
        unitName    = groupName,
        vehicleType = vehicleType,
        countryId   = country,
        coalitionId = coa,
    }

    local vehicle = CTLDVehicle:new({
        id           = id,
        vehicleType  = vehicleType,
        unit         = unit,
        spawner      = spawner,
        logisticZone = logisticZone,
        spawnData    = spawnData,
    })

    self._vehicles[id] = vehicle
    if unit then
        self._unitToVehicle[unit:getName()] = id
    end

    ctld.utils.log("INFO", string.format(
        "CTLDVehicleSpawner:registerJTACVehicle — %s id=%s group=%s",
        vehicleType, id, groupName))
    return vehicle
end

--- Spawn a JTAC unit from a crate descriptor (Request JTAC Equipment menu action).
-- Handles both ground vehicles (spawnAs=nil/"GROUND") and drones (spawnAs="AIRPLANE").
-- Consumes one JTAC quota slot before spawning (definitive — legacy behaviour); given back if nothing is created.
-- @param desc         table             crate descriptor with isJTAC=true
-- @param spawner      DCS Unit          requesting transport
-- @param logisticZone CTLDLogisticZone
-- @return CTLDVehicle|true|nil   CTLDVehicle for ground, true for air, nil on failure
function CTLDVehicleSpawner:spawnJTACFromDescriptor(desc, spawner, logisticZone)
    -- Quota check — same slot pool as the crate unpack path
    local coa = spawner:getCoalition()
    local ok, reason = CTLDJTACManager.getInstance():_consumeJTACSlot(coa)
    if not ok then
        local pObj = CTLDPlayerManager.getInstance()._players[spawner:getName()]
        if pObj then trigger.action.outTextForGroup(pObj.groupId, reason, 10) end
        ctld.utils.log("WARN", "CTLDVehicleSpawner:spawnJTACFromDescriptor — quota: %s", tostring(reason))
        return nil
    end

    local spawnAs = desc.spawnAs or "GROUND"
    if spawnAs ~= "GROUND" and spawnAs ~= "STATIC" then
        -- Air JTAC (drone): delegate to deployAirJTAC with transport position
        local jm = CTLDJTACManager.getInstance()
        if not jm:deployAirJTAC(spawner, spawner:getPoint(), desc, spawner:getCountry()) then
            jm:_releaseJTACSlot(coa)
            return nil
        end
        return true
    else
        -- Ground JTAC vehicle: spawn then register + start lasing
        local vehicle = self:spawnVehicleForTransport(desc.unit, spawner, logisticZone)
        if not vehicle then
            CTLDJTACManager.getInstance():_releaseJTACSlot(coa)
            return nil
        end
        CTLDJTACManager.getInstance():startLase(vehicle.spawnData.groupName)
        return vehicle
    end
end

--- True when the vehicle's group holds other live units.
local function _sharesGroup(vehicle)
    local sd = vehicle.spawnData
    local group = sd and sd.groupName and Group.getByName(sd.groupName)
    for _, other in ipairs(group and group.getUnits and group:getUnits() or {}) do
        if other:isExist() and other:getName() ~= sd.unitName then return true end
    end
    return false
end

--- True when the unit of this name is inside an aircraft, or falling from it, through DCS cargo: it stays in its DCS
-- group all along.
function CTLDVehicleSpawner:isNativelyCarried(unitName)
    for _, veh in pairs(self._vehicles) do
        if veh.loadMethod == "dcs_native" and veh.spawnData and veh.spawnData.unitName == unitName
            and (veh:getState() == CTLDVehicle.STATE.LOADED or veh:getState() == CTLDVehicle.STATE.FALLING) then
            return true
        end
    end
    return false
end

--- True when the vehicle's group keeps another live unit on the ground: where its JTAC goes on working.
local function _groupStaysOnGround(vehicle)
    local sd = vehicle.spawnData
    local group = sd and sd.groupName and Group.getByName(sd.groupName)
    for _, other in ipairs(group and group.getUnits and group:getUnits() or {}) do
        if other:isExist() and other:getName() ~= sd.unitName
            and not CTLDVehicleSpawner.getInstance():isNativelyCarried(other:getName()) then
            return true
        end
    end
    return false
end

--- True when a natively carried vehicle has given up its place in the group: it was taken while another stayed on the
-- ground, so the JTAC stayed there. DCS still lists it in the group until it is released.
function CTLDVehicleSpawner:hasLeftGroup(unitName)
    for _, veh in pairs(self._vehicles) do
        if veh.leavesGroup and veh.spawnData and veh.spawnData.unitName == unitName then return true end
    end
    return false
end

--- True when another vehicle of the group still shares its JTAC.
local function _sharesRole(vehicle)
    local sd = vehicle.spawnData
    local group = sd and sd.groupName and Group.getByName(sd.groupName)
    for _, other in ipairs(group and group.getUnits and group:getUnits() or {}) do
        if other:isExist() and other:getName() ~= sd.unitName
            and not CTLDVehicleSpawner.getInstance():hasLeftGroup(other:getName()) then
            return true
        end
    end
    return false
end

--- A vehicle about to be re-created out of a group that keeps other units gets a group name of its own (#457): it is
-- re-created under spawnData.groupName, and DCS replaces a group that already has the name of the one added. Its unit
-- name is kept, and a JTAC registered on the group stays with the group. Not for a vehicle still in a hold: DCS keeps
-- that unit in its group.
local function _detachFromGroup(vehicle)
    if not _sharesGroup(vehicle) then return end
    local groupName = "CTLD_VEH_" .. ctld.utils.getNextUniqId()
    -- The vehicle that holds the role goes, and the only others have left it from inside a hold: the JTAC follows it.
    if not vehicle.leavesGroup and not _sharesRole(vehicle) then
        CTLDJTACManager.getInstance():moveJTAC(vehicle.spawnData.groupName, groupName)
    end
    vehicle.spawnData.groupName = groupName
end

--- A vehicle released from a hold that had left its group is re-created where it is, in a group of its own, as a
-- vehicle unloaded from the F10 menu is.
-- @return boolean  false when it could not be re-created: it is then lost like any vehicle
function CTLDVehicleSpawner:_leaveGroup(vehicle)
    local unit, shares = vehicle.unit, vehicle.leavesGroup and _sharesGroup(vehicle)
    if shares and unit and unit:isExist() then
        local position = unit:getPoint()
        local heading = ctld.utils.getHeadingInRadians("CTLDVehicleSpawner:_leaveGroup", unit, true)
        _detachFromGroup(vehicle)
        self._unitToVehicle[unit:getName()] = nil
        unit:destroy()
        local made, newUnit = self:_respawnVehicle(vehicle, position, heading)
        if not made then
            vehicle.unit = nil
            self:_dropLostVehicle(vehicle.id, vehicle, position)
            return false
        end
        vehicle.unit = newUnit
        if newUnit then self._unitToVehicle[newUnit:getName()] = vehicle.id end
    end
    vehicle.leavesGroup = nil
    return true
end

-- ============================================================
-- loadVehicle
-- ============================================================

--- Load a vehicle into a transport.
-- The DCS unit is destroyed from the map.  spawnData is preserved for respawn.
-- Publishes OnVehicleLoaded.
--
-- @param vehicle   CTLDVehicle
-- @param transport DCS Unit
-- @param player    string|nil  player name
-- @param method    string      "menu_ctld" | "dcs_native"
function CTLDVehicleSpawner:loadVehicle(vehicle, transport, player, method)
    if vehicle:getState() ~= CTLDVehicle.STATE.WAITING then
        ctld.utils.log("WARNING", "CTLDVehicleSpawner:loadVehicle — vehicle "
            .. vehicle.id .. " not in WAITING state")
        return
    end

    -- Guard: enforce per-type vehicle capacity limit (menu_ctld only;
    -- dcs_native capacity is managed by DCS itself).
    if method == "menu_ctld" then
        local caps_t      = (ctld.gs("capabilitiesByType") or {})[transport:getTypeName()]
        local maxVehicles = (caps_t and caps_t.maxWholeVehiclesOnboard) or 1
        local loaded      = self:findLoadedVehicles(transport)
        if #loaded >= maxVehicles then
            local pObj = CTLDPlayerManager.getInstance()._players[transport:getName()]
            if pObj then
                trigger.action.outTextForGroup(pObj.groupId,
                    ctld.tr("Cannot load more vehicles (%1/%2).", #loaded, maxVehicles), 8)
            end
            ctld.utils.log("WARNING",
                "CTLDVehicleSpawner:loadVehicle — transport %s at vehicle capacity (%d)",
                transport:getName(), maxVehicles)
            return
        end
    end

    local unitPos = vehicle.unit and vehicle.unit:getPoint() or transport:getPoint()

    -- Before the JTAC below, and before the unit leaves its group. A vehicle in a hold cannot leave it yet: it is only
    -- marked, and leaves when it is released.
    vehicle.leavesGroup = nil
    if method ~= "dcs_native" then
        _detachFromGroup(vehicle)
    elseif _groupStaysOnGround(vehicle) then
        vehicle.leavesGroup = true
    end

    -- Suspend JTAC lasing if this vehicle is a registered JTAC (any load method).
    -- For menu_ctld: unit is about to be destroyed so lasing must stop immediately.
    -- For dcs_native: unit stays alive inside aircraft but lasing from inside a soute is nonsensical.
    local groupName = vehicle.spawnData and vehicle.spawnData.groupName
    -- A JTAC group with another vehicle left on the ground goes on working from it.
    if groupName and not _groupStaysOnGround(vehicle) then
        CTLDJTACManager.getInstance():setJTACInTransit(groupName,
            { unitName = transport:getName(), playerName = player })
    end

    if method == "dcs_native" then
        -- DCS manages the unit physically (linked inside aircraft) — do not destroy it.
        -- Remove from reverse lookup so onDead doesn't misfire if DCS sends a stale event.
        if vehicle.unit then
            self._unitToVehicle[vehicle.unit:getName()] = nil
        end
    else
        -- Virtual load: destroy the DCS unit from the map.
        if vehicle.unit and vehicle.unit:isExist() then
            vehicle.unit:destroy()
            EventDispatcher.getInstance():publish("OnGroundUnitRemoved", {
                vehicleType = vehicle.vehicleType,
                position    = unitPos,
                reason      = "loaded",
                timestamp   = timer.getAbsTime(),
            })
        end
        if vehicle.unit then
            self._unitToVehicle[vehicle.unit:getName()] = nil
        end
        vehicle.unit = nil
    end

    vehicle.loadMethod        = method
    vehicle.loadTransportName = transport:getName()
    vehicle.loadTransport     = transport
    vehicle.carrierSnapshot   = nil
    vehicle.loadTime          = timer.getTime()
    vehicle:setState(CTLDVehicle.STATE.LOADED)

    -- Update DCS internal cargo weight (menu_ctld only; dcs_native is physical).
    if method == "menu_ctld" then
        self:_updateVehicleCargo(transport:getName())
    end

    -- Confirmation message to player (menu_ctld only; dcs_native load is confirmed by DCS itself).
    if method == "menu_ctld" then
        local pObj = CTLDPlayerManager.getInstance()._players[transport:getName()]
        if pObj then
            local desc  = CTLDCrateManager.getInstance():findDescriptorByUnitType(vehicle.vehicleType)
            local label = desc and desc.desc or vehicle.vehicleType
            trigger.action.outTextForGroup(pObj.groupId,
                ctld.tr("Vehicle loaded: %1.", label), 8)
        end
    end

    EventDispatcher.getInstance():publish("OnVehicleLoaded", {
        vehicleId            = vehicle.id,
        ctldVehicleObject    = vehicle,
        dcsUnitObject        = method == "dcs_native" and vehicle.unit or nil,
        vehicleType          = vehicle.vehicleType,
        transportUnitObject  = transport,
        player               = player,
        method               = method,
        spawnMethod          = "request_vehicle",
        position             = unitPos,
        transportPosition    = transport:getPoint(),
        timestamp            = timer.getAbsTime(),
    })

    ctld.utils.log("INFO", string.format(
        "CTLDVehicleSpawner: loaded %s id=%s method=%s into %s",
        vehicle.vehicleType, vehicle.id, method, transport:getName()))
end

-- ============================================================
-- unloadVehicle
-- ============================================================

--- Unload a vehicle from a transport.
-- A virtual-carry vehicle (menu_ctld load) is respawned near the transport via dynAdd, whatever
-- method is published. A native-carry vehicle (dcs_native load) is never respawned: DCS kept
-- the unit alive, so the live ref is recovered. That mechanism follows from how the vehicle was
-- loaded, not from the published reason (ADR 0022). Released in flight ("parachute"), a
-- native-carry vehicle enters FALLING and is followed down until it lands.
-- Publishes OnVehicleUnloaded.
--
-- @param vehicle    CTLDVehicle
-- @param transport  DCS Unit
-- @param player     string|nil
-- @param method     string      "menu_ctld" | "dcs_native" | "parachute"
-- @param rearSector boolean|nil true = spawn behind transport (AI dropoff use case)
-- @param extraDistance number|nil  metres added to the drop distance, to space vehicles set down together
function CTLDVehicleSpawner:unloadVehicle(vehicle, transport, player, method, rearSector, extraDistance)
    if vehicle:getState() ~= CTLDVehicle.STATE.LOADED then
        ctld.utils.log("WARNING", "CTLDVehicleSpawner:unloadVehicle — vehicle "
            .. vehicle.id .. " not in LOADED state")
        return
    end

    local sd            = vehicle.spawnData
    local spawnPos      = _computeSpawnPosition(transport, rearSector, extraDistance)
    local nativeCarried = vehicle.loadMethod == "dcs_native"
    local inFlight      = nativeCarried and method == "parachute"
    local unloadedUnit

    if nativeCarried then
        -- DCS owns the unit and kept it alive — recover the live ref, never respawn it.
        -- By unit name: its group may hold others, the first of which is not it (#457).
        unloadedUnit = Unit.getByName(sd.unitName)
        if unloadedUnit and not unloadedUnit:isExist() then unloadedUnit = nil end
    else
        -- Virtual unload: respawn unit near transport immediately.
        local spawnHdg = ctld.utils.getHeadingInRadians(
                             "CTLDVehicleSpawner:unloadVehicle", transport, true)
        local respawned
        respawned, unloadedUnit = self:_respawnVehicle(vehicle, spawnPos, spawnHdg)
        if not respawned then return end
    end

    -- DCS released a native-carry vehicle on the ground but no live unit is left (DCS removed it while it
    -- was aboard): there is nothing to wait on or reload, so it is lost like any vehicle. In flight the
    -- landing poll makes the same call.
    if nativeCarried and not inFlight and not unloadedUnit then
        self:_dropLostVehicle(vehicle.id, vehicle, spawnPos)
        ctld.utils.log("INFO", string.format(
            "CTLDVehicleSpawner: vehicle %s (%s) lost — released from %s with no live unit",
            vehicle.id, vehicle.vehicleType, transport:getName()))
        return
    end

    vehicle.unit = unloadedUnit
    -- Vehicle is physically back on the ground — return to WAITING so it can be re-loaded.
    -- DELIVERED is reserved for parachute delivery (_parachuteVehicle). Released in flight it
    -- is still falling: not offered for loading until it has landed.
    vehicle:setState(inFlight and CTLDVehicle.STATE.FALLING or CTLDVehicle.STATE.WAITING)

    -- Re-register reverse lookup
    if unloadedUnit then
        self._unitToVehicle[unloadedUnit:getName()] = vehicle.id
    end

    if nativeCarried and not inFlight then
        if not self:_leaveGroup(vehicle) then return end
        unloadedUnit = vehicle.unit
    end

    -- A vehicle unloaded onto the ground is a dropped group: it acts on its own, as in v1 (ADR 0029). A falling
    -- one is ordered when it lands.
    -- Still in its group after a native carry: that group is not a dropped one, and keeps its own orders.
    if unloadedUnit and not inFlight and sd and sd.groupName and not (nativeCarried and _sharesGroup(vehicle)) then
        CTLDTroopManager.getInstance():_orderDropped(sd.groupName, spawnPos, transport:getCoalition(), nil)
    end

    -- Update DCS internal cargo weight (a native-carry weight is managed by DCS itself).
    if not nativeCarried then
        self:_updateVehicleCargo(transport:getName())
    end

    -- Resume JTAC lasing if this vehicle is a registered JTAC (a falling one resumes on landing).
    local groupName = sd and sd.groupName
    if groupName and not inFlight then
        CTLDJTACManager.getInstance():resumeJTAC(groupName)
    end

    -- Confirmation message to player (menu_ctld only; dcs_native unload is confirmed by DCS itself).
    if method == "menu_ctld" then
        local pObj = CTLDPlayerManager.getInstance()._players[transport:getName()]
        if pObj then
            local desc  = CTLDCrateManager.getInstance():findDescriptorByUnitType(vehicle.vehicleType)
            local label = desc and desc.desc or vehicle.vehicleType
            trigger.action.outTextForGroup(pObj.groupId,
                ctld.tr("Vehicle unloaded: %1.", label), 8)
        end
    end

    EventDispatcher.getInstance():publish("OnVehicleUnloaded", {
        vehicleId            = vehicle.id,
        ctldVehicleObject    = vehicle,
        dcsUnitObject        = unloadedUnit,
        vehicleType          = vehicle.vehicleType,
        transportUnitObject  = transport,
        player               = player,
        method               = method,
        spawnMethod          = "request_vehicle",
        position             = spawnPos,
        timestamp            = timer.getAbsTime(),
    })

    ctld.utils.log("INFO", string.format(
        "CTLDVehicleSpawner: unloaded %s id=%s method=%s from %s",
        vehicle.vehicleType, vehicle.id, method, transport:getName()))

    if inFlight then self:_scheduleNativeLandingPoll(vehicle) end
end

--- Create the DCS group of a vehicle held virtually, at `position`.
-- @return boolean created, Unit|nil the new unit
function CTLDVehicleSpawner:_respawnVehicle(vehicle, position, heading)
    local sd = vehicle.spawnData
    local result = ctld.utils.dynAdd("CTLDVehicleSpawner:_respawnVehicle", {
        visible  = true,
        hidden   = false,
        category = Group.Category.GROUND,
        country  = sd.countryId,
        name     = sd.groupName,
        -- Group-level position must match unit position for coalition.addGroup
        x        = position.x,
        y        = position.z,
        task     = {},
        units    = {
            {
                type           = sd.vehicleType,
                name           = sd.unitName,
                x              = position.x,
                y              = position.z,
                heading        = heading,
                skill          = "Random",
                playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive(),
            }
        },
    })
    if not result then
        ctld.utils.log("ERROR", "CTLDVehicleSpawner:_respawnVehicle — dynAdd failed for id=" .. vehicle.id)
        return false
    end
    local group = Group.getByName(result.name)
    return true, group and group:getUnit(1) or nil
end

--- Every pass: remember where each loaded aircraft is, and deal with the vehicles of those that are gone (#390). The
-- unit DCS may still hold, wherever it moved it, is destroyed first: a kept vehicle is then re-created.
function CTLDVehicleSpawner:_checkAbandonedVehicles()
    local ids = {}
    for id, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.LOADED then ids[#ids + 1] = id end
    end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local veh = self._vehicles[id]
        local carrier = veh.loadTransport or Unit.getByName(veh.loadTransportName)
        if ctld.carrier.isGone(carrier, veh.carrierSnapshot) then
            self:_abandonVehicle(id, veh)
        else
            veh.carrierSnapshot = ctld.carrier.snapshot(carrier) or veh.carrierSnapshot
        end
    end
end

function CTLDVehicleSpawner:_abandonVehicle(id, veh)
    local snap, sd, transportName = veh.carrierSnapshot, veh.spawnData, veh.loadTransportName
    local leftGroup = veh.leavesGroup       -- it then has no JTAC to give back
    if veh.unit then
        local ok, unitName = pcall(veh.unit.getName, veh.unit)
        if ok and unitName then self._unitToVehicle[unitName] = nil end
        pcall(function() if veh.unit:isExist() then veh.unit:destroy() end end)
    end
    local keeps = sd and ctld.carrier.keeps(snap)
    -- Clear of the hull by its whole length, as the troops are: the slot may be taken again at once.
    local position = keeps
        and ctld.carrier.positions(snap, { 8 }, math.max(0, (snap.safe or 10) - snap.distance) + 4)[1] or nil
    veh.loadTransport, veh.carrierSnapshot = nil, nil
    if keeps then
        _detachFromGroup(veh)               -- a native-carried vehicle is still in its group
        veh.leavesGroup = nil
    end
    local jtacGroup = sd and not leftGroup and sd.groupName

    local respawned, unit = false, nil
    if keeps then respawned, unit = self:_respawnVehicle(veh, position, snap.heading) end
    if not respawned then
        veh.unit = nil
        local lostAt = snap and { x = snap.ref.x, y = 0, z = snap.ref.y } or { x = 0, y = 0, z = 0 }
        self:_dropLostVehicle(id, veh, lostAt)
        self:refreshVehicleMenuSectionsForUnit(transportName)
        ctld.utils.log("INFO", string.format("CTLDVehicleSpawner: abandoned aircraft %s — vehicle %s (%s) destroyed",
            tostring(transportName), id, veh.vehicleType))
        return
    end

    veh.unit = unit
    veh.loadTransportName, veh.loadMethod, veh.loadTime = nil, nil, nil
    veh:setState(CTLDVehicle.STATE.WAITING)
    if unit then self._unitToVehicle[unit:getName()] = id end
    if jtacGroup then
        CTLDJTACManager.getInstance():resumeJTAC(jtacGroup)
    end
    EventDispatcher.getInstance():publish("OnVehicleUnloaded", {
        vehicleId         = id,
        ctldVehicleObject = veh,
        dcsUnitObject     = unit,
        vehicleType       = veh.vehicleType,
        method            = "abandoned",
        spawnMethod       = "request_vehicle",
        position          = position,
        timestamp         = timer.getAbsTime(),
    })
    self:refreshVehicleMenuSectionsForUnit(transportName)
    ctld.utils.log("INFO", string.format(
        "CTLDVehicleSpawner: abandoned aircraft %s — vehicle %s (%s) left where it was", tostring(transportName), id,
        veh.vehicleType))
end

--- The vehicle is lost: its JTAC is lost with it, announced like any JTAC death (message, OnJTACDead). No-op for a
-- vehicle that is not a registered JTAC. A JTAC whose group keeps other units stays with them, and goes back to work
-- if the loss had found it in transit.
function CTLDVehicleSpawner:_loseJTAC(vehicle)
    local gname   = vehicle.spawnData and vehicle.spawnData.groupName
    local jtacMgr = CTLDJTACManager.getInstance()
    local jtac = gname and jtacMgr.jtacs and jtacMgr.jtacs[gname]
    if not jtac then return end
    if not _sharesRole(vehicle) then
        jtacMgr:killJTAC(gname, nil)
    elseif jtac.state == CTLDJTAC.STATE.IN_TRANSIT and _groupStaysOnGround(vehicle) then
        jtacMgr:resumeJTAC(gname)
    end
end

--- Remove a lost vehicle from tracking: JTAC lost with it, reverse lookup cleared, OnVehicleDead
-- published (no live DCS ref).
-- @param id string  @param veh CTLDVehicle  @param position vec3
function CTLDVehicleSpawner:_dropLostVehicle(id, veh, position)
    self:_loseJTAC(veh)

    -- A native carry keeps the unit alive in the hold: lost means destroyed, as for a vehicle held by CTLD.
    if veh.unit then
        local okName, unitName = pcall(veh.unit.getName, veh.unit)
        if okName and unitName then self._unitToVehicle[unitName] = nil end
        pcall(function() if veh.unit:isExist() then veh.unit:destroy() end end)
    end
    self._vehicles[id] = nil

    EventDispatcher.getInstance():publish("OnVehicleDead", {
        vehicleId     = id,
        vehicle       = nil,   -- no live DCS ref
        vehicleType   = veh.vehicleType,
        coalition     = veh.spawnData and veh.spawnData.coalitionId or nil,
        position      = position,
        durationAlive = timer.getTime() - (veh.spawnTime or 0),
        timestamp     = timer.getAbsTime(),
    })
end

--- Follow a vehicle released in flight by the DCS native cargo system until it lands.
-- DCS keeps the unit alive all the way down (measured), so nothing is respawned: the vehicle
-- returns to WAITING once its unit is at ground level (ctld.utils.hasLanded, the criterion the
-- parachuted crates use) and its JTAC resumes; if the unit is gone it is lost like any vehicle.
function CTLDVehicleSpawner:_scheduleNativeLandingPoll(vehicle)
    local function poll(_, t)
        -- Gone from tracking (destroyed, event handled elsewhere) or no longer falling.
        if self._vehicles[vehicle.id] ~= vehicle
            or vehicle:getState() ~= CTLDVehicle.STATE.FALLING then
            return nil
        end

        local unit = vehicle.unit
        if not (unit and unit:isExist()) then
            self:_dropLostVehicle(vehicle.id, vehicle, { x = 0, y = 0, z = 0 })
            ctld.utils.log("INFO", string.format(
                "CTLDVehicleSpawner: vehicle %s (%s) lost while falling",
                vehicle.id, vehicle.vehicleType))
            return nil
        end

        if ctld.utils.hasLanded(unit:getPoint()) then
            vehicle:setState(CTLDVehicle.STATE.WAITING)
            -- Read before leaving the group: that destroys this unit.
            local landedAt, side = unit:getPoint(), unit:getCoalition()
            if not self:_leaveGroup(vehicle) then return nil end
            local groupName = vehicle.spawnData and vehicle.spawnData.groupName
            if groupName then
                CTLDJTACManager.getInstance():resumeJTAC(groupName)
                -- It has landed: it acts on its own, as in v1 (ADR 0029).
                if not _sharesGroup(vehicle) then
                    CTLDTroopManager.getInstance():_orderDropped(groupName, landedAt, side, nil)
                end
            end
            ctld.utils.log("INFO", string.format(
                "CTLDVehicleSpawner: vehicle %s (%s) landed", vehicle.id, vehicle.vehicleType))
            return nil
        end

        return t + 1
    end
    ctld.scheduler.schedule(poll, nil, timer.getTime() + 1)
end

-- ============================================================
-- _checkNativeLoading  (periodic, every 1 s)
-- ============================================================

-- A whole vehicle shows up on a DCS on-board cargo list as a companion entry named
-- `CRG:<unit name>` (measured live, ADR 0022).
local _COMPANION_PREFIX = "CRG:"

--- True if the player aircraft type reads cargo through the DCS native cargo system and
-- can carry a whole vehicle.
local function _isNativeVehicleCarrier(unit)
    local caps = (ctld.gs("capabilitiesByType") or {})[unit:getTypeName()]
    return caps ~= nil and caps.useNativeDcsCargoSystem == true
        and caps.canTransportWholeVehicle == true
end

--- Periodic check for DCS-native whole-vehicle loading and release.
-- Reads the on-board cargo list of every player aircraft whose type carries whole vehicles
-- through the DCS cargo system. A WAITING vehicle whose `CRG:` entry is on a list is loaded
-- (method="dcs_native"); a native-carry vehicle whose entry has left its transport's list is
-- released: on the ground it is WAITING again at once, in flight it is published as a parachute
-- release and FALLING until it lands. A native-carry vehicle whose transport no longer exists
-- (slot change, despawn: no death event) is dropped like one lost with a destroyed transport.
-- No position, ground, speed or coalition test: DCS decides what it accepts and when it
-- releases. AI-flown aircraft are never scanned.
function CTLDVehicleSpawner:_checkNativeLoading()

    self:_checkAbandonedVehicles()

    -- Collect all active WAITING vehicles with live units, by unit name
    local waitingByUnit, anyWaiting = {}, false
    for _, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.WAITING
            and veh.unit and veh.unit:isExist() then
            waitingByUnit[veh.unit:getName()] = veh
            anyWaiting = true
        end
    end

    -- Collect all LOADED vehicles tracked via dcs_native, and every tracked unit name
    local nativeLoaded, knownUnits = {}, {}
    for id, veh in pairs(self._vehicles) do
        if veh.spawnData and veh.spawnData.unitName then
            knownUnits[veh.spawnData.unitName] = true
        end
        if veh:getState() == CTLDVehicle.STATE.LOADED
            and veh.loadMethod == "dcs_native" then
            nativeLoaded[id] = veh
        end
    end

    -- Idle: nothing waiting and nothing in native carry, so no list is read.
    if not anyWaiting and not next(nativeLoaded) then return end

    local transports, namesOnBoard = {}, {}   -- by transport unit name
    for unitName in pairs(CTLDPlayerManager.getInstance()._players) do
        local transport = Unit.getByName(unitName)
        if transport and transport:isExist() and _isNativeVehicleCarrier(transport) then
            local typeName = transport:getTypeName()
            if not self._unreadableCargoTypes[typeName] then
                local list, err = ctld.utils.getOnBoardCargo(transport)
                if not list then
                    self._unreadableCargoTypes[typeName] = true
                    ctld.utils.log("WARN",
                        "CTLDVehicleSpawner: on-board cargo list of type '%s' cannot be read (%s) — native vehicle loading not watched for this type",
                        typeName, tostring(err))
                else
                    transports[unitName]   = transport
                    namesOnBoard[unitName] = {}
                    for _, cargo in ipairs(list) do
                        local name    = ctld.utils.cargoName(cargo)
                        local vehName = nil
                        if name then
                            namesOnBoard[unitName][name] = true
                            if string.sub(name, 1, #_COMPANION_PREFIX) == _COMPANION_PREFIX then
                                vehName = string.sub(name, #_COMPANION_PREFIX + 1)
                            end
                            local veh = vehName and waitingByUnit[vehName]
                            if veh then
                                self:loadVehicle(veh, transport, nil, "dcs_native")
                                waitingByUnit[vehName] = nil
                            elseif not (vehName and knownUnits[vehName])
                                and not self._ignoredCargoNames[name] then
                                self._ignoredCargoNames[name] = true
                                ctld.utils.log("DEBUG",
                                    "CTLDVehicleSpawner: on-board cargo '%s' is not a waiting vehicle — ignored", name)
                            end
                        end
                    end
                end
            end
        end
    end

    -- Release: a native-carry vehicle whose entry is no longer on its transport's list. A
    -- transport whose list was not read this tick (unreadable, or not a player aircraft any more)
    -- releases nothing; one that no longer exists at all takes its vehicles with it.
    for id, veh in pairs(nativeLoaded) do
        local names     = namesOnBoard[veh.loadTransportName]
        local unitName  = veh.spawnData and veh.spawnData.unitName
        if names then
            if unitName and not names[_COMPANION_PREFIX .. unitName] then
                local transport = transports[veh.loadTransportName]
                local method    = ctld.utils.inAir(transport) and "parachute" or "dcs_native"
                self:unloadVehicle(veh, transport, nil, method)
            end
        end
    end
end

-- ============================================================
-- INIT-D — MM vehicle detection
-- ============================================================

--- Register a single live DCS Unit as a WAITING CTLDVehicle if its type
-- has a spawnableCrates descriptor and is not already tracked.
-- Called both at startup (scanMMVehicles) and on S_EVENT_BIRTH (late activation).
-- @param unit  DCS Unit
function CTLDVehicleSpawner:_registerMMVehicleUnit(unit)
    if not (unit and unit:isExist()) then return end
    local unitName = unit:getName()
    if self._unitToVehicle[unitName] then return end  -- already tracked

    local typeName   = unit:getTypeName()
    local descriptor = CTLDCrateManager.getInstance():findDescriptorByUnitType(typeName)
    if not descriptor then return end  -- not a CTLD-known vehicle type

    self._vehicleCount = self._vehicleCount + 1
    local id = string.format("veh_mm_%d", self._vehicleCount)

    local grp = unit:getGroup()
    local spawnData = {
        groupName   = grp and grp:getName() or unitName,
        unitName    = unitName,
        vehicleType = typeName,
        coalitionId = unit:getCoalition(),
        countryId   = unit:getCountry(),
    }

    local vehicle = CTLDVehicle:new({
        id          = id,
        vehicleType = typeName,
        unit        = unit,
        spawnData   = spawnData,
    })

    self._vehicles[id]          = vehicle
    self._unitToVehicle[unitName] = id

    ctld.utils.log("INFO",
        "CTLDVehicleSpawner: INIT-D registered MM vehicle id=%s type=%s unit=%s",
        id, typeName, unitName)
end

--- INIT-D: scan all active ground groups for MM-placed vehicles with CTLD descriptors.
-- Only registers units that are alive (isExist=true) — late-activation groups are skipped.
function CTLDVehicleSpawner:scanMMVehicles()
    local sides = { coalition.side.RED, coalition.side.BLUE }
    local count = 0
    for _, side in ipairs(sides) do
        local groups = coalition.getGroups(side, Group.Category.GROUND) or {}
        for _, grp in ipairs(groups) do
            for _, unit in ipairs(grp:getUnits() or {}) do
                if unit:isExist() then
                    local before = self._vehicleCount
                    self:_registerMMVehicleUnit(unit)
                    if self._vehicleCount > before then count = count + 1 end
                end
            end
        end
    end
    ctld.utils.log("INFO", "CTLDVehicleSpawner: INIT-D complete — %d MM vehicle(s) registered", count)
end

--- S_EVENT_BIRTH handler: register late-activation MM ground vehicles.
-- S_EVENT_BIRTH fires synchronously inside coalition.addGroup, before the calling
-- CTLD spawn function (spawnVehicleForTransport, registerJTACVehicle, etc.) has had
-- time to register the vehicle. Processing is therefore deferred by one frame via
-- timer.scheduleFunction so that all CTLD registrations complete first.
function CTLDVehicleSpawner:onBirth(event)
    if not event or not event.initiator then return end
    local ok, unit = pcall(function() return event.initiator end)
    if not ok or not unit then return end
    local okCat, cat = pcall(function() return Object.getCategory(unit) end)
    if not okCat or cat ~= Object.Category.UNIT then return end
    local okGrp, grp = pcall(function() return unit:getGroup() end)
    if not okGrp or not grp then return end
    if grp:getCategory() ~= Group.Category.GROUND then return end

    -- Capture ref for the deferred callback (unit object stays valid across frames).
    local capturedUnit = unit
    ctld.scheduler.schedule(function()
        local inst = CTLDVehicleSpawner._instance
        if inst then inst:_onBirthDeferred(capturedUnit) end
    end, nil, timer.getTime())
end

--- Deferred S_EVENT_BIRTH processing — runs one frame after the birth event.
-- By this point every CTLD spawn function has registered its vehicle in _vehicles,
-- so _unitToVehicle guards work correctly without any name-prefix assumptions.
function CTLDVehicleSpawner:_onBirthDeferred(unit)
    if not (unit and unit:isExist()) then return end
    local unitName = unit:getName()

    -- Already tracked by a CTLD spawn function — nothing to do.
    if self._unitToVehicle[unitName] then return end

    -- Post-unload MM vehicle respawn: _unitToVehicle was cleared on load but the
    -- CTLDVehicle object is still in _vehicles (state LOADED → WAITING after unload).
    for _, veh in pairs(self._vehicles) do
        if veh.spawnData and veh.spawnData.unitName == unitName then
            veh.unit = unit
            self._unitToVehicle[unitName] = veh.id
            ctld.utils.log("INFO",
                "CTLDVehicleSpawner:_onBirthDeferred — updated ref for existing vehicle id=%s unit=%s",
                veh.id, unitName)
            return
        end
    end

    -- Unknown unit — register as a new MM vehicle if it has a CTLD descriptor.
    self:_registerMMVehicleUnit(unit)
end

-- ============================================================
-- onDead  (S_EVENT_DEAD handler)
-- ============================================================

--- Handle S_EVENT_DEAD: if the dead unit is a tracked vehicle, publish OnVehicleDead.
-- Also handles transport destruction: if the dead unit is a transport carrying LOADED
-- vehicles, each vehicle is considered lost — JTAC is deregistered and OnVehicleDead
-- is published for each.
function CTLDVehicleSpawner:onDead(event)
    if not event or not event.initiator then return end
    local ok, unitName = pcall(function() return event.initiator:getName() end)
    if not ok then return end

    local vehicleId = self._unitToVehicle[unitName]
    if vehicleId then
        -- Dead unit is a tracked ground vehicle.
        local vehicle = self._vehicles[vehicleId]
        if not vehicle then return end

        -- A dead unit may refuse to answer for its position.
        local read, pos = pcall(function() return vehicle.unit:getPoint() end)
        if not (read and pos) then read, pos = pcall(function() return event.initiator:getPoint() end) end
        if not (read and pos) then pos = { x = 0, y = 0, z = 0 } end
        local spawnedAt = vehicle.spawnTime or 0

        -- A vehicle destroyed while falling is lost like any vehicle: its (suspended) JTAC goes too.
        if vehicle:getState() == CTLDVehicle.STATE.FALLING then
            self:_loseJTAC(vehicle)
        end

        self._vehicles[vehicleId]    = nil
        self._unitToVehicle[unitName] = nil

        EventDispatcher.getInstance():publish("OnVehicleDead", {
            vehicleId     = vehicleId,
            vehicle       = event.initiator,
            vehicleType   = vehicle.vehicleType,
            coalition     = vehicle.spawnData and vehicle.spawnData.coalitionId or nil,
            position      = pos,
            durationAlive = timer.getTime() - spawnedAt,
            timestamp     = timer.getAbsTime(),
        })
        EventDispatcher.getInstance():publish("OnGroundUnitRemoved", {
            vehicleType = vehicle.vehicleType,
            position    = pos,
            reason      = "dead",
            timestamp   = timer.getAbsTime(),
        })

        ctld.utils.log("INFO", string.format(
            "CTLDVehicleSpawner: vehicle %s (%s) dead",
            vehicleId, vehicle.vehicleType))
        return
    end

    -- Dead unit is not a tracked vehicle — check if it is a transport carrying LOADED vehicles.
    -- Collect all vehicles loaded on this transport before iterating (safe pairs modification).
    local lost = {}
    for id, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.LOADED
            and veh.loadTransportName == unitName then
            table.insert(lost, { id = id, veh = veh })
        end
    end

    if #lost == 0 then return end

    local transportPos = { x = 0, y = 0, z = 0 }
    local ok2, pos2 = pcall(function() return event.initiator:getPoint() end)
    if ok2 and pos2 then transportPos = pos2 end

    for _, entry in ipairs(lost) do
        self:_dropLostVehicle(entry.id, entry.veh, transportPos)

        ctld.utils.log("INFO", string.format(
            "CTLDVehicleSpawner: vehicle %s (%s) lost — transport %s destroyed",
            entry.id, entry.veh.vehicleType, unitName))
    end
end

-- ============================================================
-- Feature A — Virtual parachute
-- ============================================================

--- Replace the parachute visual effect handler.
-- @param effect CTLDParachuteEffect
function CTLDVehicleSpawner:setParachuteEffect(effect)
    self._parachuteEffect = effect
end

--- Parachute a vehicle currently loaded on a transport.
-- Altitude AGL is checked at call time. If below parachuteMinAltitudeVehicles,
-- a message is sent and nothing happens.
-- Computes landing position, unloads the vehicle from the transport,
-- fires OnVehicleParachuting, then after descentTime spawns the vehicle
-- at the computed position and fires OnVehicleParachuteLanded.
-- @param transport  Unit    DCS transport unit
-- @param vehicleId  number  vehicle ID to drop (first loaded vehicle if nil)
-- @param playerObj  table   CTLDPlayer-like {groupId, unitName, coalition}
function CTLDVehicleSpawner:parachuteVehicle(transport, vehicleId, playerObj)
    local dropPos     = transport:getPoint()
    local groundUnder = land.getHeight({ x = dropPos.x, y = dropPos.z })
    local altAGL      = dropPos.y - groundUnder
    local minAlt      = ctld.gs("parachuteMinAltitudeVehicles")

    if altAGL < minAlt then
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("Altitude too low for parachute drop. Minimum: %1m AGL (current: %2m AGL)",
                math.floor(minAlt), math.floor(altAGL)), 10)
        return
    end

    -- Resolve vehicle: use provided vehicleId or find first vehicle loaded on this transport
    local vehicle
    if vehicleId then
        vehicle = self._vehicles[vehicleId]
    else
        for _, v in pairs(self._vehicles) do
            if v.state == CTLDVehicle.STATE.LOADED and v.loadTransportName == transport:getName()
                and v.loadMethod ~= "dcs_native" then
                vehicle = v
                break
            end
        end
    end

    if not vehicle then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No vehicle loaded."), 8)
        return
    end

    local descentRate = ctld.gs("parachuteDescentRateVehicles")
    local landPos, descentTime = ctld.utils.calcDropPosition(transport, descentRate)

    -- Announce drop to the player group
    trigger.action.outTextForGroup(playerObj.groupId,
        ctld.tr("Parachuting vehicle %1 — landing in ~%2s",
            vehicle.vehicleType, math.floor(descentTime)), 10)

    -- Unload from transport — vehicle will be re-spawned at landing position.
    -- State is set to WAITING (not DELIVERED) so the vehicle can be reloaded after landing.
    local spawnData = vehicle.spawnData
    vehicle:setState(CTLDVehicle.STATE.WAITING)
    vehicle.loadTransportName = nil
    vehicle.loadMethod        = nil
    self:_updateVehicleCargo(transport:getName())

    local dropData = {
        type          = "vehicle",
        unitName      = vehicle.vehicleType,
        dropPosition  = dropPos,
        landPositions = { landPos },
        altitude      = altAGL,
        descentTime   = descentTime,
        transport     = transport,
        player        = playerObj.unitName,
    }
    self._parachuteEffect:onStart(dropData)

    EventDispatcher.getInstance():publish("OnVehicleParachuting", {
        vehicle              = vehicle,
        transport            = transport:getName(),
        player               = playerObj.unitName,
        altitude             = altAGL,
        dropPosition         = dropPos,
        estimatedLandingPos  = landPos,
        estimatedLandingTime = timer.getAbsTime() + descentTime,
        timestamp            = timer.getAbsTime(),
    })

    local _vehicle       = vehicle
    local _landPos       = landPos
    local _dropData      = dropData
    local _spawnData     = spawnData
    local _transportName = transport:getName()
    ctld.scheduler.schedule(function()
        -- Spawn vehicle at computed landing position
        local spawnPos = { x = _landPos.x, y = _landPos.y, z = _landPos.z }
        if _spawnData then
            self:spawnVehicleAt(_spawnData, spawnPos)
            -- It has landed: it acts on its own, as in v1 (ADR 0029).
            if _spawnData.groupName then
                CTLDTroopManager.getInstance():_orderDropped(_spawnData.groupName, spawnPos,
                    _spawnData.coalitionId or transport:getCoalition(), nil)
            end
        end

        -- Resume JTAC lasing if this vehicle is a registered JTAC (was set IN_TRANSIT on load).
        local gname = _spawnData and _spawnData.groupName
        if gname then
            local jtacMgr = CTLDJTACManager.getInstance()
            if jtacMgr.jtacs and jtacMgr.jtacs[gname] then
                jtacMgr:resumeJTAC(gname)
            end
        end

        self._parachuteEffect:onLanded(_dropData)

        EventDispatcher.getInstance():publish("OnVehicleParachuteLanded", {
            vehicle       = _vehicle,
            position      = _landPos,
            transport     = _transportName,
            player        = playerObj.unitName,
            startAltitude = altAGL,
            timestamp     = timer.getAbsTime(),
        })
    end, {}, timer.getTime() + descentTime)
end

--- Low-level ground unit factory.
-- Calls ctld.utils.spawnFromDescriptor (GROUND) and publishes OnGroundUnitSpawned so that
-- nearby Pack Vehicle menus refresh automatically.
-- @param spawnData  table  { vehicleType, groupName, unitName, coalitionId, country }
-- @param position   vec3   world position {x, y, z}
function CTLDVehicleSpawner:_spawnGroundUnit(spawnData, position)
    if not spawnData then return end
    local cId     = spawnData.country or spawnData.countryId
        or ctld.utils.resolveCountryId(spawnData.coalitionId or coalition.side.BLUE)
    local unitDef = {
        name    = spawnData.groupName or (spawnData.vehicleType .. "_spawn_" .. timer.getAbsTime()),
        task    = "Ground Nothing",
        units   = {{
            type    = spawnData.vehicleType,
            name    = spawnData.unitName or spawnData.vehicleType,
            x       = position.x,
            y       = position.z,
            heading = 0,
            playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive(),
        }},
    }
    local ok, err = ctld.utils.spawnFromDescriptor(nil, cId, unitDef)
    if not ok then
        ctld.utils.log("WARNING", "CTLDVehicleSpawner:_spawnGroundUnit - spawnFromDescriptor failed: " .. tostring(err))
        return
    end
    EventDispatcher.getInstance():publish("OnGroundUnitSpawned", {
        vehicleType = spawnData.vehicleType,
        position    = position,
        coalitionId = spawnData.coalitionId or 2,
        timestamp   = timer.getAbsTime(),
    })
end

--- Spawn a vehicle at an explicit world position (used by unpack and parachute drop).
-- @param spawnData  table   vehicle spawn descriptor
-- @param position   vec3    world position {x, y, z}
function CTLDVehicleSpawner:spawnVehicleAt(spawnData, position)
    self:_spawnGroundUnit(spawnData, position)
end

--- Refresh Pack Vehicle and Load Vehicle menus for all players within
-- maximumDistancePackableUnitsSearch of a position.
-- @param position vec3
function CTLDVehicleSpawner:_refreshNearbyPackPlayers(position)
    if not position then return end
    local maxDist = ctld.gs("maximumDistancePackableUnitsSearch")
    local pm      = CTLDPlayerManager.getInstance()
    for unitName in pairs(pm._players) do
        local unit = Unit.getByName(unitName)
        if unit and unit:isExist() then
            if ctld.utils.getDistance("_refreshNearbyPackPlayers", unit:getPoint(), position) <= maxDist then
                self:refreshPackSectionForUnit(unitName)
                self:refreshLoadSectionForUnit(unitName)
            end
        end
    end
end

-- ============================================================
-- F10 Menu section
-- ============================================================

-- ============================================================
-- Pack Vehicle
-- ============================================================

--- Detect inAir→landed transition for each player and refresh their menu.
-- Mirrors ctld.updatePackMenuOnlanding; called every 3 s from init timer.
function CTLDVehicleSpawner:_checkPackingLanding()
    if ctld.gs("enablePackingVehicles") ~= true then return end
    local players = CTLDPlayerManager.getInstance()._players
    for unitName, _ in pairs(players) do
        local unit = Unit.getByName(unitName)
        if unit and unit:isExist() then
            local inAirNow = ctld.utils.inAir(unit)
            if self._prevInAir[unitName] == true and not inAirNow then
                -- Rescan packable / loadable vehicles before rebuilding DCS menu.
                self:refreshPackSectionForUnit(unitName)
                self:refreshLoadSectionForUnit(unitName)
                CTLDPlayerManager.getInstance():refreshForUnit(unitName)
            end
            self._prevInAir[unitName] = inAirNow
        else
            self._prevInAir[unitName] = nil
        end
    end
end

--- Periodic hint: send "Land to load vehicles" when a canCarryVehicles player hovers
-- between 3 m and maximumHoverHeight above a WAITING vehicle.
-- Called every 5 s; per-player cooldown of 30 s.
function CTLDVehicleSpawner:_checkVehicleHoverHint()
    local now      = timer.getTime()
    local cooldown = 30
    local minH     = 3.0
    local maxH     = ctld.gs("maximumHoverHeight")
    local maxDist  = 5.0  -- tight horizontal window for hover detection (m)
    local players  = CTLDPlayerManager.getInstance()._players

    for unitName, playerObj in pairs(players) do
        if playerObj.canCarryVehicles then
            local unit = Unit.getByName(unitName)
            if unit and unit:isExist() and ctld.utils.inAir(unit) then
                local lastHint = self._hoverHintSent[unitName] or 0
                if (now - lastHint) >= cooldown then
                    local tPos = unit:getPoint()
                    for _, veh in pairs(self._vehicles) do
                        if veh:getState() == CTLDVehicle.STATE.WAITING
                            and veh.unit and veh.unit:isExist() then
                            local vPos  = veh.unit:getPoint()
                            local dist2d = ctld.utils.getDistance(
                                "CTLDVehicleSpawner:_checkVehicleHoverHint", tPos, vPos)
                            local altDiff = tPos.y - vPos.y
                            if dist2d <= maxDist and altDiff >= minH and altDiff <= maxH then
                                self._hoverHintSent[unitName] = now
                                trigger.action.outTextForGroup(playerObj.groupId,
                                    ctld.tr("Land to load vehicles"), 8)
                                break
                            end
                        end
                    end
                end
            end
        end
    end
end

--- Return packable vehicles within maximumDistancePackableUnitsSearch of a transport.
-- Only considers CTLD-managed vehicles in WAITING state — not arbitrary coalition ground units.
-- This prevents scene props (guards, workers) from polluting the Pack Vehicle menu.
-- @param transport DCS Unit
-- @return table  array of { unitName (string), descriptor (table) }
function CTLDVehicleSpawner:findPackableVehicles(transport)
    local maxDist = ctld.gs("maximumDistancePackableUnitsSearch")
    local tPos    = transport:getPoint()
    local result  = {}

    for _, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.WAITING then
            local uName = veh.spawnData and veh.spawnData.unitName
            if uName then
                local liveRef = Unit.getByName(uName)
                if liveRef and liveRef:isExist() and liveRef:getCoalition() == transport:getCoalition() then
                    local dist = ctld.utils.getDistance(
                        "CTLDVehicleSpawner:findPackableVehicles", tPos, liveRef:getPoint())
                    if dist <= maxDist then
                        local descriptor = CTLDCrateManager.getInstance()
                            :findDescriptorByUnitType(liveRef:getTypeName())
                        if descriptor then
                            table.insert(result, { unitName = uName, descriptor = descriptor })
                        end
                    end
                end
            end
        end
    end
    return result
end

--- Pack a vehicle back into crate(s).
-- Destroys the vehicle DCS unit and spawns cratesRequired static crates near the transport.
-- Front sector (heli) or rear sector (C-130, native cargo capable).
-- Publishes OnVehiclePacked and refreshes the player menu.
-- @param transportUnitName  string
-- @param packableUnitName   string
-- @param playerObj          table  { groupId, unitName, coalition }
function CTLDVehicleSpawner:packVehicle(transportUnitName, packableUnitName, playerObj)
    local transport = Unit.getByName(transportUnitName)
    if not (transport and transport:isExist()) then
        ctld.utils.log("WARNING", "CTLDVehicleSpawner:packVehicle - transport not found: "
            .. tostring(transportUnitName))
        return
    end

    local packableUnit = Unit.getByName(packableUnitName)
    if not (packableUnit and packableUnit:isExist()) then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("Vehicle no longer exists."), 8)
        return
    end

    if packableUnit:getCoalition() ~= transport:getCoalition() then
        ctld.utils.log("WARNING", "CTLDVehicleSpawner:packVehicle - enemy vehicle refused: "
            .. tostring(packableUnitName))
        return
    end

    local descriptor = CTLDCrateManager.getInstance()
        :findDescriptorByUnitType(packableUnit:getTypeName())
    if not descriptor then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("Cannot pack this vehicle type."), 8)
        return
    end

    local cratesReq    = descriptor.cratesRequired or 1
    local coa          = transport:getCoalition()
    local packPos      = packableUnit:getPoint()   -- capture before destroy

    -- Create the crates first, in a straight line; spawnCratesAligned picks a random axis within the front
    -- sector (standard) or rear sector (native-cargo-capable). The vehicle is destroyed only once they all
    -- exist (ADR 0028): a DCS refusal leaves it where it was.
    local descriptors = {}
    for _ = 1, cratesReq do table.insert(descriptors, descriptor) end
    local crates, created = CTLDCrateManager.getInstance():spawnCratesAllOrNothing(
        descriptors, transport, coa,
        playerObj and playerObj.unitName or nil,
        CTLDCrate.SPAWN_METHOD.VEHICLE_PACK)
    if not crates then
        ctld.utils.log("ERROR", "packVehicle: '%s' kept, only %d of %d crates could be created (unit=%s)",
            tostring(descriptor.desc), created or 0, cratesReq, tostring(transportUnitName))
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("Pack failed: the crates could not be created."), 10)
        return
    end

    -- Silently deregister JTAC before destroy to prevent false OnJTACDead event.
    local packGroup = packableUnit:getGroup()
    -- A group that keeps other vehicles keeps its JTAC.
    if packGroup then
        local keeps = false
        for _, other in ipairs(packGroup.getUnits and packGroup:getUnits() or {}) do
            if other:isExist() and other:getName() ~= packableUnitName
                and not self:hasLeftGroup(other:getName()) then
                keeps = true
            end
        end
        if not keeps then CTLDJTACManager.getInstance():deregisterJTAC(packGroup:getName()) end
    end

    packableUnit:destroy()
    EventDispatcher.getInstance():publish("OnGroundUnitRemoved", {
        vehicleType = packableUnit:getTypeName(),
        position    = packPos,
        reason      = "packed",
        timestamp   = timer.getAbsTime(),
    })

    trigger.action.outTextForGroup(playerObj.groupId,
        ctld.tr("%1 packed into %2 crate(s).", descriptor.desc, #crates), 10)

    EventDispatcher.getInstance():publish("OnVehiclePacked", {
        vehicleType  = packableUnit:getTypeName(),
        descriptor   = descriptor,
        transport    = transportUnitName,
        player       = playerObj and playerObj.unitName or nil,
        cratesSpawned = #crates,
        timestamp    = timer.getAbsTime(),
    })

    -- Defer menu rebuild by one frame: coalition.getGroups() has a 1-frame lag after
    -- unit:destroy(), so a same-tick rebuild would still find the (now dead) unit and
    -- re-add it to the Pack Vehicle menu, causing a "Vehicle no longer exists" error
    -- when the player clicks it later.
    local _tName = transportUnitName
    ctld.scheduler.schedule(function()
        CTLDPlayerManager.getInstance():refreshForUnit(_tName)
    end, nil, timer.getTime())
end

--- Delegates to CTLDCrateManager:refreshPackEquiptSection for a single player by unit name.
-- @param unitName string
function CTLDVehicleSpawner:refreshPackSectionForUnit(unitName)
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if playerObj then
        CTLDCrateManager.getInstance():refreshPackEquiptSection(playerObj)
    end
end

--- Delegates to CTLDCrateManager:refreshPackEquiptSection (unified Pack Equipt menu).
-- @param playerObj CTLDPlayer
function CTLDVehicleSpawner:refreshPackSection(playerObj)
    CTLDCrateManager.getInstance():refreshPackEquiptSection(playerObj)
end

-- ============================================================
-- GAP-1 — Load / Unload vehicle via menu
-- ============================================================

--- Return loadable (WAITING) vehicles within maximumDistancePackableUnitsSearch of a transport.
-- Performs a lazy unit-reference resolution for vehicles registered before their DCS group
-- was fully available (coalition.addGroup has a 1-frame delay before Group.getByName works).
-- @param transport DCS Unit
-- @return table  array of CTLDVehicle
--- Returns true if vehicleType is in the loadable list for transportTypeName + coalition.
-- @param vehicleType       string   DCS unit type name
-- @param transportTypeName string   transport unit type
-- @param coalition         number   1=RED 2=BLUE
-- @return bool
function CTLDVehicleSpawner:_isTypeLoadable(vehicleType, transportTypeName, coalition)
    local caps = (ctld.gs("capabilitiesByType") or {})[transportTypeName]
    if not (caps and caps.canTransportWholeVehicle) then return false end
    local list = (coalition == 1) and caps.loadableVehiclesRED or caps.loadableVehiclesBLUE
    if not list then return false end
    for _, t in ipairs(list) do
        if t == vehicleType then return true end
    end
    return false
end

--- Return WAITING vehicles that this transport can load (whole-vehicle method).
-- Filters: distance <= maximumDistancePackableUnitsSearch
--          + same coalition as transport (GAP-Q1)
--          + vehicleType in loadableVehiclesRED/BLUE for this transport (GAP-Q2)
-- Returns {} immediately if canTransportWholeVehicle is not set for this transport.
function CTLDVehicleSpawner:findLoadableVehicles(transport)
    local tTypeName = transport:getTypeName()
    local tCoa      = transport:getCoalition()
    local caps      = (ctld.gs("capabilitiesByType") or {})[tTypeName]
    if not (caps and caps.canTransportWholeVehicle) then return {} end

    local maxDist = ctld.gs("maximumDistancePackableUnitsSearch")
    local tPos    = transport:getPoint()
    local result  = {}
    for id, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.WAITING then
            -- Coalition filter (GAP-Q1) -- proceed only when not the wrong coalition
            if (not veh.spawnData) or veh.spawnData.coalitionId == tCoa then
                -- Lazy resolve: unit ref may be nil if registered before DCS group was ready.
                if not veh.unit and veh.spawnData and veh.spawnData.groupName then
                    local g = Group.getByName(veh.spawnData.groupName)
                    local u = g and g:getUnit(1) or nil
                    if u and u:isExist() then
                        veh.unit = u
                        self._unitToVehicle[u:getName()] = id
                    end
                end
                if veh.unit and veh.unit:isExist() then
                    -- Type filter (GAP-Q2)
                    if self:_isTypeLoadable(veh.vehicleType, tTypeName, tCoa) then
                        local dist = ctld.utils.getDistance(
                            "CTLDVehicleSpawner:findLoadableVehicles", tPos, veh.unit:getPoint())
                        if dist <= maxDist then
                            table.insert(result, veh)
                        end
                    end
                end
            end
        end
    end
    return result
end

--- Return vehicles currently LOADED on a transport (by unit name).
-- @param transport DCS Unit
-- @return table  array of CTLDVehicle
function CTLDVehicleSpawner:findLoadedVehicles(transport)
    local tName  = transport:getName()
    local result = {}
    for _, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.LOADED
            and veh.loadTransportName == tName then
            table.insert(result, veh)
        end
    end
    return result
end

--- Return vehicles LOADED on a transport in virtual carry (held by CTLD through its F10 menu).
-- Native-carry vehicles (loadMethod "dcs_native") are excluded: DCS still holds their live unit,
-- so offering them to the F10 unload / parachute entries would spawn a duplicate.
-- @param transport DCS Unit
-- @return table  array of CTLDVehicle
function CTLDVehicleSpawner:findVirtualCarryVehicles(transport)
    local result = {}
    for _, veh in ipairs(self:findLoadedVehicles(transport)) do
        if veh.loadMethod ~= "dcs_native" then
            table.insert(result, veh)
        end
    end
    return result
end

--- A vehicle that appears aboard a transport without ever standing on the ground (script loading, as in v1).
-- @param transport   DCS Unit
-- @param vehicleType string  DCS type name
function CTLDVehicleSpawner:_createAboard(transport, vehicleType)
    self._vehicleCount = self._vehicleCount + 1
    local id   = string.format("veh_%d", self._vehicleCount)
    local name = string.format("CTLD_VEH_%s_%s", vehicleType, id):gsub("[%s/\\]", "_")
    local vehicle = CTLDVehicle:new({
        id          = id,
        vehicleType = vehicleType,
        spawner     = transport,
        spawnData   = { groupName = name, unitName = name, vehicleType = vehicleType,
                        countryId = transport:getCountry(), coalitionId = transport:getCoalition() },
    })
    vehicle.loadMethod        = "menu_ctld"
    vehicle.loadTransportName = transport:getName()
    vehicle.loadTransport     = transport
    vehicle.loadTime          = timer.getTime()
    vehicle:setState(CTLDVehicle.STATE.LOADED)
    self._vehicles[id] = vehicle
    self:_updateVehicleCargo(transport:getName())
    EventDispatcher.getInstance():publish("OnVehicleLoaded", {
        vehicleId = id, ctldVehicleObject = vehicle, vehicleType = vehicleType, transportUnitObject = transport,
        method = "menu_ctld", spawnMethod = "request_vehicle", position = transport:getPoint(),
        transportPosition = transport:getPoint(), timestamp = timer.getAbsTime(),
    })
    ctld.utils.log("INFO", "CTLDVehicleSpawner: %s id=%s created aboard %s", vehicleType, id, transport:getName())
end

--- Script loading of vehicles (ctld.loadTransport, ctld.preLoadTransport). Each wanted type must be one the aircraft
-- carries, within its capacity; what cannot be loaded is logged and skipped, the rest is loaded.
-- @param transport DCS Unit
-- @param wanted    table|nil  DCS type names; nil: what stands nearby, then the first types of the aircraft's list,
--   up to its capacity
-- @param create    function|nil  asked once before the first creation: may a vehicle be created aboard?
-- @param takeNearby boolean  take a matching vehicle standing nearby before creating one
-- @return number  vehicles loaded
function CTLDVehicleSpawner:loadForScript(transport, wanted, create, takeNearby)
    local tName, tType, coa = transport:getName(), transport:getTypeName(), transport:getCoalition()
    local caps = (ctld.gs("capabilitiesByType") or {})[tType]
    if not (caps and caps.canTransportWholeVehicle) then
        ctld.utils.log("INFO", "script loading: %s (%s) carries no vehicle", tName, tType)
        return 0
    end
    local max = caps.maxWholeVehiclesOnboard or 1
    local function nearby(vehicleType) -- loadable vehicles standing nearby, nearest first
        local found, dist = {}, {}
        for _, veh in ipairs(takeNearby and self:findLoadableVehicles(transport) or {}) do
            if not vehicleType or veh.vehicleType == vehicleType then
                found[#found + 1] = veh
                dist[veh] = ctld.utils.getDistance("loadForScript", transport:getPoint(), veh.unit:getPoint())
            end
        end
        table.sort(found, function(a, b) return dist[a] < dist[b] end)
        return found
    end

    local taken = 0
    if not wanted then
        -- Without a list, what lies on the ground comes first, whatever its type, as in v1.
        for _, veh in ipairs(nearby()) do
            if #self:findLoadedVehicles(transport) >= max then break end
            self:loadVehicle(veh, transport, nil, "menu_ctld")
            taken = taken + 1
        end
        wanted = {}
        local list = (coa == 1) and caps.loadableVehiclesRED or caps.loadableVehiclesBLUE
        for i = 1, max - #self:findLoadedVehicles(transport) do wanted[#wanted + 1] = list and list[i] end
        if #wanted == 0 and taken == 0 then
            ctld.utils.log("INFO", "script loading: %s is full or has no loadable vehicle type", tName)
        end
    end

    local loaded, allowed = taken, nil
    for _, vehicleType in ipairs(wanted) do
        if not self:_isTypeLoadable(vehicleType, tType, coa) then
            ctld.utils.log("WARN", "script loading: %s cannot carry '%s'", tName, tostring(vehicleType))
        elseif #self:findLoadedVehicles(transport) >= max then
            ctld.utils.log("WARN", "script loading: %s is full (%d), '%s' left out", tName, max, vehicleType)
        else
            local nearest = nearby(vehicleType)[1]
            if nearest then
                self:loadVehicle(nearest, transport, nil, "menu_ctld")
                loaded = loaded + 1
            else
                if allowed == nil then allowed = create ~= nil and create() == true end
                if allowed then
                    self:_createAboard(transport, vehicleType)
                    loaded = loaded + 1
                else
                    ctld.utils.log("WARN", "script loading: no '%s' for %s, neither nearby nor from a pickup zone",
                        vehicleType, tName)
                end
            end
        end
    end
    return loaded
end

--- A vehicle given back to the base it came from: it leaves the aircraft and no longer exists.
function CTLDVehicleSpawner:_returnToBase(vehicle, transport)
    local gname   = vehicle.spawnData and vehicle.spawnData.groupName
    local jtacMgr = CTLDJTACManager.getInstance()
    if gname and jtacMgr.jtacs and jtacMgr.jtacs[gname] then
        if not _sharesRole(vehicle) then
            jtacMgr:deregisterJTAC(gname)
        elseif _groupStaysOnGround(vehicle) then
            jtacMgr:resumeJTAC(gname)
        end
    end
    self._vehicles[vehicle.id] = nil
    EventDispatcher.getInstance():publish("OnVehicleUnloaded", {
        vehicleId = vehicle.id, ctldVehicleObject = vehicle, vehicleType = vehicle.vehicleType,
        transportUnitObject = transport, method = "menu_ctld", spawnMethod = "request_vehicle",
        returnedToBase = true, position = transport:getPoint(), timestamp = timer.getAbsTime(),
    })
    ctld.utils.log("INFO", "CTLDVehicleSpawner: %s id=%s returned to base by %s", vehicle.vehicleType, vehicle.id,
        transport:getName())
end

--- Script unloading of vehicles (ctld.unloadTransport). Vehicles carried by DCS cargo are left to DCS.
-- @param transport  DCS Unit
-- @param wanted     table|nil  DCS type names, one vehicle per item; nil: every vehicle aboard
-- @param zone       CTLDTroopZone|nil  pickup zone the aircraft stands in: the vehicles go back to the base
-- @param inAir      boolean  nothing is set down in flight
-- @return number  vehicles unloaded
function CTLDVehicleSpawner:unloadForScript(transport, wanted, zone, inAir)
    local tName  = transport:getName()
    local aboard = self:findVirtualCarryVehicles(transport)
    table.sort(aboard, function(a, b) return a.id < b.id end)

    local picked = aboard
    if wanted then
        picked = {}
        local used = {}
        for _, vehicleType in ipairs(wanted) do
            local found = false
            for i, veh in ipairs(aboard) do
                if not used[i] and veh.vehicleType == vehicleType then
                    used[i], found = true, true
                    picked[#picked + 1] = veh
                    break
                end
            end
            if not found then
                ctld.utils.log("INFO", "script unloading: no '%s' aboard %s", tostring(vehicleType), tName)
            end
        end
    end
    if #picked == 0 then return 0 end

    if zone then
        local pObj = CTLDPlayerManager.getInstance()._players[tName]
        for _, veh in ipairs(picked) do
            self:_returnToBase(veh, transport)
            if pObj then
                trigger.action.outTextForGroup(pObj.groupId,
                    ctld.tr("Vehicle returned to base: %1.", veh.vehicleType), 8)
            end
        end
        -- One stock for the whole load, as taken; a zone counting soldiers was not debited.
        if zone.countsGroups then zone:restoreStock(1) end
        self:_updateVehicleCargo(tName)
    elseif inAir then
        ctld.utils.log("WARN", "script unloading: %s is in the air, vehicles stay aboard", tName)
        return 0
    else
        -- An AI transport drops behind, out of its take-off path, as at a drop-off zone.
        local player = transport:getPlayerName()
        local rear   = not player or player == ""
        for i, veh in ipairs(picked) do
            self:unloadVehicle(veh, transport, nil, "menu_ctld", rear, (i - 1) * 10)
        end
    end
    return #picked
end

--- Returns total weight of CTLD-loaded (menu_ctld) vehicles on a transport.
--- dcs_native vehicles are excluded: DCS manages their physical weight.
--- @param transportUnitName string
--- @return number  kg
function CTLDVehicleSpawner:getLoadedVehicleWeight(transportUnitName)
    local weights = ctld.gs("groundVehicleWeights") or {}
    local total   = 0
    for _, veh in pairs(self._vehicles) do
        if veh:getState() == CTLDVehicle.STATE.LOADED
            and veh.loadTransportName == transportUnitName
            and veh.loadMethod == "menu_ctld" then
            total = total + (weights[veh.vehicleType] or ctld.gs("defaultVehicleWeight"))
        end
    end
    return total
end

--- Updates DCS internal cargo weight for a transport.
--- Delegates to ctld.utils.updateTransportWeight to aggregate all cargo sources
--- (troops + crates + vehicles) into a single setUnitInternalCargo call.
--- @param transportUnitName string
function CTLDVehicleSpawner:_updateVehicleCargo(transportUnitName)
    ctld.utils.updateTransportWeight(transportUnitName)
end

--- Rebuild the "Load / Extract Vehicles" dynamic submenu for playerObj.
-- Transport must be landed; lists nearby WAITING vehicles.
-- @param playerObj CTLDPlayer
function CTLDVehicleSpawner:refreshLoadSection(playerObj)
    if not playerObj.canCarryVehicles then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root    = CTLDPlayerManager.menuRoot(playerObj)
    local vehSub  = ctld.tr("Vehicle Commands")
    local loadSub = ctld.tr("Load / Extract Vehicles")

    menu:clearBranch({ root, vehSub, loadSub })

    local transport = Unit.getByName(playerObj.unitName)
    if not (transport and transport:isExist()) or ctld.utils.inAir(transport) then
        menu:setBranchEnabled({ root, vehSub, loadSub }, false)
        menu:refresh()
        return
    end
    menu:setBranchEnabled({ root, vehSub, loadSub }, true)

    local loadable = self:findLoadableVehicles(transport)
    if #loadable == 0 then
        menu:addCommand({ root, vehSub, loadSub },
            ctld.tr("No vehicles nearby"), function() end, {})
    else
        for _, veh in ipairs(loadable) do
            local desc  = CTLDCrateManager.getInstance():findDescriptorByUnitType(veh.vehicleType)
            local label = desc and desc.desc or veh.vehicleType
            menu:addCommand({ root, vehSub, loadSub }, label,
                function(arg)
                    local t = Unit.getByName(arg.unitName)
                    if not (t and t:isExist()) then return end
                    if ctld.utils.inAir(t) then
                        trigger.action.outTextForGroup(arg.groupId,
                            ctld.tr("Land to load vehicles"), 8)
                        return
                    end
                    local v = CTLDVehicleSpawner.getInstance()._vehicles[arg.vehicleId]
                    if not v or v:getState() ~= CTLDVehicle.STATE.WAITING then
                        trigger.action.outTextForGroup(arg.groupId,
                            ctld.tr("Vehicle no longer available."), 8)
                        return
                    end
                    CTLDVehicleSpawner.getInstance():loadVehicle(v, t, arg.unitName, "menu_ctld")
                    CTLDPlayerManager.getInstance():refreshForUnit(arg.unitName)
                end,
                { unitName  = playerObj.unitName,
                  groupId   = playerObj.groupId,
                  vehicleId = veh.id,
                  coalition = playerObj.coalition })
        end
    end
    menu:refresh()
end

--- Rebuild the "Unload Vehicles" dynamic submenu for playerObj.
-- Hidden entirely when no vehicle is loaded; shows "Land to unload" when in air + loaded;
-- shows the vehicle list when on the ground + loaded.
-- @param playerObj CTLDPlayer
function CTLDVehicleSpawner:refreshUnloadSection(playerObj)
    if not playerObj.canCarryVehicles then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root      = CTLDPlayerManager.menuRoot(playerObj)
    local vehSub    = ctld.tr("Vehicle Commands")
    local unloadSub = ctld.tr("Unload Vehicles")

    menu:clearBranch({ root, vehSub, unloadSub })

    local transport = Unit.getByName(playerObj.unitName)
    local inAir     = (transport and transport:isExist()) and ctld.utils.inAir(transport) or false
    local loaded    = (transport and transport:isExist()) and self:findVirtualCarryVehicles(transport) or {}

    if #loaded == 0 then
        -- No vehicle loaded: hide the entire submenu
        menu:setBranchEnabled({ root, vehSub, unloadSub }, false)
        menu:refresh()
        return
    end

    menu:setBranchEnabled({ root, vehSub, unloadSub }, true)

    if inAir then
        menu:addCommand({ root, vehSub, unloadSub },
            ctld.tr("Land to unload vehicles"), function() end, {})
    else
        for _, veh in ipairs(loaded) do
            local desc  = CTLDCrateManager.getInstance():findDescriptorByUnitType(veh.vehicleType)
            local label = desc and desc.desc or veh.vehicleType
            menu:addCommand({ root, vehSub, unloadSub }, label,
                function(arg)
                    local t = Unit.getByName(arg.unitName)
                    if not (t and t:isExist()) then return end
                    local v = CTLDVehicleSpawner.getInstance()._vehicles[arg.vehicleId]
                    if not v or v:getState() ~= CTLDVehicle.STATE.LOADED then
                        trigger.action.outTextForGroup(arg.groupId,
                            ctld.tr("Vehicle no longer loaded."), 8)
                        return
                    end
                    CTLDVehicleSpawner.getInstance():unloadVehicle(v, t, arg.unitName, "menu_ctld")
                    CTLDPlayerManager.getInstance():refreshForUnit(arg.unitName)
                end,
                { unitName  = playerObj.unitName,
                  groupId   = playerObj.groupId,
                  vehicleId = veh.id,
                  coalition = playerObj.coalition })
        end
    end
    menu:refresh()
end

--- Refresh the "Load / Extract Vehicles" submenu for a player by unit name.
-- @param unitName string
function CTLDVehicleSpawner:refreshLoadSectionForUnit(unitName)
    ctld.utils.log("INFO", string.format("CTLDVehicleSpawner:refreshLoadSectionForUnit unitName=%s", unitName))
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if playerObj then self:refreshLoadSection(playerObj) end
end

--- Refresh the "Unload Vehicles" submenu for a player by unit name.
-- @param unitName string
function CTLDVehicleSpawner:refreshUnloadSectionForUnit(unitName)
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if playerObj then self:refreshUnloadSection(playerObj) end
end

--- Refresh "Parachute Vehicle" visibility: shown only when in air + vehicle loaded.
-- @param playerObj CTLDPlayer
function CTLDVehicleSpawner:refreshParachuteVehicleSection(playerObj)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.canCarryVehicles and caps and caps.canParachuteDrop and ctld.gs("enableParachuteDrop")) then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root   = CTLDPlayerManager.menuRoot(playerObj)
    local vehSub = ctld.tr("Vehicle Commands")

    local transport = Unit.getByName(playerObj.unitName)
    local inAir     = transport and transport:isExist() and ctld.utils.inAir(transport) or false
    local loaded    = (transport and transport:isExist()) and self:findVirtualCarryVehicles(transport) or {}

    menu:setBranchEnabled({ root, vehSub, ctld.tr("Parachute Vehicle") }, inAir and #loaded > 0)
    menu:refresh()
end

--- Refresh all Vehicle Commands submenus (load, unload, parachute) for a player.
-- @param playerObj CTLDPlayer
function CTLDVehicleSpawner:refreshVehicleMenuSections(playerObj)
    self:refreshLoadSection(playerObj)
    self:refreshUnloadSection(playerObj)
    self:refreshParachuteVehicleSection(playerObj)
end

--- Refresh all Vehicle Commands submenus for a player identified by unit name.
-- @param unitName string
function CTLDVehicleSpawner:refreshVehicleMenuSectionsForUnit(unitName)
    local playerObj = CTLDPlayerManager.getInstance()._players[unitName]
    if playerObj then self:refreshVehicleMenuSections(playerObj) end
end

--- Build the "Vehicle Commands" F10 submenu for a player.
-- Added only when the unit can carry vehicles (canCarryVehicles = true).
-- @param playerObj CTLDPlayer
-- @param menu      ctld.Menu
function CTLDVehicleSpawner:buildMenuSection(playerObj, menu)
    if not playerObj.canCarryVehicles then return end

    local root   = CTLDPlayerManager.menuRoot(playerObj)
    local vehSub = ctld.tr("Vehicle Commands")
    menu:addSubMenu({ root }, vehSub, { order = 30 })

    -- Dynamic load submenu (rebuilt by refreshLoadSection)
    menu:addSubMenu({ root, vehSub }, ctld.tr("Load / Extract Vehicles"))
    self:refreshLoadSection(playerObj)

    -- Dynamic unload submenu (rebuilt by refreshUnloadSection)
    menu:addSubMenu({ root, vehSub }, ctld.tr("Unload Vehicles"))
    self:refreshUnloadSection(playerObj)

    -- Parachute Vehicle: only if canParachuteDrop=true for this unit type.
    -- Created disabled; refreshParachuteVehicleSection enables it only when in air + vehicle loaded.
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if caps and caps.canParachuteDrop and ctld.gs("enableParachuteDrop") then
        menu:addCommand({ root, vehSub }, ctld.tr("Parachute Vehicle"),
            function(arg)
                local transport = Unit.getByName(arg.unitName)
                if not transport then return end
                CTLDVehicleSpawner.getInstance():parachuteVehicle(transport, nil, arg)
            end,
            { unitName = playerObj.unitName, groupId = playerObj.groupId,
              coalition = playerObj.coalition })
        menu:setBranchEnabled({ root, vehSub, ctld.tr("Parachute Vehicle") }, false)
        -- The menu may be rebuilt in flight (a pilot of the same group joining or leaving).
        self:refreshParachuteVehicleSection(playerObj)
    end
end

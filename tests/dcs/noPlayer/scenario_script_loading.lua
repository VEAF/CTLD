---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_script_loading.lua
-- CTLD — ctld.loadTransport / preLoadTransport put vehicles aboard again and take back what stands nearby first,
--   as in v1. A spawned CH-47 stands for the transport, far from every player. About 5 seconds.
--
-- Return contract: "[SCN-SCRIPTLOAD] STARTED" then "[SCN-SCRIPTLOAD] PASS <p>/<t>" | "... FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-SCRIPTLOAD
-- @version   1.0 — 2026-12-30
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_SCRIPTLOAD_RESULT = "[SCN-SCRIPTLOAD] ABORT: CTLD not initialized"
    return _SCN_SCRIPTLOAD_RESULT
end

local TAG = "[SCN-SCRIPTLOAD]"
local tm, vs = CTLDTroopManager.getInstance(), CTLDVehicleSpawner.getInstance()
local passed, failures, cleanup = 0, {}, {}
local NAME = "scnSL_heli"
local zm = CTLDZoneManager.getInstance()
local origZone = zm.getTroopZoneForUnit
local caps = ctld.gs("capabilitiesByType")["CH-47Fbl1"]
local origCaps = {}

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function aboard(unit)
    local t = {}
    for _, v in ipairs(vs:findLoadedVehicles(unit)) do t[#t + 1] = v.vehicleType end
    table.sort(t)
    return table.concat(t, ", ")
end

local ok, err = pcall(function()
    assert(caps, "no capabilities for CH-47Fbl1")
    for _, k in ipairs({ "canTransportWholeVehicle", "maxWholeVehiclesOnboard", "loadableVehiclesBLUE" }) do
        origCaps[k] = caps[k]
    end
    caps.canTransportWholeVehicle, caps.maxWholeVehiclesOnboard = true, 2
    caps.loadableVehiclesBLUE = { "M1043 HMMWV Armament", "Hummer" }

    local x, z = -323000, 634105
    coalition.addGroup(country.id.USA, Group.Category.HELICOPTER, { name = NAME, task = "Transport", units = {
        { name = NAME, type = "CH-47Fbl1", x = x, y = z, alt = land.getHeight({ x = x, y = z }), alt_type = "BARO",
          speed = 0, heading = 0, skill = "Average", payload = {} } },
        route = { points = { { x = x, y = z, alt = land.getHeight({ x = x, y = z }), type = "TakeOffGround",
          action = "From Ground Area", speed = 0 } } } })
    local heli = Unit.getByName(NAME)
    assert(heli, "transport not spawned")
    cleanup[#cleanup + 1] = function() heli:destroy() end

    local stock, inZone = 3, true
    zm.getTroopZoneForUnit = function(self, unitName)
        if unitName ~= NAME then return origZone(self, unitName) end
        if not inZone then return nil end
        return { active = true, coalition = 0, countsGroups = true, hasPickup = function() return true end,
                 consumeStock = function(_, n) stock = stock - n return true end }
    end

    local near = vs:spawnVehicleAt({ groupName = "scnSL_veh", unitName = "scnSL_veh", vehicleType = "Hummer",
        countryId = country.id.USA, coalitionId = coalition.side.BLUE }, { x = x + 40, y = 0, z = z })
    vs:registerJTACVehicle("scnSL_veh", "Hummer", heli, nil)

    local v = vs:loadForScript(heli, { "Hummer", "M1043 HMMWV Armament", "Hummer" }, function()
        stock = stock - 1 return true end, true)
    check("A", "two vehicles aboard, the third left out", v == 2 and aboard(heli) == "Hummer, M1043 HMMWV Armament",
        v .. " " .. aboard(heli))
    -- DCS removes the destroyed unit later: the record says which vehicle was taken.
    local fromGround = false
    for _, veh in ipairs(vs:findLoadedVehicles(heli)) do
        if veh.spawnData.groupName == "scnSL_veh" then fromGround = true end
    end
    check("B", "the Hummer standing nearby is taken from the ground", fromGround)
    check("C", "one stock for the vehicle created", stock == 2, stock)

    for _, veh in ipairs(vs:findLoadedVehicles(heli)) do
        vs:unloadVehicle(veh, heli, nil, "menu_ctld")
    end
    check("D", "both unload", aboard(heli) == "", aboard(heli))

    inZone = false -- no pickup zone: only what stands nearby can be taken
    ctld.loadTransport(NAME)
    check("E", "loadTransport takes both back from the ground", aboard(heli) == "Hummer, M1043 HMMWV Armament",
        aboard(heli))
    for _, veh in ipairs(vs:findLoadedVehicles(heli)) do veh:setState("LOST") end
end)
if not ok then failures[#failures + 1] = "error: " .. tostring(err) end

pcall(function()
    zm.getTroopZoneForUnit = origZone
    for k, val in pairs(origCaps) do caps[k] = val end
    for _, f in ipairs(cleanup) do f() end
end)
local total = passed + #failures
if #failures == 0 then
    _SCN_SCRIPTLOAD_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
else
    _SCN_SCRIPTLOAD_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
end
return _SCN_SCRIPTLOAD_RESULT

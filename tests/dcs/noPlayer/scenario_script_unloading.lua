---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_script_unloading.lua
-- CTLD - ctld.unloadTransport unloads vehicles again, as in v1: by list, all, or back to the base in a pickup
--   zone. A spawned CH-47 stands for the transport, far from every player. About 5 seconds.
--
-- Return contract: "[SCN-SCRIPTUNLOAD] STARTED" then "[SCN-SCRIPTUNLOAD] PASS <p>/<t>" | "... FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-SCRIPTUNLOAD
-- @version   1.0 — 2026-12-30
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_SCRIPTUNLOAD_RESULT = "[SCN-SCRIPTUNLOAD] ABORT: CTLD not initialized"
    return _SCN_SCRIPTUNLOAD_RESULT
end

local TAG = "[SCN-SCRIPTUNLOAD]"
local tm, vs = CTLDTroopManager.getInstance(), CTLDVehicleSpawner.getInstance()
local passed, failures, cleanup = 0, {}, {}
local NAME = "scnSU_heli"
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

    local origInZone, pickup, restored = zm.isUnitInZone, nil, 0
    cleanup[#cleanup + 1] = function() zm.isUnitInZone = origInZone end
    zm.isUnitInZone = function(self, unitName, kind)
        if unitName ~= NAME then return origInZone(self, unitName, kind) end
        if kind == "pickup" then return pickup end
    end
    local function load()
        vs:loadForScript(heli, { "Hummer", "M1043 HMMWV Armament" }, function() return true end, false)
    end
    local function onGround()
        local pts = {}
        for _, v in pairs(vs._vehicles) do
            if v.spawner == heli and v.unit and v.unit:isExist() then pts[#pts + 1] = v.unit:getPoint() end
        end
        return pts
    end

    load()
    ctld.unloadTransport(NAME, { "Hummer" })
    check("A", "a list unloads only what it names", aboard(heli) == "M1043 HMMWV Armament", aboard(heli))
    ctld.unloadTransport(NAME)
    check("B", "without a list everything is set down", aboard(heli) == "", aboard(heli))
    local p = onGround()
    local apart = #p == 2 and math.sqrt((p[1].x - p[2].x) ^ 2 + (p[1].z - p[2].z) ^ 2) or 0
    check("C", "two vehicles on the ground, apart", apart > 5, string.format("%d, %.1f m", #p, apart))

    load()
    pickup = { countsGroups = true, restoreStock = function(_, n) restored = restored + n end }
    ctld.unloadTransport(NAME)
    check("D", "in a pickup zone they go back to the base", aboard(heli) == "" and restored == 1,
        aboard(heli) .. " stock " .. restored)
    for _, v in pairs(vs._vehicles) do
        if v.spawner == heli and v.unit and v.unit:isExist() then v.unit:destroy() end
    end

    pickup = nil
    local core = CTLDCoreManager.getInstance()
    core._aiTransportVehicle[NAME] = { type = "Hummer" }
    ctld.unloadTransport(NAME)
    local made
    for _, v in pairs(vs._vehicles) do
        if v.spawner == heli and v.unit and v.unit:isExist() and v.spawnData.groupName:find("_ai", 1, true) then
            made = v
        end
    end
    check("E", "a vehicle taken from an AI zone's stock is delivered",
        core._aiTransportVehicle[NAME] == nil and made ~= nil)
    if made then
        local h, q, nose = heli:getPoint(), made.unit:getPoint(), heli:getPosition().x
        check("F", "behind the aircraft", (q.x - h.x) * nose.x + (q.z - h.z) * nose.z < 0)
        made.unit:destroy()
    end
end)
if not ok then failures[#failures + 1] = "error: " .. tostring(err) end

pcall(function()
    zm.getTroopZoneForUnit = origZone
    for k, val in pairs(origCaps) do caps[k] = val end
    for _, f in ipairs(cleanup) do f() end
end)
local total = passed + #failures
if #failures == 0 then
    _SCN_SCRIPTUNLOAD_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
else
    _SCN_SCRIPTUNLOAD_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
end
return _SCN_SCRIPTUNLOAD_RESULT

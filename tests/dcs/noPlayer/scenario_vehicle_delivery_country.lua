---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- @scenario  SCN-424
-- @coverage  issue #424: a delivered vehicle keeps its country
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_424_RESULT = "[SCN-424] ABORT: CTLD not initialized"
    return _SCN_424_RESULT
end
local TAG = "[SCN-424]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_424_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_424_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_424_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_424_RESULT)
    trigger.action.outText(_SCN_424_RESULT, 30)
    return _SCN_424_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)

local ids = { red = ctld.utils.resolveCountryId(coalition.side.RED),
              blue = ctld.utils.resolveCountryId(coalition.side.BLUE) }
local report, ok = {}, true
for label, dz in pairs({ red = 600, blue = 640 }) do
    local side = label == "red" and coalition.side.RED or coalition.side.BLUE
    local name = "SCN424_" .. label .. uid
    CTLDVehicleSpawner.getInstance():spawnVehicleAt({ groupName = name, unitName = name .. "_u",
        vehicleType = label == "red" and "BTR-80" or "Hummer", countryId = ids[label], coalitionId = side }, at(600, dz))
    local u = Unit.getByName(name .. "_u")
    local good = u ~= nil and u:getCoalition() == side and u:getCountry() == ids[label]
    ok = ok and good
    report[#report + 1] = string.format("%s: wanted country %d, got %s on side %s", label, ids[label],
        u and tostring(u:getCountry()) or "no unit", u and tostring(u:getCoalition()) or "-")
    if u then u:getGroup():destroy() end
end
return verdict(ok, table.concat(report, "; "))

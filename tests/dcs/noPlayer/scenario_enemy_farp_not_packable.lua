---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- @scenario  SCN-FARPSIDE
-- @coverage  review: "Pack Equipt" offers own and neutral FARPs only
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_FARPSIDE_RESULT = "[SCN-FARPSIDE] ABORT: CTLD not initialized"
    return _SCN_FARPSIDE_RESULT
end
local TAG = "[SCN-FARPSIDE]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_FARPSIDE_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_FARPSIDE_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_FARPSIDE_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_FARPSIDE_RESULT)
    trigger.action.outText(_SCN_FARPSIDE_RESULT, 30)
    return _SCN_FARPSIDE_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)


local sm = CTLDSceneManager.getInstance()
local model
for name, m in pairs(sm._models) do
    if m.onRepack and (not model or name < model) then model = name end
end
if not model then return verdict(false, "no packable scene model") end
_SCN_FARPSIDE_RESULT = TAG .. " STARTED"
local sides = { red = coalition.side.RED, blue = coalition.side.BLUE, neutral = coalition.side.NEUTRAL }
local pos, scenes, before = at(2000, -600), {}, {}
for _, s in pairs(sm._active) do before[s] = true end
for label, side in pairs(sides) do
    local p = { x = pos.x, y = pos.y, z = pos.z + side * 80 }
    local country = ctld.utils.resolveCountryId(side == coalition.side.NEUTRAL and coalition.side.BLUE or side)
    sm:playSceneAtPos(model, p, side, country, { coalitionId = side, countryId = country })
    for _, s in pairs(sm._active) do
        if not before[s] then scenes[s] = label; before[s] = true end
    end
end
after(5, function()
    local function offered(side)
        local seen = {}
        for _, s in ipairs(sm:findNearbyRepackableScenes(pos, 300, side)) do
            if scenes[s] then seen[#seen + 1] = scenes[s] end
        end
        table.sort(seen)
        return table.concat(seen, "+")
    end
    local b, r = offered(coalition.side.BLUE), offered(coalition.side.RED)
    for s in pairs(scenes) do sm:destroyScene(s) end
    verdict(b == "blue+neutral" and r == "neutral+red",
        string.format("model %s: BLUE is offered %s, RED is offered %s", model, b, r))
end)
return _SCN_FARPSIDE_RESULT

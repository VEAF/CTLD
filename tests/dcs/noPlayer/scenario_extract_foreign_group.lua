---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- @scenario  SCN-421
-- @coverage  issue #421: troops of a group CTLD did not build disembark
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_421_RESULT = "[SCN-421] ABORT: CTLD not initialized"
    return _SCN_421_RESULT
end
local TAG = "[SCN-421]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_421_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_421_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_421_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_421_RESULT)
    trigger.action.outText(_SCN_421_RESULT, 30)
    return _SCN_421_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)

_SCN_421_RESULT = TAG .. " STARTED"
local blue = ctld.utils.resolveCountryId(coalition.side.BLUE)
local heli, troops = "SCN421_HELI" .. uid, "SCN421_CIV" .. uid
local base = at(0, 800)
coalition.addGroup(blue, Group.Category.HELICOPTER, {
    name = heli, task = "Transport",
    route = { points = { { x = base.x, y = base.z, type = "TakeOffGround", action = "From Ground Area", speed = 0, alt = base.y } } },
    units = { { type = "UH-1H", name = heli .. "_u", x = base.x, y = base.z, alt = base.y, heading = 0, speed = 0,
                skill = "Excellent" } } })
local types = { "Soldier M249", "Soldier M4", "Soldier M4" }
local units = {}
for i, t in ipairs(types) do
    units[i] = { type = t, name = troops .. "_u" .. i, x = base.x + 20 + i * 2, y = base.z + 20, heading = 0 }
end
coalition.addGroup(blue, Group.Category.GROUND, { name = troops, task = "Ground Nothing", units = units })

local tm = CTLDTroopManager.getInstance()
local function finish(ok, detail)
    local h = Group.getByName(heli)
    if h then h:destroy() end
    verdict(ok, detail)
end

after(5, function()
    local unit = Unit.getByName(heli .. "_u")
    if not unit then return finish(false, "no AI helicopter") end
    table.insert(tm._droppedGroups[coalition.side.BLUE], troops)
    if not tm:embarkFromFieldByGroup(unit, troops) then return finish(false, "extraction refused") end
    after(5, function()
        if not tm:disembark(unit) then return finish(false, "disembark refused") end
        local list = tm._droppedGroups[coalition.side.BLUE]
        local group = Group.getByName(list[#list])
        local got = {}
        for _, u in ipairs(group and group:getUnits() or {}) do got[#got + 1] = u:getTypeName() end
        table.sort(got)
        local same = table.concat(got, ",") == table.concat(types, ",")
        tm:_removeFromDropped(coalition.side.BLUE, list[#list])
        if group then group:destroy() end
        finish(same, "disembarked: " .. table.concat(got, ","))
    end)
end)
return _SCN_421_RESULT

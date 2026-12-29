---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- @scenario  SCN-LOSSES
-- @coverage  review: troops extracted after losses disembark as survivors
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_LOSSES_RESULT = "[SCN-LOSSES] ABORT: CTLD not initialized"
    return _SCN_LOSSES_RESULT
end
local TAG = "[SCN-LOSSES]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_LOSSES_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_LOSSES_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_LOSSES_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_LOSSES_RESULT)
    trigger.action.outText(_SCN_LOSSES_RESULT, 30)
    return _SCN_LOSSES_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)


local blue = ctld.utils.resolveCountryId(coalition.side.BLUE)
local heli = "LOSSES_HELI" .. uid
local function spawnHeli(base)
    coalition.addGroup(blue, Group.Category.HELICOPTER, {
        name = heli, task = "Transport",
        route = { points = { { x = base.x, y = base.z, type = "TakeOffGround", action = "From Ground Area", speed = 0,
                               alt = base.y } } },
        units = { { type = "UH-1H", name = heli .. "_u", x = base.x, y = base.z, alt = base.y, heading = 0, speed = 0,
                    skill = "Excellent" } } })
end
local function finish(ok, detail)
    local h = Group.getByName(heli)
    if h then h:destroy() end
    verdict(ok, detail)
end

_SCN_LOSSES_RESULT = TAG .. " STARTED"
spawnHeli(at(0, 900))
local tm = CTLDTroopManager.getInstance()
local function last()
    local list = tm._droppedGroups[coalition.side.BLUE]
    return list[#list]
end
local function types(group)
    local out = {}
    for _, u in ipairs(group:getUnits()) do out[#out + 1] = u:getTypeName() end
    table.sort(out)
    return out
end

after(5, function()
    local unit = Unit.getByName(heli .. "_u")
    if not tm:preLoadTransport(heli .. "_u", 10) or not tm:disembark(unit) then return finish(false, "no troops put down") end
    local name = last()
    after(5, function()
        local group = Group.getByName(name)
        local full = #group:getUnits()
        local units = group:getUnits()
        for i = 1, 3 do units[i]:destroy() end
        after(3, function()
            local survivors = table.concat(types(group), ",")
            local count = #group:getUnits()
            if not tm:embarkFromFieldByGroup(unit, name) then return finish(false, "extraction refused") end
            after(3, function()
                if not tm:disembark(unit) then return finish(false, "disembark refused") end
                local back = Group.getByName(last())
                local got = table.concat(types(back), ",")
                local n = #back:getUnits()
                tm:_removeFromDropped(coalition.side.BLUE, last())
                back:destroy()
                finish(n == count and count < full and got == survivors, string.format(
                    "%d put down, %d survivors, %d back: %s", full, count, n, got))
            end)
        end)
    end)
end)
return _SCN_LOSSES_RESULT

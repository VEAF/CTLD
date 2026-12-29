---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- @scenario  SCN-428
-- @coverage  issue #428: a JTAC halted to lase sets off again
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_428_RESULT = "[SCN-428] ABORT: CTLD not initialized"
    return _SCN_428_RESULT
end
local TAG = "[SCN-428]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_428_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_428_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_428_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_428_RESULT)
    trigger.action.outText(_SCN_428_RESULT, 30)
    return _SCN_428_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)

_SCN_428_RESULT = TAG .. " STARTED"
local name, enemy = "SCN428_JTAC" .. uid, "SCN428_TGT" .. uid
local from, to = at(1500, 0), at(1500, 3000)
local function point(p)
    return { x = p.x, y = p.z, type = "Turning Point", action = "Off Road", speed = 4, alt = p.y, ETA = 0,
             ETA_locked = false, speed_locked = true, task = { id = "ComboTask", params = { tasks = {} } } }
end
local function holdFire(groupName)
    Group.getByName(groupName):getController():setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD)
end
local function speed()
    local v = Group.getByName(name):getUnit(1):getVelocity()
    return math.sqrt(v.x * v.x + v.z * v.z)
end

coalition.addGroup(ctld.utils.resolveCountryId(coalition.side.BLUE), Group.Category.GROUND, {
    name = name, task = "Ground Nothing", route = { points = { point(from), point(to) } },
    units = { { type = "Hummer", name = name .. "_u", x = from.x, y = from.z, heading = 0, skill = "Excellent" } } })

local jm = CTLDJTACManager.getInstance()
local moving, halted
local function finish(ok, detail)
    jm:stopAutoLase(name)
    local g = Group.getByName(name)
    if g then g:destroy() end
    local t = Group.getByName(enemy)
    if t then t:destroy() end
    verdict(ok, detail)
end

after(3, function() holdFire(name) end)
after(10, function()
    moving = speed()
    if moving < 1 then return finish(false, "the group does not drive: " .. moving) end
    jm:autoLase(name, 1688, false, "all")
    after(8, function()
        local early = jm.jtacs[name] and jm.jtacs[name].currentTarget
        if early then return finish(false, "another enemy is in sight already: " .. early.unitName) end
        local here = Group.getByName(name):getUnit(1):getPoint()
        coalition.addGroup(ctld.utils.resolveCountryId(coalition.side.RED), Group.Category.GROUND, {
            name = enemy, task = "Ground Nothing",
            units = { { type = "Ural-375", name = enemy .. "_u", x = here.x + 300, y = here.z + 150, heading = 0 } } })
        holdFire(enemy)
        after(30, function()
            local target = jm.jtacs[name] and jm.jtacs[name].currentTarget
            if not target then return finish(false, "the JTAC never lased the target") end
            halted = speed()
            if halted > 0.5 then return finish(false, "the group did not halt: " .. halted) end
            Unit.getByName(enemy .. "_u"):destroy()
            after(30, function()
                local again = speed()
                finish(again > 1, string.format("speed %.1f before, %.1f while lasing, %.1f after the target", moving, halted, again))
            end)
        end)
    end)
end)
return _SCN_428_RESULT

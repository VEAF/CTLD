---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_carried_vehicle_loss.lua
-- CTLD — vehicles of a JTAC group of three lost with their aircraft: AI helicopters really crash in flight.
--   First one aircraft holding a vehicle loaded from the menu and one by DCS cargo (stand-in: DCS does not move the
--   unit): both are destroyed and the JTAC goes on from the third. Then the third is lost the same way: the JTAC is
--   announced lost. Far from every player. About 40 seconds.
--
-- Return contract: "[SCN-CARGOLOSS] STARTED" then "[SCN-CARGOLOSS] PASS <p>/<t>" | "... FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-CARGOLOSS
-- @version   1.0 — 2026-12-29
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_CARGOLOSS_RESULT = "[SCN-CARGOLOSS] ABORT: CTLD not initialized"
    return _SCN_CARGOLOSS_RESULT
end
if _SCN_CARGOLOSS_RUNNING then return _SCN_CARGOLOSS_RESULT end
_SCN_CARGOLOSS_RUNNING = true
_SCN_CARGOLOSS_RESULT  = "[SCN-CARGOLOSS] STARTED"

do
local TAG    = "[SCN-CARGOLOSS]"
local ANCHOR = { x = -325985, z = 633105 }   -- dry, flat ground on Caucasus
local TEAM, ENEMY = "__scn_cl_team", "__scn_cl_enemy"
local HELI1, HELI2 = "__scn_cl_heli1", "__scn_cl_heli2"
local NAMES = { "__scn_cl_a", "__scn_cl_b", "__scn_cl_c" }

local jm, vs = CTLDJTACManager.getInstance(), CTLDVehicleSpawner.getInstance()
local passed, failures, said = 0, {}, {}
local mixed
local origGs, origNotify = ctld.gs, ctld.utils.notifyCoalition

ctld.gs = function(k)
    if k == "JTAC_laseIntervalSeconds" or k == "JTAC_searchIntervalSeconds" then return 2 end
    return origGs(k)
end
ctld.utils.notifyCoalition = function(msg, ...)
    if tostring(msg):find("KIA", 1, true) then said[#said + 1] = msg end
    return origNotify(msg, ...)
end

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function alive(name)
    local u = Unit.getByName(name)
    return u ~= nil and u:isExist() and u or nil
end

local function ground(name, countryId, units)
    coalition.addGroup(countryId, Group.Category.GROUND, { name = name, task = "Ground Nothing", units = units })
end

local function unit(name, unitType, dx, dz)
    return { name = name, type = unitType, x = ANCHOR.x + dx, y = ANCHOR.z + dz, heading = 0, skill = "Excellent",
             playerCanDrive = false }
end

local function helicopter(name, dz)
    local x, z = ANCHOR.x - 2000, ANCHOR.z + dz
    local alt = land.getHeight({ x = x, y = z }) + 200
    local function wp(dx)
        return { x = x + dx, y = z, alt = alt, alt_type = "BARO", speed = 30, type = "Turning Point",
                 action = "Turning Point" }
    end
    coalition.addGroup(country.id.USA, Group.Category.HELICOPTER, { name = name, task = "Transport",
        route = { points = { wp(0), wp(20000) } },
        units = { { name = name, type = "UH-1H", x = x, y = z, alt = alt, alt_type = "BARO", speed = 30, heading = 0,
                    skill = "Excellent", payload = { pylons = {}, fuel = 500, flare = 0, chaff = 0, gun = 100 } } } })
end

local function crash(name)
    local u = alive(name)
    local airborne = u and u:inAir()
    if u then trigger.action.explosion(u:getPoint(), 500) end
    return airborne
end

local function tracked(name)
    vs:_registerMMVehicleUnit(Unit.getByName(name))
    return vs._vehicles[vs._unitToVehicle[name]]
end

local function finish()
    pcall(function()
        ctld.gs, ctld.utils.notifyCoalition = origGs, origNotify
        if jm:getJTACByName(TEAM) then jm:deregisterJTAC(TEAM) end
        for _, n in ipairs({ TEAM, ENEMY, HELI1, HELI2 }) do
            local g = Group.getByName(n); if g then g:destroy() end
        end
        for _, n in ipairs(NAMES) do vs._unitToVehicle[n] = nil end
        for id, v in pairs(vs._vehicles) do
            if v.spawnData and v.spawnData.unitName:find("__scn_cl", 1, true) then vs._vehicles[id] = nil end
        end
    end)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_CARGOLOSS_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_CARGOLOSS_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total,
            table.concat(failures, " ;; "))
    end
    _SCN_CARGOLOSS_RUNNING = false
    trigger.action.outText(_SCN_CARGOLOSS_RESULT, 60)
end

local function step(delay, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then
            failures[#failures + 1] = "error: " .. tostring(err)
            finish()
        end
    end, nil, timer.getTime() + delay)
end

-- Loading by both methods: the second vehicle goes by DCS cargo, then the first one, the last on the ground, from the
-- menu: it holds the role, so it takes the JTAC with it and gives it back once unloaded.
mixed = function()
    local x, y, z, z2 = "__scn_cl_x", "__scn_cl_y", "__scn_cl_truck", "__scn_cl_truck2"
    ground("__scn_cl_mix", country.id.USA, { unit(x, "Hummer", 0, 60), unit(y, "Hummer", 0, 75) })
    ground(z, country.id.USA, { unit(z, "M 818", -30, 60) })
    ground(z2, country.id.USA, { unit(z2, "M 818", -30, 90) })
    step(3, function()
        jm:autoLase("__scn_cl_mix", 1512, false, "all", 0)
        step(6, function()
            local first, second = tracked(x), tracked(y)
            vs:loadVehicle(second, Unit.getByName(z), nil, "dcs_native")
            vs:loadVehicle(first, Unit.getByName(z2), nil, "menu_ctld")
            step(3, function()
                local name = first.spawnData.groupName
                local j = jm:getJTACByName(name)
                check("9", "mixed loading: the JTAC follows the last vehicle taken, suspended",
                    j and j.state == CTLDJTAC.STATE.IN_TRANSIT and jm:getJTACByName("__scn_cl_mix") == nil,
                    name)
                vs:unloadVehicle(second, Unit.getByName(z), nil, "dcs_native")
                vs:unloadVehicle(first, Unit.getByName(z2), nil, "menu_ctld")
                step(8, function()
                    check("10", "unloaded: it lases from that vehicle, the other one gave nothing back",
                        j.state == CTLDJTAC.STATE.LASING and j.laseSourceName == x,
                        tostring(j.state) .. " " .. tostring(j.laseSourceName))
                    jm:deregisterJTAC(name)
                    for _, n in ipairs({ name, second.spawnData.groupName, z, z2 }) do
                        local g = Group.getByName(n); if g then g:destroy() end
                    end
                    finish()
                end)
            end)
        end)
    end)
end

local function main()
    ground(TEAM, country.id.USA, { unit(NAMES[1], "Hummer", 0, 0), unit(NAMES[2], "Hummer", 0, 15),
                                   unit(NAMES[3], "Hummer", 0, 30) })
    ground(ENEMY, country.id.RUSSIA, { unit(ENEMY, "Ural-375", 600, 0) })
    helicopter(HELI1, -2000)
    helicopter(HELI2, -2600)

    step(3, function()
        jm:autoLase(TEAM, 1511, false, "all", 0)
        step(6, function()
            local first, second = tracked(NAMES[1]), tracked(NAMES[2])
            vs:loadVehicle(first, Unit.getByName(HELI1), nil, "menu_ctld")
            vs:loadVehicle(second, Unit.getByName(HELI1), nil, "dcs_native")
            step(2, function()
            check("1", "one vehicle off the map, one still in place as DCS cargo would hold it",
                not alive(NAMES[1]) and alive(NAMES[2]) ~= nil)
            check("2", "the helicopter was flying when it crashed", crash(HELI1) == true)

            step(10, function()
                check("3", "both carried vehicles are gone", not alive(NAMES[1]) and not alive(NAMES[2]),
                    "a=" .. tostring(alive(NAMES[1]) ~= nil) .. " b=" .. tostring(alive(NAMES[2]) ~= nil))
                check("4", "neither is tracked any more",
                    vs._vehicles[first.id] == nil and vs._vehicles[second.id] == nil)
                local j = jm:getJTACByName(TEAM)
                check("5", "the JTAC goes on from the third vehicle, nothing announced",
                    j and j.currentTarget and j.laseSourceName == NAMES[3] and #said == 0,
                    j and ("state=" .. tostring(j.state) .. " source=" .. tostring(j.laseSourceName)) or "no JTAC")

                local third = tracked(NAMES[3])
                vs:loadVehicle(third, Unit.getByName(HELI2), nil, "dcs_native")
                check("6", "the last vehicle is carried: the JTAC is suspended",
                    jm:getJTACByName(TEAM).state == CTLDJTAC.STATE.IN_TRANSIT)
                crash(HELI2)

                step(10, function()
                    check("7", "it is destroyed with the helicopter", not alive(NAMES[3]))
                    check("8", "the loss of the JTAC is announced once", jm:getJTACByName(TEAM) == nil and #said == 1,
                        tostring(#said))
                    mixed()
                end)
            end)
            end)
        end)
    end)
end

local ok, err = pcall(main)
if not ok then
    failures[#failures + 1] = "error: " .. tostring(err)
    finish()
end
end

return _SCN_CARGOLOSS_RESULT

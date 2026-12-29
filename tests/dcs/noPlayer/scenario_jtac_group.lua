---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_jtac_group.lua
-- CTLD — the JTAC of a group of three vehicles stays while the group has one (VEAF/CTLD#457 follow-up):
--   the lasing vehicle is destroyed, the next one lases; one is packed, the last one lases; a loss reported for a
--   natively carried vehicle keeps it too. A stand-in player packs. Far from every player. About 45 seconds.
--
-- Return contract: "[SCN-JTACGRP] STARTED" then "[SCN-JTACGRP] PASS <p>/<t>" | "[SCN-JTACGRP] FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-JTACGRP
-- @version   1.0 — 2026-12-29
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_JTACGRP_RESULT = "[SCN-JTACGRP] ABORT: CTLD not initialized"
    return _SCN_JTACGRP_RESULT
end
if _SCN_JTACGRP_RUNNING then return _SCN_JTACGRP_RESULT end
_SCN_JTACGRP_RUNNING = true
_SCN_JTACGRP_RESULT  = "[SCN-JTACGRP] STARTED"

do
local TAG    = "[SCN-JTACGRP]"
local ANCHOR = { x = -325985, z = 633105 }   -- dry, flat ground on Caucasus
local TEAM, ENEMY, PACKER = "__scn_jg_team", "__scn_jg_enemy", "__scn_jg_packer"
local NAMES = { "__scn_jg_a", "__scn_jg_b", "__scn_jg_c" }

local jm, vs = CTLDJTACManager.getInstance(), CTLDVehicleSpawner.getInstance()
local passed, failures = 0, {}
local origGs = ctld.gs
local crates = CTLDCrateManager.getInstance()
local before = {}
for name in pairs(crates.crates) do before[name] = true end

ctld.gs = function(k)
    if k == "JTAC_laseIntervalSeconds" or k == "JTAC_searchIntervalSeconds" then return 2 end
    return origGs(k)
end

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function unit(name, unitType, dx, dz)
    return { name = name, type = unitType, x = ANCHOR.x + dx, y = ANCHOR.z + dz, heading = 0, skill = "Excellent",
             playerCanDrive = false }
end

local function ground(name, countryId, units)
    coalition.addGroup(countryId, Group.Category.GROUND,
        { name = name, task = "Ground Nothing", units = units })
end

local function finish()
    pcall(function()
        ctld.gs = origGs
        if jm:getJTACByName(TEAM) then jm:deregisterJTAC(TEAM) end
        for _, n in ipairs({ TEAM, ENEMY, PACKER }) do
            local g = Group.getByName(n); if g then g:destroy() end
        end
        for _, n in ipairs(NAMES) do vs._unitToVehicle[n] = nil end
        for id, v in pairs(vs._vehicles) do
            if v.spawnData and v.spawnData.unitName:find("__scn_jg", 1, true) then vs._vehicles[id] = nil end
        end
        for name, crate in pairs(crates.crates) do
            if not before[name] then crate:destroy(); crates.crates[name] = nil end
        end
    end)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_JTACGRP_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_JTACGRP_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_JTACGRP_RUNNING = false
    trigger.action.outText(_SCN_JTACGRP_RESULT, 60)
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

-- The JTAC is there and its laser comes from `source`.
local function lasesFrom(id, desc, source)
    local j = jm:getJTACByName(TEAM)
    check(id, desc, j and j.currentTarget and j.laserSpot and j.laseSourceName == source,
        j and ("state=" .. tostring(j.state) .. " source=" .. tostring(j.laseSourceName)) or "no JTAC")
end

local function main()
    ground(TEAM, country.id.USA, { unit(NAMES[1], "Hummer", 0, 0), unit(NAMES[2], "Hummer", 0, 15),
                                   unit(NAMES[3], "Hummer", 0, 30) })
    ground(ENEMY, country.id.RUSSIA, { unit(ENEMY, "Ural-375", 600, 0) })
    ground(PACKER, country.id.USA, { unit(PACKER, "M 818", -30, 15) })

    step(3, function()
        jm:autoLase(TEAM, 1511, false, "all", 0)
        step(6, function()
            lasesFrom("1", "the group lases from its first vehicle", NAMES[1])
            -- The first vehicle goes into a hold by DCS cargo (stand-in transport: DCS does not move it).
            vs:_registerMMVehicleUnit(Unit.getByName(NAMES[1]))
            local carried = vs._vehicles[vs._unitToVehicle[NAMES[1]]]
            vs:loadVehicle(carried, Unit.getByName(PACKER), nil, "dcs_native")

            step(8, function()
            lasesFrom("1b", "first vehicle carried: the JTAC goes on, from the next one", NAMES[2])
            vs:unloadVehicle(carried, Unit.getByName(PACKER), nil, "dcs_native")

            step(8, function()
            lasesFrom("1c", "released: it has left the group, the JTAC stays on the second one", NAMES[2])
            local out = Unit.getByName(NAMES[1])
            check("1d", "the released vehicle is in a group of its own",
                out and out:getGroup():getName() ~= TEAM, out and out:getGroup():getName())
            vs._unitToVehicle[NAMES[1]] = nil
            Unit.getByName(NAMES[1]):destroy()

            step(8, function()
                lasesFrom("2", "first vehicle gone: the next one lases", NAMES[2])
                vs:packVehicle(PACKER, NAMES[2], { groupId = 999999, unitName = PACKER })

                step(8, function()
                    check("3", "the middle vehicle was packed", Unit.getByName(NAMES[2]) == nil
                        or not Unit.getByName(NAMES[2]):isExist())
                    lasesFrom("4", "packed one gone: the last vehicle lases", NAMES[3])
                    vs:_loseJTAC({ spawnData = { groupName = TEAM, unitName = "carried elsewhere" } })

                    step(4, function()
                        lasesFrom("5", "a lost carried vehicle leaves the group its JTAC", NAMES[3])
                        -- The last vehicle is carried: suspended; unloaded: at work again.
                        vs:_registerMMVehicleUnit(Unit.getByName(NAMES[3]))
                        local last = vs._vehicles[vs._unitToVehicle[NAMES[3]]]
                        local transport = Unit.getByName(PACKER)
                        vs:loadVehicle(last, transport, nil, "menu_ctld")
                        local j = jm:getJTACByName(TEAM)
                        check("6", "last vehicle carried: the JTAC is suspended",
                            j and j.state == CTLDJTAC.STATE.IN_TRANSIT, j and j.state)

                        step(3, function()
                            vs:unloadVehicle(last, transport, nil, "menu_ctld")

                            step(8, function()
                                lasesFrom("7", "unloaded: the JTAC is at work again", NAMES[3])
                                local said = {}
                                local notify = ctld.utils.notifyCoalition
                                ctld.utils.notifyCoalition = function(msg, ...)
                                    said[#said + 1] = msg
                                    return notify(msg, ...)
                                end
                                vs:_loseJTAC({ spawnData = { groupName = TEAM, unitName = NAMES[3] } })
                                ctld.utils.notifyCoalition = notify
                                check("8", "with no other vehicle, its loss is announced and the JTAC removed",
                                    jm:getJTACByName(TEAM) == nil and #said == 1, said[1])
                                finish()
                            end)
                        end)
                    end)
                end)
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

return _SCN_JTACGRP_RESULT

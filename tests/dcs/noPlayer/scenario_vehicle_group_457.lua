---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_vehicle_group_457.lua
-- CTLD — VEAF/CTLD#457: one vehicle of a three-vehicle group is loaded, then unloaded; the two others stay.
-- A truck stands in for the transport. Far from every player; everything is removed at the end. About 10 seconds.
--
-- Return contract: "[SCN-VEH457] STARTED" then "[SCN-VEH457] PASS <p>/<t>" | "[SCN-VEH457] FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-VEH457
-- @version   1.0 — 2026-12-29
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_VEH457_RESULT = "[SCN-VEH457] ABORT: CTLD not initialized"
    return _SCN_VEH457_RESULT
end
if _SCN_VEH457_RUNNING then return _SCN_VEH457_RESULT end
_SCN_VEH457_RUNNING = true
_SCN_VEH457_RESULT  = "[SCN-VEH457] STARTED"

do
local TAG    = "[SCN-VEH457]"
local ANCHOR = { x = -325985, z = 633105 }   -- dry, flat ground on Caucasus
local CONVOY, TRUCK = "__scn_v457_convoy", "__scn_v457_truck"
local NAMES  = { "__scn_v457_a", "__scn_v457_b", "__scn_v457_c" }

local vs = CTLDVehicleSpawner.getInstance()
local passed, failures, groups = 0, {}, { CONVOY, TRUCK }

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function ground(name, units)
    coalition.addGroup(country.id.USA, Group.Category.GROUND,
        { name = name, task = "Ground Nothing", units = units })
end

local function unit(name, unitType, dz)
    return { name = name, type = unitType, x = ANCHOR.x, y = ANCHOR.z + dz, heading = 0, skill = "Excellent",
             playerCanDrive = false }
end

local function alive(name)
    local u = Unit.getByName(name)
    return u ~= nil and u:isExist() and u or nil
end

local function finish()
    pcall(function()
        for _, n in ipairs(NAMES) do
            local u = alive(n)
            if u then groups[#groups + 1] = u:getGroup():getName() end
        end
        for _, n in ipairs(NAMES) do vs._unitToVehicle[n] = nil end
        for _, n in ipairs(groups) do local g = Group.getByName(n); if g then g:destroy() end end
        for id, v in pairs(vs._vehicles) do
            if v.spawnData and v.spawnData.unitName:find("__scn_v457", 1, true) then vs._vehicles[id] = nil end
        end
    end)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_VEH457_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_VEH457_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_VEH457_RUNNING = false
    trigger.action.outText(_SCN_VEH457_RESULT, 60)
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

local function main()
    ground(CONVOY, { unit(NAMES[1], "Hummer", 0), unit(NAMES[2], "Hummer", 15), unit(NAMES[3], "Hummer", 30) })
    ground(TRUCK, { unit(TRUCK, "M 818", 200) })

    step(3, function()
        local carried = alive(NAMES[2])
        vs:_registerMMVehicleUnit(carried)   -- no-op when the birth event already did it
        local id = vs._unitToVehicle[NAMES[2]]
        local vehicle = id and vs._vehicles[id]
        check("1", "the middle vehicle is a CTLD vehicle", vehicle ~= nil, id)
        local transport = Unit.getByName(TRUCK)
        vs:loadVehicle(vehicle, transport, nil, "menu_ctld")

        step(2, function()
            check("2", "loaded: it left the map, the two others stay",
                not alive(NAMES[2]) and alive(NAMES[1]) and alive(NAMES[3]) and true)
            vs:unloadVehicle(vehicle, transport, nil, "menu_ctld")

            step(2, function()
                check("3", "unloaded: it is back under its own name", alive(NAMES[2]) ~= nil)
                check("4", "the two others are still there",
                    alive(NAMES[1]) ~= nil and alive(NAMES[3]) ~= nil,
                    "a=" .. tostring(alive(NAMES[1]) ~= nil) .. " c=" .. tostring(alive(NAMES[3]) ~= nil))
                finish()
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

return _SCN_VEH457_RESULT

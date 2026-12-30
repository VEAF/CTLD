---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_issue464.lua
-- CTLD — VEAF/CTLD#464, the items that depend on DCS itself: autoLase on a late-activated group, the death of an
--   infantry JTAC, a logistic type appearing during the mission, group creation through dynAdd, two Countryside FARPs.
--   Far from every player. About 80 seconds.
--
-- Return contract: "[SCN-ISSUE464] STARTED" then "[SCN-ISSUE464] PASS <p>/<t>" | "... FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-ISSUE464
-- @version   1.0 — 2026-12-30
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_ISSUE464_RESULT = "[SCN-ISSUE464] ABORT: CTLD not initialized"
    return _SCN_ISSUE464_RESULT
end
if _SCN_ISSUE464_RUNNING then return _SCN_ISSUE464_RESULT end
_SCN_ISSUE464_RUNNING = true
_SCN_ISSUE464_RESULT  = "[SCN-ISSUE464] STARTED"

do
local TAG = "[SCN-ISSUE464]"
local side = coalition.side.BLUE
local country_ = ctld.utils.resolveCountryId(side)
local jm, tm = CTLDJTACManager.getInstance(), CTLDTroopManager.getInstance()
local zm, sm = CTLDZoneManager.getInstance(), CTLDSceneManager.getInstance()
local passed, failures, toCoalition, groups, scenes = 0, {}, {}, {}, {}
local origCoalition = trigger.action.outTextForCoalition
local settings = CTLDConfig.get().settings
local savedTypes = settings["logisticUnitTypes"]
local LATE, LOG = "__scn464_late", "__scn464_log"

trigger.action.outTextForCoalition = function(c, msg, ...)
    toCoalition[#toCoalition + 1] = tostring(msg)
    return origCoalition(c, msg, ...)
end

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function finish()
    pcall(function()
        trigger.action.outTextForCoalition = origCoalition
        settings["logisticUnitTypes"] = savedTypes
        for _, n in ipairs(groups) do local g = Group.getByName(n); if g then g:destroy() end end
        for _, s in ipairs(scenes) do
            for _, o in ipairs(s._spawnedObjs or {}) do pcall(function() o:destroy() end) end
        end
        zm._logisticZones[LOG] = nil
    end)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_ISSUE464_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_ISSUE464_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_ISSUE464_RUNNING = false
    trigger.action.outText(_SCN_ISSUE464_RESULT, 60)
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

local function at(x, z) return { x = x, y = land.getHeight({ x = x, y = z }), z = z } end
local X, Z = -323000, 633105

local function vehicle(name, x, z, late)
    groups[#groups + 1] = name
    return ctld.utils.dynAdd(TAG, { name = name, task = {}, category = Group.Category.GROUND, country = country_,
        lateActivation = late, x = x, y = z,
        units = { { name = name, type = "M 818", x = x, y = z, heading = 0, skill = "Excellent" } } })
end

step(1, function()
    check("A", "dynAdd creates a group and answers with its table", type(vehicle(LOG .. "_0", X, Z)) == "table")

    -- late activation
    coalition.addGroup(country_, Group.Category.GROUND, { name = LATE, task = "Ground Nothing",
        lateActivation = true, units = { { name = LATE, type = "Hummer", x = X + 200, y = Z, heading = 0,
        skill = "Excellent" } } })
    groups[#groups + 1] = LATE
    local g = Group.getByName(LATE)
    check("B0", "the late group exists and is not active", g and g:getUnit(1) and g:getUnit(1):isActive() == false)
    jm:autoLase(LATE, 1688, false, "all")
    check("B1", "no JTAC while the group is not active", jm.jtacs[LATE] == nil)

    -- logistic type appearing during the mission
    settings["logisticUnitTypes"] = { "M 818" }
    vehicle(LOG, X + 400, Z)

    -- infantry JTAC
    tm:createLoadableGroup({ name = "scn464 squad", composition = { inf = 16, jtac = 1 } })
    assert(tm:spawnGroupAtPoint("blue", 17, at(X + 800, Z), 0, 0), "troop spawn")
    local list = tm._droppedGroups[side]
    local squad = list[#list]
    groups[#groups + 1] = squad

    for i = 1, 2 do
        local scene = sm:playSceneAtPos("Countryside FARP", at(X - 1500, Z + i * 600), side, country_)
        if scene then scenes[#scenes + 1] = scene end
    end

    step(3, function()
        check("C", "a logistic type born during the mission is a logistic point", zm._logisticZones[LOG] ~= nil)
        trigger.action.activateGroup(Group.getByName(LATE))

        local jtacName
        for _, u in ipairs(Group.getByName(squad):getUnits()) do
            if u:getName():find("JTAC", 1, true) then jtacName = u:getName() end
        end
        assert(jtacName, "no JTAC unit in the squad")
        jm:startLaseTroopUnit(jtacName)
        step(3, function()
            check("D0", "the infantry JTAC is registered", jm.jtacs[jtacName] ~= nil)
            trigger.action.explosion(Unit.getByName(jtacName):getPoint(), 20)
            step(40, function()
                check("B2", "autoLase registers the group once activated", jm.jtacs[LATE] ~= nil)
                if jm.jtacs[LATE] then jm:deregisterJTAC(LATE) end
                local kia = 0
                for _, m in ipairs(toCoalition) do
                    if m:find("KIA", 1, true) and m:find(jtacName, 1, true) then kia = kia + 1 end
                end
                check("D1", "the death of the infantry JTAC is announced once", kia == 1,
                    table.concat(toCoalition, " / "))
                check("D2", "the dead JTAC is removed", jm.jtacs[jtacName] == nil)

                local n = 0
                for _, s in ipairs(scenes) do
                    for i = 1, 4 do
                        local o = StaticObject.getByName("CS_FARP_Flag_" .. s._name .. "_" .. i)
                        if o and o:isExist() then n = n + 1 end
                    end
                end
                check("E", "two Countryside FARPs hold eight flags", n == 8, n)
                finish()
            end)
        end)
    end)
end)
end

return _SCN_ISSUE464_RESULT

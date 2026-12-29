---@diagnostic disable
-- @tier: auto-slow
-- =============================================================================
-- tests/dcs/noPlayer/scenario_review_issues_batch6.lua
-- CTLD — on the running engine:
--   #453  spawnGroupAtPoint given coalition.side.RED spawns a red group
--   #456  the AA assembly failure message names the system once and shows no placeholder
--   #460  "no beacon" goes to the asking group, with the configured radius
--   #463  the mine field messages go to the deploying coalition (mine laying itself replaced by a stand-in)
--   #455  a slingload lost by flying too fast leaves no weight (AI UH-1H, stand-in player entry)
--   #461  a JTAC does not lase an aircraft in flight
--   #462  a JTAC drops its target once it is out of range (the range is shortened under its feet)
-- Far from every player; everything is removed at the end. Takes about 1 minute.
--
-- Return contract: "[SCN-BATCH6] STARTED" then "[SCN-BATCH6] PASS <p>/<t>" | "[SCN-BATCH6] FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-BATCH6
-- @version   1.0 — 2026-12-29
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_BATCH6_RESULT = "[SCN-BATCH6] ABORT: CTLD not initialized"
    return _SCN_BATCH6_RESULT
end
if _SCN_BATCH6_RUNNING then return _SCN_BATCH6_RESULT end
_SCN_BATCH6_RUNNING = true
_SCN_BATCH6_RESULT  = "[SCN-BATCH6] STARTED"

do
local TAG    = "[SCN-BATCH6]"
local ANCHOR = { x = -325985, z = 633105 }   -- dry, flat ground on Caucasus
local JTAC, TRUCK, AIR, SLING = "__scn_b6_jtac", "__scn_b6_truck", "__scn_b6_air", "__scn_b6_sling"
local BLUE, RED = coalition.side.BLUE, coalition.side.RED

local tm, cm = CTLDTroopManager.getInstance(), CTLDCrateManager.getInstance()
local jm, pm = CTLDJTACManager.getInstance(), CTLDPlayerManager.getInstance()
local passed, failures, groups = 0, {}, { JTAC, TRUCK, AIR, SLING }
local origGs = ctld.gs
local origForGroup, origForCoalition = trigger.action.outTextForGroup, trigger.action.outTextForCoalition
local origOutText, origCargo = trigger.action.outText, trigger.action.setUnitInternalCargo
local override, toGroup, toSide, toAll, cargo = {}, {}, {}, {}, {}

ctld.gs = function(k)
    if override[k] ~= nil then return override[k] end
    return origGs(k)
end

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function at(dx, dz)
    local p = { x = ANCHOR.x + dx, z = ANCHOR.z + dz }
    p.y = land.getHeight({ x = p.x, y = p.z })
    return p
end

local function ground(name, countryId, unitType, p)
    coalition.addGroup(countryId, Group.Category.GROUND, { name = name, task = "Ground Nothing",
        units = { { name = name, type = unitType, x = p.x, y = p.z, heading = 0, skill = "Excellent",
                    playerCanDrive = false } } })
end

local function helicopter(name, countryId, unitType, p, speed)
    local alt = p.y + 150
    local function wp(dx)
        return { x = p.x + dx, y = p.z, alt = alt, alt_type = "BARO", speed = speed, type = "Turning Point",
                 action = "Turning Point" }
    end
    coalition.addGroup(countryId, Group.Category.HELICOPTER, { name = name, task = "Transport",
        route = { points = { wp(0), wp(20000) } },
        units = { { name = name, type = unitType, x = p.x, y = p.z, alt = alt, alt_type = "BARO", speed = speed,
                    heading = 0, skill = "Excellent",
                    payload = { pylons = {}, fuel = 500, flare = 0, chaff = 0, gun = 100 } } } })
end

local function cleanup()
    ctld.gs = origGs
    trigger.action.outTextForGroup, trigger.action.outTextForCoalition = origForGroup, origForCoalition
    trigger.action.outText, trigger.action.setUnitInternalCargo = origOutText, origCargo
    pm._players[SLING] = nil
    cm.crates.__scn_b6_crate = nil
    pcall(function() if jm:getJTACByName(JTAC) then jm:deregisterJTAC(JTAC) end end)
    for _, n in ipairs(groups) do
        pcall(function() local g = Group.getByName(n); if g then g:destroy() end end)
    end
end

local function finish()
    pcall(cleanup)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_BATCH6_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_BATCH6_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_BATCH6_RUNNING = false
    trigger.action.outText(_SCN_BATCH6_RESULT, 60)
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

local function capture()
    toGroup, toSide, toAll = {}, {}, {}
end

local function main()
    trigger.action.outTextForGroup = function(_, m) toGroup[#toGroup + 1] = m end
    trigger.action.outTextForCoalition = function(c, m, d) toSide[#toSide + 1] = c; origForCoalition(c, m, d) end
    trigger.action.outText = function(m) toAll[#toAll + 1] = m end

    -- #453
    local before = {}
    for _, g in ipairs(coalition.getGroups(RED, Group.Category.GROUND)) do before[g:getName()] = true end
    local p = at(2000, 2000)
    local spawned = tm:spawnGroupAtPoint(RED, 2, p, 0, 0)
    local found
    for _, g in ipairs(coalition.getGroups(RED, Group.Category.GROUND)) do
        if not before[g:getName()] then found = g:getName(); groups[#groups + 1] = found end
    end
    check("453", "coalition.side.RED spawns a red group", spawned and found ~= nil, tostring(found))

    -- #456
    capture()
    local heli = {
        getCoalition = function() return BLUE end,
        getGroup = function() return { getID = function() return 999999 end } end,
        getID = function() return 999999 end,
        getPoint = function() return at(0, 0) end,
        getPosition = function() return { x = { x = 1, y = 0, z = 0 }, p = at(0, 0) } end,
    }
    local origGroupId = ctld.utils.getGroupId
    ctld.utils.getGroupId = function() return 999999 end
    local template = { name = "HAWK AA System", parts = {
        { DCSTypename = "Hawk ln", desc = "HAWK Launcher" }, { DCSTypename = "Hawk sr", desc = "HAWK Search Radar" } } }
    CTLDCrateAssemblyManager.getInstance():_assemble(heli, { descriptor = {} }, {}, template, 500)
    local msg = toGroup[1] or ""
    local _, names = msg:gsub("HAWK AA System", "")
    check("456", "the failure message is readable", names == 1 and not msg:find("%%%d"), (msg:gsub("\n", " / ")))

    -- #460
    capture()
    override.beaconRemovalRadius = 1
    CTLDBeaconManager.getInstance():removeClosestBeacon(heli, "nobody")
    override.beaconRemovalRadius = nil
    ctld.utils.getGroupId = origGroupId
    check("460", "told to the asking group only, with the radius",
        #toAll == 0 and #toGroup == 1 and toGroup[1]:find("1m", 1, true) ~= nil
        or (#toAll == 0 and #toGroup == 1 and toGroup[1]:find(" 1 m", 1, true) ~= nil), toGroup[1])

    -- #463
    capture()
    local scene = CTLDSceneManager.getInstance():getModel("mineField")
    local origSet = scene.setLandMine
    scene.setLandMine = function() return true end
    scene.steps[1].func({ unit = { getName = function() return "scenario" end }, scene = { _coalitionId = RED } })
    scene.setLandMine = origSet
    check("463", "the mine field message goes to the deploying side", #toAll == 0 and toSide[1] == RED,
        "all=" .. #toAll .. " side=" .. tostring(toSide[1]))
    trigger.action.outTextForGroup, trigger.action.outTextForCoalition = origForGroup, origForCoalition
    trigger.action.outText = origOutText

    -- #461 / #462 / #455 need units that exist in the engine
    ground(JTAC, country.id.USA, "Hummer", at(0, 0))
    ground(TRUCK, country.id.RUSSIA, "Ural-375", at(600, 0))
    helicopter(AIR, country.id.RUSSIA, "Mi-8MT", at(300, 0), 20)
    helicopter(SLING, country.id.USA, "UH-1H", at(-3000, -3000), 45)

    step(3, function()
        local air = Unit.getByName(AIR)
        check("461a", "the red helicopter is in the air", air and air:inAir())
        local seen = {}
        for _, c in ipairs(CTLDJTACDetector.findAllVisibleEnemies(Unit.getByName(JTAC), "all", 10000)) do
            seen[c.unitName] = true
        end
        check("461b", "the truck is a target, the helicopter is not", seen[TRUCK] and not seen[AIR])
        override.JTAC_laseIntervalSeconds, override.JTAC_searchIntervalSeconds = 2, 2
        jm:autoLase(JTAC, 1511, false, "all", 0)

        -- #455: a stand-in player on the fast AI helicopter, holding a slingloaded crate
        local transport = Unit.getByName(SLING)
        local v = transport:getVelocity()
        check("455a", "the helicopter flies faster than the slingload limit",
            math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) > origGs("maxSlingloadSpeed"))
        trigger.action.setUnitInternalCargo = function(n, kg)
            if n == SLING then cargo[#cargo + 1] = kg end
            origCargo(n, kg)
        end
        override.enableHoverSlingload = true
        local crate = cm:spawnCrateAtPoint("blue", 1000.01, at(-3000, -2900), 0)
        if not crate then
            local d
            for _, list in pairs(origGs("spawnableCrates")) do d = d or (list[1] and list[1].weight) end
            crate = cm:spawnCrateAtPoint("blue", d, at(-3000, -2900), 0)
        end
        crate.inTransitOnSlingload = true
        crate:load(transport)
        if crate.dcsStatic and crate.dcsStatic:isExist() then crate.dcsStatic:destroy() end
        crate.dcsStatic = nil
        ctld.utils.updateTransportWeight(SLING)
        pm._players[SLING] = { typeName = "UH-1H", groupId = 999999, unitName = SLING }

        step(3, function()
            pm._players[SLING] = nil
            check("455b", "the crate was carried, then the weight is back to 0",
                #cargo >= 2 and cargo[1] > 0 and cargo[#cargo] == 0 and cm.crates[crate.crateName] == nil,
                table.concat(cargo, ","))

            step(6, function()
                local j = jm:getJTACByName(JTAC)
                local target = j and j.currentTarget and j.currentTarget.unitName
                check("461c", "the JTAC lases the truck", target == TRUCK, tostring(target))
                override.JTAC_maxDistance = 300

                step(6, function()
                    local jt = jm:getJTACByName(JTAC)
                    check("462a", "a target out of range is dropped", jt and jt.currentTarget == nil and jt.laserSpot == nil,
                        jt and jt.currentTarget and jt.currentTarget.unitName)
                    override.JTAC_maxDistance = nil

                    step(8, function()
                        local back = jm:getJTACByName(JTAC)
                        check("462b", "lased again once in range",
                            back and back.currentTarget and back.currentTarget.unitName == TRUCK)
                        finish()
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

return _SCN_BATCH6_RESULT

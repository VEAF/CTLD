---@diagnostic disable
-- @tier: auto-slow
-- =============================================================================
-- tests/dcs/noPlayer/scenario_review_issues_batch5.lua
-- CTLD — the last defects of the automated code review, on the running engine:
--   #403  two vehicles delivered by a transport have their own names, are CTLD vehicles and march; a type DCS does
--         not know is not delivered, and the message says so
--   #406  a recreation DCS refuses at the end of a march loses nothing, and is tried again
--   #407  a lasing JTAC lases again after each recreation of its group
--   #409  target entries are labelled by type alone and keep their order
--   #430  two aircraft of one group each get their own CTLD menu (menu built for two stand-in pilots of one group:
--         what two human pilots see is not covered)
-- Far from every player: a blue team (JTAC, 2B11, two riflemen), a waypoint zone 600 m away, a red BMP-2 and a
-- red truck holding fire. Everything is removed at the end. Takes about 5 minutes.
--
-- Return contract: "[SCN-BATCH5] STARTED" then "[SCN-BATCH5] PASS <p>/<t>" | "[SCN-BATCH5] FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-BATCH5
-- @version   1.0 — 2026-12-29
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_BATCH5_RESULT = "[SCN-BATCH5] ABORT: CTLD not initialized"
    return _SCN_BATCH5_RESULT
end
if _SCN_BATCH5_RUNNING then return _SCN_BATCH5_RESULT end
_SCN_BATCH5_RUNNING = true
_SCN_BATCH5_RESULT  = "[SCN-BATCH5] STARTED"

do
local TAG    = "[SCN-BATCH5]"
local ANCHOR = { x = -325985, z = 633105 }   -- dry, flat ground on Caucasus
local TEAM   = "__scn_b5_team"
local JTAC, MORTAR = TEAM .. "_jtac", TEAM .. "_mortar"
local ENEMY  = "__scn_b5_enemy"
local ZONE   = "__scn_b5_wpz"
local BLUE   = coalition.side.BLUE
local BLUE_COUNTRY, RED_COUNTRY = country.id.USA, country.id.RUSSIA

local tm, zm = CTLDTroopManager.getInstance(), CTLDZoneManager.getInstance()
local jm, vs = CTLDJTACManager.getInstance(), CTLDVehicleSpawner.getInstance()
local pm     = CTLDPlayerManager.getInstance()
local passed, failures, delivered = 0, {}, {}
local realAddGroup = coalition.addGroup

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

local function alive(unitName)
    local u = Unit.getByName(unitName)
    return u ~= nil and u:isExist() and u or nil
end

local function ground(name, countryId, units)
    local defs = {}
    for _, u in ipairs(units) do
        defs[#defs + 1] = { name = u[1], type = u[2], x = u[3].x, y = u[3].z, heading = 0, skill = "Excellent",
                            playerCanDrive = false }
    end
    return realAddGroup(countryId, Group.Category.GROUND, { name = name, task = "Ground Nothing", units = defs })
end

local function lasing()
    local j = jm:getJTACByName(JTAC)
    return j ~= nil and j.currentTarget ~= nil and j.laserSpot ~= nil,
        j and (tostring(j.state) .. " target=" .. tostring(j.currentTarget and j.currentTarget.unitName)) or "no JTAC"
end

local function cleanup()
    coalition.addGroup = realAddGroup
    tm._marches[TEAM] = nil
    pcall(function() if jm:getJTACByName(JTAC) then jm:deregisterJTAC(JTAC) end end)
    local names = { TEAM, ENEMY }
    for _, n in ipairs(delivered) do names[#names + 1] = n end
    for _, n in ipairs(names) do
        pcall(function() local g = Group.getByName(n); if g then g:destroy() end end)
    end
    zm._troopZones[ZONE] = nil
end

local function finish()
    pcall(cleanup)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_BATCH5_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_BATCH5_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_BATCH5_RUNNING = false
    trigger.action.outText(_SCN_BATCH5_RESULT, 60)
end


-- The laser spot object in place now: a recreated unit needs a new one (an orphaned spot stays the same object).
local function spot()
    local j = jm:getJTACByName(JTAC)
    return j and j.laserSpot
end

local function lasingAnew(before)
    local is, detail = lasing()
    local gone = before ~= nil and not pcall(before.getPoint, before)   -- the old spot is destroyed, not orphaned
    return is and spot() ~= before and gone,
        detail .. (spot() == before and " (same spot)" or " (new spot)") .. (gone and " old destroyed" or " old alive")
end

local function step(delay, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then
            failures[#failures + 1] = "script error: " .. tostring(err)
            finish()
        end
        return nil
    end, nil, timer.getTime() + delay)
end

-- ── #430: two aircraft in one group (stand-in pilots on a group id nobody holds) ─────────────────
local function menuPart()
    local gid = 990431
    local function fake(name)
        return CTLDPlayer:new({ unitName = name, groupId = gid, groupName = "__scn_b5_air", coalition = BLUE,
            typeName = "UH-1H", isTransport = true, canCarryVehicles = false })
    end
    local mm = ctld.MenuManager:getInstance()
    local root = ctld.tr("CTLD")
    local function node(label)
        local m = mm:getMenuByGroupId(gid)
        return m and m:_getNode({ label })
    end
    local ok, err = pcall(function()
        pm._players["__scn_b5_A"] = fake("__scn_b5_A")
        pm:buildMenu(pm._players["__scn_b5_A"])
        check("BATCH5.430.1", "one aircraft: plain CTLD root", node(root) ~= nil)
        pm._players["__scn_b5_B"] = fake("__scn_b5_B")
        pm:buildMenu(pm._players["__scn_b5_B"])
        local a, b = node(root .. " - __scn_b5_A"), node(root .. " - __scn_b5_B")
        check("BATCH5.430.2", "two aircraft: one root each, no shared one", a ~= nil and b ~= nil and node(root) == nil)
        check("BATCH5.430.3", "both roots carry the same number of entries",
            a ~= nil and b ~= nil and #a.children == #b.children and #a.children > 0,
            a and b and (#a.children .. " / " .. #b.children))
        pm:_forgetPlayer("__scn_b5_B")
        check("BATCH5.430.4", "one leaves: back to the plain root", node(root) ~= nil
            and node(root .. " - __scn_b5_B") == nil and node(root .. " - __scn_b5_A") == nil)
    end)
    pm:_forgetPlayer("__scn_b5_B")
    pm:_forgetPlayer("__scn_b5_A")
    if not ok then check("BATCH5.430.0", "menu part ran", false, err) end
end

-- ── #403: a type DCS does not know, delivered through the AI landing path ─────────────────────────
local function unknownTypePart(unitName)
    local cm = CTLDCoreManager.getInstance()
    local realZone, realNotify = zm.getAIDropoffZoneAt, ctld.utils.notifyCoalition
    local said = {}
    cm._aiPilotNames = cm._aiPilotNames or {}
    local ok, err = pcall(function()
        zm.getAIDropoffZoneAt = function() return { aiDropMode = "G" } end
        ctld.utils.notifyCoalition = function(msg) said[#said + 1] = msg end
        cm._aiPilotNames[unitName] = true
        cm._aiTransportVehicle[unitName] = { type = "__NoSuchVehicle" }
        cm:onAILand({ id = world.event.S_EVENT_LAND, initiator = alive(unitName) })
    end)
    zm.getAIDropoffZoneAt, ctld.utils.notifyCoalition = realZone, realNotify
    cm._aiPilotNames[unitName], cm._aiTransportVehicle[unitName] = nil, nil
    local text = table.concat(said, " / ")
    check("BATCH5.403.4", "an unknown type is not announced as delivered, and the reason is told",
        ok and #said == 1 and string.find(text, ctld.tr("unknown vehicle type"), 1, true) ~= nil, ok and text or err)
    -- A destroyed group leaves the list at the next frame: look a little later.
    step(2, function()
        local left = {}
        for _, g in ipairs(coalition.getGroups(BLUE, Group.Category.GROUND)) do
            if string.find(g:getName(), "NoSuch", 1, true) then left[#left + 1] = g:getName() end
        end
        check("BATCH5.403.5", "no placeholder is left on the field", #left == 0, table.concat(left, ","))
    end)
end

-- ── #403: an AA system CTLD does not know is not announced as delivered either ─────────────────────
local function unknownSystemPart(unitName)
    local cm = CTLDCoreManager.getInstance()
    local realZone, realNotify = zm.getAIDropoffZoneAt, ctld.utils.notifyCoalition
    local said = {}
    local ok, err = pcall(function()
        zm.getAIDropoffZoneAt = function() return { aiDropMode = "G" } end
        ctld.utils.notifyCoalition = function(msg) said[#said + 1] = msg end
        cm._aiPilotNames[unitName] = true
        cm._aiTransportVehicle[unitName] = { type = "__NoSuchSystem", isAASystem = true }
        cm:onAILand({ id = world.event.S_EVENT_LAND, initiator = alive(unitName) })
    end)
    zm.getAIDropoffZoneAt, ctld.utils.notifyCoalition = realZone, realNotify
    cm._aiPilotNames[unitName], cm._aiTransportVehicle[unitName] = nil, nil
    local text = table.concat(said, " / ")
    check("BATCH5.403.6", "an unknown AA system is not announced as delivered, and the reason is told",
        ok and #said == 1 and string.find(text, ctld.tr("unknown system"), 1, true) ~= nil, ok and text or err)
end

-- ── #409: target entries ─────────────────────────────────────────────────────────────────────────
local function targetPart()
    local jtac = jm:getJTACByName(JTAC)
    local function labels()
        local out = {}
        local m = { addSubMenu = function() end,
            addCommand = function(_, _, name, _, args) if args and args.targetName then out[#out + 1] = name end end }
        jtac._targetTypes = nil
        jm:_buildTargetSelection(JTAC, jtac, m, 990431)
        return out
    end
    local first, second = labels(), labels()
    check("BATCH5.409.1", "two target types listed by type alone", #first == 2
        and not string.find(table.concat(first, ","), "(", 1, true), table.concat(first, ","))
    check("BATCH5.409.2", "same labels in the same order on the next build",
        table.concat(first, ",") == table.concat(second, ","), table.concat(second, ","))
end

local ok, err = pcall(function()
    for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
        for _, u in ipairs(coalition.getPlayers(side) or {}) do
            local p = u:getPoint()
            assert((p.x - ANCHOR.x) ^ 2 + (p.z - ANCHOR.z) ^ 2 > 2000 ^ 2, "a player is near the test area")
        end
    end
    zm._troopZones[ZONE] = CTLDTroopZone:new({ dcsName = ZONE, zoneName = ZONE, coalition = BLUE,
        center = at(0, 600), radius = 100, isWaypoint = true, active = true })
    ground(ENEMY, RED_COUNTRY, { { ENEMY .. "_bmp", "BMP-2", at(900, 0) }, { ENEMY .. "_truck", "Ural-375", at(900, 40) } })
    local g = Group.getByName(ENEMY)
    g:getController():setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD)
    ground(TEAM, BLUE_COUNTRY, {
        { MORTAR, "2B11 mortar", at(0, 0) }, { "SVNT-" .. TEAM .. "_r1", "Soldier M4", at(0, 3) },
        { JTAC, "JTAC", at(0, 6) }, { TEAM .. "_r2", "Soldier M4", at(0, 9) } })
    Group.getByName(TEAM):getController():setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD)

    step(3, function()
        check("BATCH5.407.0", "the dropped JTAC is registered", jm:startLaseTroopUnit(JTAC, { smokeEnabled = false }) ~= nil)
        menuPart()

        -- #403
        local transport = alive("SVNT-" .. TEAM .. "_r1")
        local a = vs:spawnDeliveredVehicle("Hummer", transport, at(-150, 0))
        local b = vs:spawnDeliveredVehicle("Hummer", transport, at(-150, 30))
        delivered = { a, b }
        check("BATCH5.403.1", "two deliveries, two names, both on the field",
            a and b and a ~= b and Group.getByName(a) ~= nil and Group.getByName(b) ~= nil, tostring(a) .. " / " .. tostring(b))
        local registered = 0
        for _, v in pairs(vs._vehicles) do
            if v.spawnData and (v.spawnData.groupName == a or v.spawnData.groupName == b) then registered = registered + 1 end
        end
        check("BATCH5.403.2", "both are CTLD vehicles", registered == 2, registered)
        if a then
            local from = Group.getByName(a):getUnit(1):getPoint()
            tm:_orderDropped(a, from, BLUE, "zoneOnly")
            step(45, function()
                local p = Group.getByName(a):getUnit(1):getPoint()
                local moved = math.sqrt((p.x - from.x) ^ 2 + (p.z - from.z) ^ 2)
                check("BATCH5.403.3", "a delivered vehicle goes to its zone", moved > 30, string.format("%.0f m", moved))
            end)
        end

        step(15, function()
            unknownTypePart("SVNT-" .. TEAM .. "_r1")
            unknownSystemPart("SVNT-" .. TEAM .. "_r1")
            check("BATCH5.407.1", "the JTAC lases before the march", lasing())
            targetPart()
            local spotAtDeparture = spot()
            tm:_orderDropped(TEAM, alive(JTAC):getPoint(), BLUE, "zoneOnly")
            step(20, function()
                check("BATCH5.406.1", "departure: the mortar is carried", alive(MORTAR) == nil and tm._marches[TEAM] ~= nil)
                check("BATCH5.407.2", "the JTAC lases from a new spot after the departure recreation",
                    lasingAnew(spotAtDeparture))
                -- DCS refusing the recreation: addGroup answers with nothing for this group only.
                local spotBeforeArrival = spot()
                coalition.addGroup = function(c, cat, data)
                    if data.name == TEAM then return nil end
                    return realAddGroup(c, cat, data)
                end
                local waited = 0
                local function waitRefusal()
                    local march = tm._marches[TEAM]
                    if march and march.warned then
                        check("BATCH5.406.2", "refused at the end: the march is kept, the team still there",
                            alive(MORTAR) == nil and alive(JTAC) ~= nil)
                        coalition.addGroup = realAddGroup
                        step(20, function()
                            check("BATCH5.406.3", "tried again: the mortar is back and the march is over",
                                alive(MORTAR) ~= nil and tm._marches[TEAM] == nil)
                            check("BATCH5.407.3", "the JTAC lases from a new spot after the arrival recreation",
                                lasingAnew(spotBeforeArrival))
                            finish()
                        end)
                        return
                    end
                    waited = waited + 5
                    if waited > 480 or not march then
                        check("BATCH5.406.2", "the march reached its end", false, march and "timeout" or "march gone")
                        finish()
                        return
                    end
                    step(5, waitRefusal)
                end
                step(5, waitRefusal)
            end)
        end)
    end)
end)
if not ok then
    failures[#failures + 1] = "setup: " .. tostring(err)
    finish()
end
end

return _SCN_BATCH5_RESULT

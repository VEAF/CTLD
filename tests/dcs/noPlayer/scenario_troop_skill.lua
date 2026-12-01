---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- TSK — FEAT-TROOP-SKILL live smoke test (ticket 03).
--
--   1. The troopSkill setting is loaded (its value read back; Excellent unless the mission's configuration sets it).
--   2. CTLDTroopManager:setTroopSkill refuses an unknown value (false) and accepts a DCS level (true).
--   3. A troop group spawned by script after the call appears, and every unit CTLD handed to DCS carries that level.
--
-- DCS exposes no getter for a unit's skill: the scenario records what CTLD hands to coalition.addGroup (a wrapper around
-- the real function, removed at the end) and checks that DCS created the group. The group is spawned 5 km from the first
-- BLUE player (or east of Batumi without one). Everything is undone at the end: the group destroyed and forgotten by
-- CTLD, the level set during the test cleared (CTLD is back to troopSkill), coalition.addGroup restored.
--
-- Result: _SCN_TSK_RESULT  ("[TSK] PASS n/n" | "[TSK] FAIL ..." | "[TSK] ABORT ...")
-- =============================================================================

if not ctld or not ctld.utils or not CTLDTroopManager or not CTLDTroopManager.setTroopSkill then
    _SCN_TSK_RESULT = "[TSK] ABORT: CTLD not initialized, or built without FEAT-TROOP-SKILL"
    return _SCN_TSK_RESULT
end
if _SCN_TSK_RUNNING then return _SCN_TSK_RESULT or "[TSK] RUNNING" end
_SCN_TSK_RUNNING = true
_SCN_TSK_RESULT  = "[TSK] STARTED"

do
local TAG   = "[TSK]"
local BLUE  = coalition.side.BLUE
local SKILL = "Good"   -- differs from the default, so the check proves the call took effect
local passed, failed, reasons = 0, 0, {}

local function log(fmt, ...) ctld.utils.log("INFO", "%s " .. fmt, TAG, ...) end
local function check(id, ok, msg)
    if ok then passed = passed + 1; log("PASS %s", id)
    else failed = failed + 1; reasons[#reasons + 1] = id .. ": " .. msg; log("FAIL %s — %s", id, msg) end
end

local tm = CTLDTroopManager.getInstance()

-- Where the group appears: far from the player's aircraft.
local origin
local player = coalition.getPlayers(BLUE)[1]
if player then
    origin = player:getPoint()
else
    local batumi = Airbase.getByName("Batumi")
    origin = batumi and batumi:getPoint()
end
if not origin then
    _SCN_TSK_RUNNING = false
    _SCN_TSK_RESULT  = "[TSK] ABORT: no BLUE player and no Batumi airbase to place the group"
    return _SCN_TSK_RESULT
end
local spawnPt = { x = origin.x, z = origin.z + 5000 }
spawnPt.y = land.getHeight({ x = spawnPt.x, y = spawnPt.z })

-- 1. The setting
local setting = ctld.gs("troopSkill")
log("troopSkill = %s", tostring(setting))
local levels = { Average = true, Good = true, High = true, Excellent = true, Random = true }
check("1 troopSkill is loaded and is a DCS level", levels[setting] == true, "troopSkill=" .. tostring(setting))

-- 2. setTroopSkill
local refused  = tm:setTroopSkill("Expert")
check("2.1 setTroopSkill('Expert') is refused", refused == false, "returned " .. tostring(refused))
local accepted = tm:setTroopSkill(SKILL)
check("2.2 setTroopSkill('" .. SKILL .. "') is accepted", accepted == true, "returned " .. tostring(accepted))

-- 3. A group spawned by script after the call
local handed = {}   -- [group name] = { skills of its units }
local origAddGroup = coalition.addGroup
coalition.addGroup = function(countryId, category, data)
    if type(data) == "table" and type(data.units) == "table" and data.name then
        local skills = {}
        for i, u in ipairs(data.units) do skills[i] = u.skill end
        handed[data.name] = skills
    end
    return origAddGroup(countryId, category, data)
end

local okSpawn = tm:spawnGroupAtPoint("blue", 4, spawnPt, 10, 0)
coalition.addGroup = origAddGroup
check("3.1 spawnGroupAtPoint succeeds", okSpawn == true, "returned " .. tostring(okSpawn))

local groupName
for name in pairs(handed) do groupName = name end
local skills = groupName and handed[groupName] or {}
local allSkill = #skills > 0
for _, s in ipairs(skills) do if s ~= SKILL then allSkill = false end end
check("3.2 every unit handed to DCS carries the level set by setTroopSkill", allSkill,
      "group=" .. tostring(groupName) .. " skills=" .. table.concat(skills, ","))
log("group %s: %d unit(s) handed with skill %s", tostring(groupName), #skills, SKILL)

local function finish()
    if groupName then
        local g = Group.getByName(groupName)
        if g and g:isExist() then g:destroy() end
        tm:_removeFromDropped(BLUE, groupName)
    end
    tm._troopSkillNow = nil   -- back to troopSkill, as at mission start
    local total = passed + failed
    if failed == 0 then
        _SCN_TSK_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_TSK_RESULT = string.format("%s FAIL %d/%d: %s", TAG, failed, total, table.concat(reasons, " | "))
    end
    log("%s (cleanup done)", _SCN_TSK_RESULT)
    _SCN_TSK_RUNNING = false
end

-- DCS creates the units about a second after addGroup.
timer.scheduleFunction(function()
    local ok, err = pcall(function()
        local g = groupName and Group.getByName(groupName)
        local n = (g and g:isExist()) and #g:getUnits() or 0
        check("3.3 the group exists in DCS with its units", n == #skills and n > 0,
              "group=" .. tostring(groupName) .. " units=" .. n .. " handed=" .. #skills)
    end)
    if not ok then check("3.3 the group exists in DCS with its units", false, tostring(err)) end
    finish()
    return nil
end, nil, timer.getTime() + 3)

return _SCN_TSK_RESULT
end

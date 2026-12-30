---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_mission_cargo.lua
-- CTLD — VEAF/CTLD#452 and #454, the v1 script functions: troops asked by number or composition appear as asked;
--   ctld.cratesInZone counts the cargo placed in the Mission Editor. About 10 seconds, far from every player.
--
-- Return contract: "[SCN-V1SCRIPT] STARTED" then "[SCN-V1SCRIPT] PASS <p>/<t>" | "... FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-V1SCRIPT
-- @version   1.0 — 2026-12-30
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_V1SCRIPT_RESULT = "[SCN-V1SCRIPT] ABORT: CTLD not initialized"
    return _SCN_V1SCRIPT_RESULT
end
if _SCN_V1SCRIPT_RUNNING then return _SCN_V1SCRIPT_RESULT end
_SCN_V1SCRIPT_RUNNING = true
_SCN_V1SCRIPT_RESULT  = "[SCN-V1SCRIPT] STARTED"

do
local TAG, FLAG = "[SCN-V1SCRIPT]", "scnV1CargoFlag"
local side = coalition.side.BLUE
local tm = CTLDTroopManager.getInstance()
local passed, failures, groups = 0, {}, {}
local origZone = trigger.misc.getZone

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function finish()
    pcall(function()
        trigger.misc.getZone = origZone
        for _, n in ipairs(groups) do local g = Group.getByName(n); if g then g:destroy() end end
    end)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_V1SCRIPT_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_V1SCRIPT_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_V1SCRIPT_RUNNING = false
end

local function spawned(number, z)
    local p = { x = -323000, y = land.getHeight({ x = -323000, y = z }), z = z }
    local list = tm._droppedGroups[side]
    local before = #list
    ctld.spawnGroupAtPoint("blue", number, p, 0) -- returns nothing, as in v1
    if #list == before then return "refused" end
    local name = list[#list]
    groups[#groups + 1] = name
    local types = {}
    for _, u in ipairs(Group.getByName(name):getUnits()) do
        local t = u:getTypeName() .. (u:getName():find("JTAC", 1, true) and " (JTAC)" or "")
        types[#types + 1] = t
    end
    table.sort(types)
    return table.concat(types, ", ")
end

local ok, err = pcall(function()
    local four = spawned(4, 633105)
    check("A", "4 soldiers: two MG and two AT",
        four == "Paratrooper RPG-16, Paratrooper RPG-16, Soldier M249, Soldier M249", four)
    local asked = spawned({ jtac = 1, inf = 3 }, 633505)
    check("B", "a composition with its JTAC",
        asked == "Soldier M4 GRG, Soldier M4 GRG, Soldier M4 GRG, Soldier M4 GRG (JTAC)", asked)

    local cargo = StaticObject.getByName("cr1-1")
    assert(cargo, "mission cargo cr1-1 not found")
    local c = cargo:getPoint()
    trigger.misc.getZone = function(name)
        if name == "scnV1Zone" then return { point = { x = c.x, y = c.y, z = c.z }, radius = 1 } end
        return origZone(name)
    end
    ctld.cratesInZone("scnV1Zone", FLAG)
    check("C", "the mission cargo is counted", trigger.misc.getUserFlag(FLAG) == 1, trigger.misc.getUserFlag(FLAG))
end)
if not ok then failures[#failures + 1] = "error: " .. tostring(err) end
finish()
end

return _SCN_V1SCRIPT_RESULT

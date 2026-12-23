---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- PAL — FIX-PARACHUTE-ALL-LOOP (issue #385): "Parachute All" below the minimum altitude must return.
--
-- One AI C-130J-30, PAL_C130 (unit PAL_C130-1), starts on the ground at Kutaisi, so far below
-- parachuteMinAltitudeTroops. Two troop groups are put in its hold and "Parachute All" is called by script.
-- Before the fix this call never returned and froze DCS: run this scenario on the fixed build only.
-- Checks: the call returns, both groups are still aboard, the altitude message is shown once, and mission time
-- keeps advancing (checked 2 s later by a timer). The C-130J and its hold are removed by finish.
--
-- Result: _SCN_PAL_RESULT  ("[PAL] PASS n/n" | "[PAL] FAIL ..." | "[PAL] ABORT ...")
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_PAL_RESULT = "[PAL] ABORT: CTLD not initialized"
    return _SCN_PAL_RESULT
end
if _SCN_PAL_RUNNING then return _SCN_PAL_RESULT or "[PAL] RUNNING" end

local TR_GROUP, TR_UNIT = "PAL_C130", "PAL_C130-1"
local BLUE = coalition.side.BLUE
local airbase = Airbase.getByName("Kutaisi")
if not airbase then
    _SCN_PAL_RESULT = "[PAL] ABORT: no Kutaisi airbase"
    return _SCN_PAL_RESULT
end
if Group.getByName(TR_GROUP) then
    _SCN_PAL_RESULT = "[PAL] ABORT: a group " .. TR_GROUP .. " already exists"
    return _SCN_PAL_RESULT
end

-- Never spawn near a live player: the C-130J stands 1.5 km off the airbase reference point, and the scenario
-- aborts if any player is within 3 km of it.
local ref = airbase:getPoint()
local at  = { x = ref.x + 1500, z = ref.z }
for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
    for _, p in ipairs(coalition.getPlayers(side) or {}) do
        local pp = p:getPoint()
        if math.sqrt((pp.x - at.x) ^ 2 + (pp.z - at.z) ^ 2) < 3000 then
            _SCN_PAL_RESULT = "[PAL] ABORT: a player is within 3 km of the spawn point"
            return _SCN_PAL_RESULT
        end
    end
end

coalition.addGroup(country.id.USA, Group.Category.AIRPLANE, {
    name = TR_GROUP, task = "Transport", uncontrolled = true,
    route = { points = {
        { x = at.x, y = at.z, alt = land.getHeight({ x = at.x, y = at.z }), alt_type = "BARO",
          type = "TakeOffGround", action = "From Ground Area", speed = 0 },
    } },
    units = { { name = TR_UNIT, type = "C-130J-30", x = at.x, y = at.z, heading = 0, skill = "High",
                payload = { fuel = 10000, flare = 0, chaff = 0, gun = 100 } } },
})

local tm   = CTLDTroopManager.getInstance()
local tr   = Unit.getByName(TR_UNIT)
local grp  = Group.getByName(TR_GROUP)
local passed, total, fails = 0, 0, {}
local function check(ok, what)
    total = total + 1
    if ok then passed = passed + 1 else table.insert(fails, what) end
end

local saved = { out = trigger.action.outTextForGroup }
local function finish()
    trigger.action.outTextForGroup = saved.out
    tm._inTransit[TR_UNIT] = nil
    local g = Group.getByName(TR_GROUP)
    if g then pcall(g.destroy, g) end
    _SCN_PAL_RUNNING = nil
    if #fails == 0 then
        _SCN_PAL_RESULT = string.format("[PAL] PASS %d/%d", passed, total)
    else
        _SCN_PAL_RESULT = string.format("[PAL] FAIL %d/%d: %s", total - passed, total, table.concat(fails, "; "))
    end
end

if not (tr and grp) then
    finish()
    _SCN_PAL_RESULT = "[PAL] ABORT: the C-130J-30 did not spawn"
    return _SCN_PAL_RESULT
end

local pt  = tr:getPoint()
local agl = pt.y - land.getHeight({ x = pt.x, y = pt.z })
local min = tonumber(ctld.gs("parachuteMinAltitudeTroops")) or 0
check(agl < min, string.format("transport not below the minimum (%.0f m AGL, min %.0f)", agl, min))

local playerObj = { unitName = TR_UNIT, groupId = grp:getID(), groupName = TR_GROUP, coalition = BLUE }
local texts = {}
trigger.action.outTextForGroup = function(gid, text, ...)
    if gid == playerObj.groupId then table.insert(texts, text) end
    return saved.out(gid, text, ...)
end

tm._inTransit[TR_UNIT] = {
    CTLDTroopGroup:new({ templateName = "PAL Group A", unitTotal = 2, weight = 200, coalitionId = BLUE }),
    CTLDTroopGroup:new({ templateName = "PAL Group B", unitTotal = 2, weight = 200, coalitionId = BLUE }),
}

local ok, err = pcall(tm.parachuteAll, tm, tr, playerObj)   -- before the fix: never returns
check(ok, "parachuteAll raised: " .. tostring(err))
local list = tm._inTransit[TR_UNIT]
check(list and #list == 2, "groups aboard after the call: " .. tostring(list and #list))
local tooLow = 0
for _, t in ipairs(texts) do if t:find("Altitude too low", 1, true) then tooLow = tooLow + 1 end end
check(tooLow == 1, "altitude messages: " .. tooLow)

_SCN_PAL_RUNNING = true
_SCN_PAL_RESULT  = "[PAL] STARTED"
local t0 = timer.getTime()
timer.scheduleFunction(function()
    check(timer.getTime() > t0, "mission time did not advance")
    finish()
    return nil
end, nil, t0 + 2)
return _SCN_PAL_RESULT

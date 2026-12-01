---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- IMT — FEAT-IMMOBILE-TYPES-MARCH ticket 04 (ADR 0031): a dropped group marches with its mortar and its DCS JTAC.
--
-- A test template (2 riflemen, a 2B11 mortar and its servant, a JTAC of the DCS "JTAC" type through componentTypes) is
-- spawned by CTLD's object registry 4 km north-east of Batumi's runway centre (several km from any player), registered
-- as dropped, and sent on a 300 m route through CTLD's one routing function.
--   D. departure: the mortar is off the field and recorded as carried; the JTAC walks as a rifleman under its name.
--   M. march: the group moves.
--   A. end of the march: the mortar stands 1 m from its servant, the JTAC has its own type, the group is still dropped.
-- The group stays on the ground for the user's visual check until the stage "CLEAN" removes it.
--
-- Globals: _SCN_IMT_STAGE = "CLEAN" before an injection removes the group. Result: _SCN_IMT_RESULT.
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_IMT_RESULT = "[IMT] ABORT: CTLD not initialized"
    return _SCN_IMT_RESULT
end
if _SCN_IMT_RUNNING then return _SCN_IMT_RESULT or "[IMT] RUNNING" end
local tm = CTLDTroopManager.getInstance()

if _SCN_IMT_STAGE == "CLEAN" then
    local n = 0
    for _, name in ipairs(_SCN_IMT_GROUND or {}) do
        local g = Group.getByName(name)
        if g then pcall(g.destroy, g); n = n + 1 end
        tm._marches[name] = nil
        tm._droppedTemplates[name] = nil
        local list = tm._droppedGroups[coalition.side.BLUE] or {}
        for i = #list, 1, -1 do if list[i] == name then table.remove(list, i) end end
    end
    _SCN_IMT_GROUND, _SCN_IMT_STAGE = nil, nil
    _SCN_IMT_RESULT = string.format("[IMT] PASS 1/1 (CLEAN: %d group(s) removed)", n)
    return _SCN_IMT_RESULT
end

if not tm._giveRoute then
    _SCN_IMT_RESULT = "[IMT] ABORT: this CTLD.lua has no march of immobile units (reload the mission on the new build)"
    return _SCN_IMT_RESULT
end
local airbase = Airbase.getByName("Batumi")
local runway  = airbase and (airbase:getRunways() or {})[1]
if not runway then
    _SCN_IMT_RESULT = "[IMT] ABORT: no Batumi runway"
    return _SCN_IMT_RESULT
end
_SCN_IMT_RUNNING = true
_SCN_IMT_RESULT  = "[IMT] STARTED"

do
local TAG, BLUE = "[IMT]", coalition.side.BLUE
local passed, failed, reasons = 0, 0, {}
local function log(fmt, ...) ctld.utils.log("INFO", "%s " .. fmt, TAG, ...) end
local function check(id, ok, msg)
    if ok then passed = passed + 1; log("PASS %s", id)
    else failed = failed + 1; reasons[#reasons + 1] = id .. ": " .. msg; log("FAIL %s — %s", id, msg) end
end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

-- ── where: 4 km north-east of the runway centre, a 300 m route further north-east ──
local R = runway.position
local a = math.rad(45)
local start = { x = R.x + 4000 * math.cos(a), z = R.z + 4000 * math.sin(a) }
start.y = land.getHeight({ x = start.x, y = start.z })
local dest = { x = start.x + 300 * math.cos(a), z = start.z + 300 * math.sin(a) }
dest.y = land.getHeight({ x = dest.x, y = dest.z })

-- ── the group: a test template with a mortar, its servant and a DCS JTAC ──
local tmpl = _SCN_IMT_TMPL
if not tmpl then
    tmpl = { name = "IMT Mix", inf = 2, mortar = 1, jtac = 1,
             componentTypes = { jtac = { [1] = "JTAC", [2] = "JTAC" } } }
    tm:_registerOneTemplate(tmpl)
    _SCN_IMT_TMPL = tmpl
end
local grp = CTLDObjectRegistry.spawnObject(tmpl._dbKey, BLUE, ctld.utils.resolveCountryId(BLUE), start.x, start.z, 0,
    { circleRadius = 5 })
if not grp then
    _SCN_IMT_RUNNING = false
    _SCN_IMT_RESULT = "[IMT] ABORT: the test group could not be spawned"
    return _SCN_IMT_RESULT
end
local name = grp:getName()
table.insert(tm._droppedGroups[BLUE], name)
tm._droppedTemplates[name] = { key = tmpl._dbKey, name = tmpl.name, weight = 100 * (tmpl.total or 5), total = tmpl.total }
_SCN_IMT_GROUND = _SCN_IMT_GROUND or {}
table.insert(_SCN_IMT_GROUND, name)

local mortarName, servantName, jtacName
local units = grp:getUnits()
for i, u in ipairs(units) do
    if u:getTypeName() == "2B11 mortar" then
        mortarName = u:getName()
        local nextU = units[i + 1]
        servantName = nextU and nextU:getName()
    elseif u:getName():match("^JTAC") then
        jtacName = u:getName()
    end
end
log("group '%s' spawned: mortar %s, servant %s, JTAC %s (%s)", name, tostring(mortarName), tostring(servantName),
    tostring(jtacName), jtacName and Unit.getByName(jtacName):getTypeName() or "?")

-- the end-of-march log line
local ended
local origLog = ctld.utils.log
ctld.utils.log = function(level, fmt, ...)
    local ok, text = pcall(string.format, fmt, ...)
    if ok and text:find("march: '" .. name .. "'", 1, true) and (text:find("arrived", 1, true) or text:find("stopped", 1, true)) then
        ended = text
    end
    return origLog(level, fmt, ...)
end

local function finish()
    ctld.utils.log = origLog
    _SCN_IMT_RUNNING = false
    if failed == 0 then
        _SCN_IMT_RESULT = string.format("%s PASS %d/%d", TAG, passed, passed)
    else
        _SCN_IMT_RESULT = string.format("%s FAIL %d/%d: %s", TAG, failed, passed + failed, table.concat(reasons, " | "))
    end
    trigger.action.outText(_SCN_IMT_RESULT, 15)
    log("%s", _SCN_IMT_RESULT)
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then failed = failed + 1; reasons[#reasons + 1] = "error: " .. tostring(err); finish() end
        return nil
    end, nil, timer.getTime() + seconds)
end

check("S.0 the template has a mortar, its servant and a DCS JTAC",
    mortarName ~= nil and servantName ~= nil and servantName:match("^SVNT") ~= nil and jtacName ~= nil
    and Unit.getByName(jtacName):getTypeName() == "JTAC",
    string.format("mortar %s, servant %s, JTAC %s", tostring(mortarName), tostring(servantName), tostring(jtacName)))

-- ── departure: the route through CTLD's one routing function ──
tm:_scheduleRoute(name, start, dest)
local leader0
after(4, function()
    local march = tm._marches[name]
    check("D.1 the mortar is off the field and carried", Unit.getByName(mortarName) == nil and march ~= nil
        and march.carried[1] ~= nil and march.carried[1].name == mortarName, "mortar on the field or not recorded")
    local j = Unit.getByName(jtacName)
    check("D.2 the JTAC walks as a rifleman under its name", j ~= nil and j:getTypeName() ~= "JTAC",
        "JTAC " .. tostring(j and j:getTypeName()))
    local g = Group.getByName(name)
    leader0 = g and g:getUnit(1) and g:getUnit(1):getPoint()
    after(40, function()
        local g2 = Group.getByName(name)
        local p = g2 and g2:getUnit(1) and g2:getUnit(1):getPoint()
        check("M.1 the group moves", p ~= nil and leader0 ~= nil and dist(p, leader0) > 20,
            string.format("moved %.0f m", p and leader0 and dist(p, leader0) or -1))
        -- wait for the end of the march (up to 5 min)
        local t0 = timer.getTime()
        timer.scheduleFunction(function(_, t)
            if tm._marches[name] and timer.getTime() - t0 < 300 then return t + 5 end
            local ok, err = pcall(function()
                check("A.0 the march ended", tm._marches[name] == nil, "still marching after 300 s")
                log("end of the march: %s", tostring(ended))
                local m, s, jj = Unit.getByName(mortarName), Unit.getByName(servantName), Unit.getByName(jtacName)
                check("A.1 the mortar is back beside its servant", m ~= nil and s ~= nil
                    and m:getTypeName() == "2B11 mortar" and dist(m:getPoint(), s:getPoint()) <= 1.5,
                    "mortar " .. tostring(m and m:getTypeName()))
                check("A.2 the JTAC has its own type", jj ~= nil and jj:getTypeName() == "JTAC",
                    "JTAC " .. tostring(jj and jj:getTypeName()))
                local still = false
                for _, n in ipairs(tm._droppedGroups[BLUE] or {}) do if n == name then still = true end end
                check("A.3 the group is still a dropped group", still, "not in the dropped groups")
                if m then log("mortar at %.0f m from the destination", dist(m:getPoint(), dest)) end
            end)
            if not ok then failed = failed + 1; reasons[#reasons + 1] = "error: " .. tostring(err) end
            finish()
            return nil
        end, nil, timer.getTime() + 5)
    end)
end)
return _SCN_IMT_RESULT
end

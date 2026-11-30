---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- JSA — FIX-JTAC-STOP-AUTOLASE ticket 02 (#333): a JTAC stopped then started again by script lases again.
--
-- VMCT spawns a JTAC from a map marker with stopAutoLase(name) then autoLase(name, ...), on a group named after its
-- laser code. This scenario does the same three times on 'JTAC 1 6 8 8', 4 km north-east of Batumi's runway (several
-- km from any player), with an unarmed enemy truck 800 m beyond it, both on weapon hold.
--   L0. autoLase: the JTAC lases on 1688.
--   For each of three cycles:
--     a. stopAutoLase: the JTAC is deregistered.
--     b. autoLase in the same millisecond: a new registry entry, out of standby, code 1688.
--     c. it lases again on 1688.
--     d. a single loop: over 45 s, no two passes of its auto-lase loop closer than the search interval.
-- Everything is removed at the end (the JTAC deregistered, both groups destroyed, the loop counter removed).
--
-- Result: _SCN_JSA_RESULT  ("[JSA] PASS n/n" | "[JSA] FAIL ..." | "[JSA] ABORT ...")
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_JSA_RESULT = "[JSA] ABORT: CTLD not initialized"
    return _SCN_JSA_RESULT
end
if _SCN_JSA_RUNNING then return _SCN_JSA_RESULT or "[JSA] RUNNING" end
if not CTLDJTACManager._autoLaseLoopFor then
    _SCN_JSA_RESULT = "[JSA] ABORT: this CTLD.lua predates the fix (reload the mission on the new build)"
    return _SCN_JSA_RESULT
end
local NAME, TARGET = "JTAC 1 6 8 8", "JSA target"
if Group.getByName(NAME) or Group.getByName(TARGET) or CTLDJTACManager.getInstance():getJTACByName(NAME) then
    _SCN_JSA_RESULT = "[JSA] ABORT: '" .. NAME .. "' or '" .. TARGET .. "' already exists"
    return _SCN_JSA_RESULT
end
local airbase = Airbase.getByName("Batumi")
local runway  = airbase and (airbase:getRunways() or {})[1]
if not runway then
    _SCN_JSA_RESULT = "[JSA] ABORT: no Batumi runway"
    return _SCN_JSA_RESULT
end
local redCountry
for _, id in pairs(country.id) do
    if coalition.getCountryCoalition(id) == coalition.side.RED then redCountry = id; break end
end
if not redCountry then
    _SCN_JSA_RESULT = "[JSA] ABORT: no red country in this mission"
    return _SCN_JSA_RESULT
end
_SCN_JSA_RUNNING = true
_SCN_JSA_RESULT  = "[JSA] STARTED"

do
local TAG, CODE, CYCLES, WINDOW = "[JSA]", 1688, 3, 45
local mgr = CTLDJTACManager.getInstance()
local passed, failed, reasons = 0, 0, {}

local function log(fmt, ...) ctld.utils.log("INFO", "%s " .. fmt, TAG, ...) end
local function check(id, ok, msg)
    if ok then passed = passed + 1; log("PASS %s", id)
    else failed = failed + 1; reasons[#reasons + 1] = id .. ": " .. msg; log("FAIL %s — %s", id, msg) end
end

-- ── the ground: JTAC 4 km north-east of the runway centre, target up to 1 km beyond, in sight ──
local R = runway.position
local function at(d)
    local a = math.rad(45)
    local p = { x = R.x + d * math.cos(a), z = R.z + d * math.sin(a) }
    p.y = land.getHeight({ x = p.x, y = p.z })
    return p
end
local J, T = at(4000), nil
for d = 4600, 5000, 100 do
    local cand = at(d)
    if land.isVisible({ x = J.x, y = J.y + 2, z = J.z }, { x = cand.x, y = cand.y + 2, z = cand.z }) then T = cand; break end
end
if not T then
    _SCN_JSA_RUNNING = false
    _SCN_JSA_RESULT = "[JSA] ABORT: no target point in sight of the JTAC"
    return _SCN_JSA_RESULT
end

local function holdFire(name)
    local g = Group.getByName(name)
    local c = g and g:getController()
    if c then c:setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD) end
end
local function ground(countryId, name, typeName, p)
    coalition.addGroup(countryId, Group.Category.GROUND, {
        name = name, task = "Ground Nothing",
        units = { { name = name .. "-1", type = typeName, x = p.x, y = p.z, heading = 0, skill = "Average" } },
    })
    holdFire(name)
end
ground(redCountry, TARGET, "Ural-375", T)
ground(country.id.USA, NAME, "Hummer", J)

-- ── observation: every pass of the auto-lase loop of NAME, with its time ─────
local passes = {}
mgr._autoLaseLoop = function(self, gn, t)
    if gn == NAME then passes[#passes + 1] = timer.getTime() end
    return CTLDJTACManager._autoLaseLoop(self, gn, t)
end

local function finish()
    mgr._autoLaseLoop = nil
    if mgr:getJTACByName(NAME) then mgr:stopAutoLase(NAME) end
    for _, n in ipairs({ NAME, TARGET }) do
        local g = Group.getByName(n)
        if g then pcall(g.destroy, g) end
    end
    _SCN_JSA_RUNNING = false
    if failed == 0 then
        _SCN_JSA_RESULT = string.format("%s PASS %d/%d", TAG, passed, passed)
    else
        _SCN_JSA_RESULT = string.format("%s FAIL %d/%d: %s", TAG, failed, passed + failed, table.concat(reasons, " | "))
    end
    trigger.action.outText(_SCN_JSA_RESULT, 15)
    log("%s", _SCN_JSA_RESULT)
end

local function lasing()
    local j = mgr:getJTACByName(NAME)
    return j and j.currentTarget and j.laserSpot and j.laserCode == CODE and j or nil
end

-- Polls fn every second for up to timeout seconds, then calls done(result).
local function waitFor(fn, timeout, done)
    local t0 = timer.getTime()
    timer.scheduleFunction(function(_, t)
        if not _SCN_JSA_RUNNING then return nil end
        local ok, res = pcall(fn)
        if ok and res then done(res); return nil end
        if timer.getTime() - t0 > timeout then done(nil); return nil end
        return t + 1
    end, nil, timer.getTime() + 1)
end

local function after(seconds, fn)
    timer.scheduleFunction(function() if _SCN_JSA_RUNNING then fn() end return nil end, nil, timer.getTime() + seconds)
end

local function protected(fn)
    local ok, err = pcall(fn)
    if not ok then
        failed = failed + 1
        reasons[#reasons + 1] = "error: " .. tostring(err)
        finish()
    end
    return ok
end

local search = tonumber(ctld.gs("JTAC_searchIntervalSeconds")) or 10

local cycle
-- d. one loop: over WINDOW seconds, the passes of NAME's loop are never closer than the search interval
local function measure(i)
    local from = #passes + 1
    after(WINDOW, function()
        protected(function()
            local n, minGap = 0, math.huge
            for k = from, #passes do
                n = n + 1
                if k > from then minGap = math.min(minGap, passes[k] - passes[k - 1]) end
            end
            check(string.format("C%d.d a single loop (%d passes in %d s)", i, n, WINDOW),
                n >= 2 and minGap >= search - 0.5,
                string.format("%d passes, closest %.1f s apart", n, minGap))
            if i < CYCLES then cycle(i + 1) else finish() end
        end)
    end)
end

cycle = function(i)
    protected(function()
        local before = mgr:getJTACByName(NAME)
        mgr:stopAutoLase(NAME)
        check(string.format("C%d.a the stop deregisters the JTAC", i), mgr:getJTACByName(NAME) == nil,
            "still registered")
        local j = mgr:autoLase(NAME, CODE, false, "all", trigger.smokeColor.Red)
        check(string.format("C%d.b the start registers a new JTAC, out of standby, on %d", i, CODE),
            j ~= nil and j ~= before and not j.standbyMode and j.laserCode == CODE,
            string.format("entry %s, new %s, standby %s, code %s", tostring(j ~= nil), tostring(j ~= before),
                tostring(j and j.standbyMode), tostring(j and j.laserCode)))
        waitFor(lasing, 40, function(l)
            check(string.format("C%d.c it lases again on %d", i, CODE), l ~= nil, "no laser after 40 s")
            if l then log("cycle %d: lasing '%s' on %d", i, l.currentTarget.unitName, l.laserCode) end
            measure(i)
        end)
    end)
end

-- L0: the first start
after(3, function()
    protected(function()
        holdFire(NAME); holdFire(TARGET)
        log("JTAC '%s' at %d m from the runway centre, target %d m beyond", NAME, 4000,
            math.floor(math.sqrt((T.x - J.x) ^ 2 + (T.z - J.z) ^ 2)))
        mgr:autoLase(NAME, CODE, false, "all", trigger.smokeColor.Red)
        waitFor(lasing, 40, function(l)
            check("L0 the JTAC lases on " .. CODE, l ~= nil, "no laser after 40 s")
            if l then cycle(1) else finish() end
        end)
    end)
end)
return _SCN_JSA_RESULT
end

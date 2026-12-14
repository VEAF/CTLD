---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- ATP — FEAT-PARASIM-PARADROP ticket 03 (ADR 0030): live check of the animated troop parachute, over Batumi.
--
-- One AI C-130, ATP_C130 (unit ATP_C130-1), flies a straight line from east-north-east of Batumi, over the centre of
-- the runway, towards the west-south-west, 450 m above the runway at 90 m/s. Three drops, three separate targets:
--   B. ParaSim hidden: a group through the virtual troops parachute, onto a point 4 km east-north-east of the runway;
--   C. ParaSim "not ready": a group through the virtual troops parachute, onto a point 1.2 km south-west of the runway;
--      each released early enough for CTLD's inertia to bring it onto its target; the log must say why ParaSim was
--      not used.
--   A. ParaSimNative usable: a mixed group (riflemen, M249, RPG, JTAC, mortar + servant) handed to ParaSim, released
--      so that the stick comes down on the runway. During the descent: each soldier exists under its final name.
--      Once down: the group recreated under its name with its real types and unit names, the servant 1 m from its
--      mortar, the JTAC registered for the laser, the group registered as dropped with its order given,
--      OnTroopsParachuteLanded once, the announcement with ParaSim's descent rate.
-- The C-130 flies straight on past the airfield and is removed by finish; every replaced function is restored.
--
-- Stages, for a visual check of each drop: the global _SCN_ATP_STAGE, set before the injection, picks one drop per
-- pass of the C-130: "A", "B" or "C" (default: all three in one pass). The dropped groups stay on the ground until
-- the stage "CLEAN", which removes them all.
--
-- Result: _SCN_ATP_RESULT  ("[ATP] PASS n/n" | "[ATP] FAIL ..." | "[ATP] ABORT ...")
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_ATP_RESULT = "[ATP] ABORT: CTLD not initialized"
    return _SCN_ATP_RESULT
end
if _SCN_ATP_RUNNING then return _SCN_ATP_RESULT or "[ATP] RUNNING" end
if _SCN_ATP_STAGE == "CLEAN" then
    local tm, n = CTLDTroopManager.getInstance(), 0
    for _, name in ipairs(_SCN_ATP_GROUND or {}) do
        local g = Group.getByName(name)
        if g then pcall(g.destroy, g); n = n + 1 end
        tm._droppedTemplates[name] = nil
        local list = tm._droppedGroups[coalition.side.BLUE] or {}
        for i = #list, 1, -1 do if list[i] == name then table.remove(list, i) end end
    end
    _SCN_ATP_GROUND, _SCN_ATP_STAGE = nil, nil
    _SCN_ATP_RESULT = string.format("[ATP] PASS 1/1 (CLEAN: %d ground group(s) removed)", n)
    return _SCN_ATP_RESULT
end
if not (CTLDTroopManager._parachuteAnimated and CTLDParaSim) then
    _SCN_ATP_RESULT = "[ATP] ABORT: this CTLD.lua has no animated troop parachute (reload the mission on the new build)"
    return _SCN_ATP_RESULT
end
local P = ParaSimNative
if not (P and P.ready and P.ready() and tostring(P.version):match("^0%.[3-9]")) then
    _SCN_ATP_RESULT = "[ATP] ABORT: ParaSimNative 0.3+ not ready (" .. tostring(P and P.version) .. ")"
    return _SCN_ATP_RESULT
end
local airbase = Airbase.getByName("Batumi")
local runway  = airbase and (airbase:getRunways() or {})[1]
if not runway then
    _SCN_ATP_RESULT = "[ATP] ABORT: no Batumi runway"
    return _SCN_ATP_RESULT
end
if Group.getByName("ATP_C130") then
    _SCN_ATP_RESULT = "[ATP] ABORT: a group ATP_C130 already exists"
    return _SCN_ATP_RESULT
end
_SCN_ATP_RUNNING = true
_SCN_ATP_RESULT  = "[ATP] STARTED"

do
local TAG      = "[ATP]"
local BLUE     = coalition.side.BLUE
local TR_GROUP = "ATP_C130"
local TR_UNIT  = "ATP_C130-1"
local AGL      = 450
local SPEED    = 90
local STAGE    = _SCN_ATP_STAGE                                         -- "A", "B", "C" or nil (all three)
local function staged(s) return STAGE == nil or STAGE == s end
local passed, failed, reasons = 0, 0, {}

local function log(fmt, ...) ctld.utils.log("INFO", "%s " .. fmt, TAG, ...) end
local function check(id, ok, msg)
    if ok then passed = passed + 1; log("PASS %s", id)
    else failed = failed + 1; reasons[#reasons + 1] = id .. ": " .. msg; log("FAIL %s — %s", id, msg) end
end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

local tm = CTLDTroopManager.getInstance()
local ed = EventDispatcher.getInstance()
local jm = CTLDJTACManager.getInstance()

-- ── the geometry: track, drop height, targets, release points ────────────────
-- DCS: x is north, z is east; a heading h points along (cos h, sin h).
local heading = math.rad(240)                                               -- from ENE to WSW, over the runway
local ux, uz  = math.cos(heading), math.sin(heading)
local R       = { x = runway.position.x, z = runway.position.z }           -- target A: the runway's centre
local function at(d) return { x = R.x + ux * d, z = R.z + uz * d } end     -- d metres past the centre (negative: before)
local E       = at(-4000)                                                   -- target B: 4 km east-north-east
local S       = at(1200)                                                    -- target C: 1.2 km south-west
local alt     = land.getHeight({ x = R.x, y = R.z }) + AGL
local wind    = atmosphere.getWind({ x = R.x, y = alt, z = R.z }) or { x = 0, z = 0 }
local function agl(p) return alt - land.getHeight({ x = p.x, y = p.z }) end

-- Virtual troops parachute: CTLD carries the group forward by parachuteInertiaFactor x speed x descent time, and the
-- wind by its speed x descent time. Animated troop parachute: about 220 m of throw at the exit, and the stick spreads
-- over ~400 m; plus the wind.
local vRate, inertia = tonumber(ctld.gs("parachuteDescentRateTroops")) or 5, tonumber(ctld.gs("parachuteInertiaFactor")) or 0
local function vRelease(target)
    local t = agl(target) / vRate
    local d = inertia * SPEED * t
    return { x = target.x - ux * d - wind.x * t, z = target.z - uz * d - wind.z * t }, d
end
local aDescent = AGL / (tonumber(P.DESCENT_RATE) or 4.3)
local aAhead   = 220 + 200
local relB, dB = vRelease(E)
local relC, dC = vRelease(S)
local relA     = { x = R.x - ux * aAhead - wind.x * aDescent, z = R.z - uz * aAhead - wind.z * aDescent }
local first    = staged("B") and relB or (staged("C") and relC or relA)   -- the stage's first release point
local spawnAt  = { x = first.x - ux * 3000, z = first.z - uz * 3000 }

-- ── the C-130: on the runway axis, flying straight on past the airfield ──────
coalition.addGroup(country.id.USA, Group.Category.AIRPLANE, {
    name = TR_GROUP, task = "Transport",
    route = { points = {
        { x = spawnAt.x, y = spawnAt.z, alt = alt, alt_type = "BARO", type = "Turning Point", action = "Turning Point",
          speed = SPEED, speed_locked = true },
        { x = R.x + ux * 20000, y = R.z + uz * 20000, alt = alt, alt_type = "BARO", type = "Turning Point",
          action = "Turning Point", speed = SPEED, speed_locked = true },
    } },
    units = { { name = TR_UNIT, type = "C-130", x = spawnAt.x, y = spawnAt.z, alt = alt, alt_type = "BARO",
                speed = SPEED, heading = heading, skill = "High",
                payload = { fuel = 20000, flare = 0, chaff = 0, gun = 100 } } },
})
local trGroup   = Group.getByName(TR_GROUP)
local playerObj = { unitName = TR_UNIT, groupId = trGroup and trGroup:getID() or 0, groupName = TR_GROUP, coalition = BLUE }

-- ── the troop group: a mixed template, its JTAC slot as embarkation numbers it ──
local tmpl = _SCN_ATP_TMPL                                                 -- registered once per mission
if not tmpl then
    tmpl = { name = "ATP Mix", inf = 2, mg = 1, at = 1, jtac = 1, mortar = 1 }
    tm:_registerOneTemplate(tmpl)
    _SCN_ATP_TMPL = tmpl
end
-- Logical slots as embarkation numbers them: role by role in CTLDTroopManager._ROLE_ORDER, servants not counted.
local jtacSlots, slot = {}, 0
for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
    for _ = 1, tmpl[role] or 0 do
        slot = slot + 1
        if role == "jtac" then jtacSlots[string.format("%s_u%d", tmpl.name, slot)] = true end
    end
end
local function load()
    local jtacUnits = {}
    for k in pairs(jtacSlots) do jtacUnits[k] = true end
    tm._inTransit[TR_UNIT] = tm._inTransit[TR_UNIT] or {}
    table.insert(tm._inTransit[TR_UNIT], CTLDTroopGroup:new({
        templateName = tmpl.name, templateKey = tmpl._dbKey, unitTotal = tmpl.total, weight = 100 * tmpl.total,
        coalitionId = BLUE, countryId = country.id.USA, _jtacUnits = jtacUnits,
    }))
end

-- ── observation (every replaced function is restored in finish) ──────────────
local handed, texts, lased, ordered, landed, notes = {}, {}, {}, {}, {}, {}
local orig = { drop = P.dropGroup, ready = P.ready, out = trigger.action.outTextForGroup, log = ctld.utils.log,
               lase = jm.startLaseTroopUnit, order = tm._orderDropped }
P.dropGroup = function(aircraft, group, opts)
    table.insert(handed, group)
    return orig.drop(aircraft, group, opts)
end
trigger.action.outTextForGroup = function(gid, text, d, ...)
    if gid == playerObj.groupId then table.insert(texts, text) end
    return orig.out(gid, text, d, ...)
end
ctld.utils.log = function(level, fmt, ...)
    local ok, text = pcall(string.format, fmt, ...)
    if ok and level == "INFO" and text:find("animated troop parachute not used", 1, true) then table.insert(notes, text) end
    return orig.log(level, fmt, ...)
end
jm.startLaseTroopUnit = function(_, unitName) table.insert(lased, unitName) end
tm._orderDropped = function(self, grpName, pt, ...)
    table.insert(ordered, { group = grpName, point = pt })
    return orig.order(self, grpName, pt, ...)
end
local function onLanded(p) table.insert(landed, p) end
ed:subscribe("OnTroopsParachuteLanded", onLanded)

-- Issue #363: a parachuted group is named like the same group unloaded on the ground — the group
-- "<registry name prefix>-<id>" (TroopGrp_ATP_Mix-<id>), each unit "<its role prefix>-<id>", in the template's order.
local function landedNamesProblems(groupName, units)
    local desc, bad = CTLDObjectRegistry.get(tmpl._dbKey), {}
    if not tostring(groupName):match("^" .. desc.namePrefix:gsub("%p", "%%%0") .. "%-%d+$") then
        bad[#bad + 1] = "group " .. tostring(groupName)
    end
    -- A group on the march has its mortar carried by its servant (ADR 0031): the mortar is then out of the group.
    local marching = tm._marches[groupName] ~= nil
    if #units ~= #desc.units and not marching then bad[#bad + 1] = #units .. " units for " .. #desc.units end
    local j = 1
    for _, u in ipairs(units) do
        while desc.units[j] and not tostring(u.name):match("^" .. desc.units[j].namePrefix .. "%-%d+$")
              and marching and desc.units[j].namePrefix == "MORTAR" do
            j = j + 1                                                  -- the carried mortar
        end
        local role = desc.units[j] and desc.units[j].namePrefix or "?"
        if not tostring(u.name):match("^" .. role .. "%-%d+$") then bad[#bad + 1] = tostring(u.name) .. " (" .. role .. ")" end
        j = j + 1
    end
    return bad
end

local created = {}   -- group names the scenario made on the ground
local function nameOf(pl)
    local ok, n = pcall(function() return pl.spawnedGroup:getName() end)
    return ok and n or nil
end

local function finish()
    P.dropGroup, P.ready = orig.drop, orig.ready
    ParaSimNative = P
    trigger.action.outTextForGroup, ctld.utils.log = orig.out, orig.log
    jm.startLaseTroopUnit, tm._orderDropped = orig.lase, orig.order
    ed:unsubscribe("OnTroopsParachuteLanded", onLanded)
    -- The groups on the ground stay for the visual check, until the stage "CLEAN".
    _SCN_ATP_GROUND = _SCN_ATP_GROUND or {}
    for _, n in ipairs(created) do table.insert(_SCN_ATP_GROUND, n) end
    tm._inTransit[TR_UNIT] = nil
    local t = Group.getByName(TR_GROUP)
    if t then pcall(t.destroy, t) end
    _SCN_ATP_RUNNING = false
    if failed == 0 then
        _SCN_ATP_RESULT = string.format("%s PASS %d/%d", TAG, passed, passed)
    else
        _SCN_ATP_RESULT = string.format("%s FAIL %d/%d: %s", TAG, failed, passed + failed, table.concat(reasons, " | "))
    end
    trigger.action.outText(_SCN_ATP_RESULT, 15)
    log("%s", _SCN_ATP_RESULT)
end

local function protected(fn)
    local ok, err = pcall(fn)
    if not ok then
        failed = failed + 1
        reasons[#reasons + 1] = "error: " .. tostring(err)
        log("ERROR in step: %s", tostring(err))
        finish()
        return false
    end
    return true
end

-- ── the three drops ──────────────────────────────────────────────────────────
local gA, tA
local function aircraft()
    local tr = Unit.getByName(TR_UNIT)
    if tr and tr:isExist() then return tr end
end

local function dropB()                                                    -- ParaSim hidden
    local tr = aircraft()
    check("B.0 transport in the air", tr ~= nil and tr:inAir(), "the C-130 is not airborne")
    if not tr then return end
    local before = #handed
    CTLDParaSim.reset(); tm._paraSimNoted = nil
    ParaSimNative = nil
    load()
    tm:parachuteTroops(tr, playerObj)
    ParaSimNative = P                                                       -- restored at once: ParaSim's timers read it
    local note = notes[#notes]
    check("B.1 not handed to ParaSim when it is absent", #handed == before, "dropGroup was called")
    check("B.2 the log says it is not installed", note ~= nil and note:find("not installed", 1, true) ~= nil, tostring(note))
end

local function dropC()                                                    -- ParaSim not ready
    local tr = aircraft()
    check("C.0 transport in the air", tr ~= nil and tr:inAir(), "the C-130 is not airborne")
    if not tr then return end
    local before = #handed
    CTLDParaSim.reset(); tm._paraSimNoted = nil
    P.ready = function() return false, "ATP test" end
    load()
    tm:parachuteTroops(tr, playerObj)
    P.ready = orig.ready
    local note = notes[#notes]
    check("C.1 not handed to ParaSim when it is not ready", #handed == before, "dropGroup was called")
    check("C.2 the log says it is not ready, with the reason", note ~= nil and note:find("ATP test", 1, true) ~= nil,
        tostring(note))
end

local function dropA()                                                    -- the animated troop parachute
    local tr = aircraft()
    check("A.0 transport in the air", tr ~= nil and tr:inAir(), "the C-130 is not airborne")
    if not tr then return end
    CTLDParaSim.reset(); tm._paraSimNoted = nil
    load()
    tm:parachuteTroops(tr, playerObj)
    gA, tA = handed[1], timer.getTime()
    check("A.1 the group is handed to ParaSim", gA ~= nil, "ParaSimNative.dropGroup was not called")
    if not gA then return end
    created[#created + 1] = gA.name
    check("A.2 the group left the hold", tm._inTransit[TR_UNIT] == nil, "the group is still in the hold")
    local p = tr:getPoint()
    local expected = math.floor((p.y - land.getHeight({ x = p.x, y = p.z })) / P.DESCENT_RATE)
    local announced = false
    for _, t in ipairs(texts) do
        local n = tonumber(t:match("~(%d+)s"))
        if n and math.abs(n - expected) <= 2 then announced = true end
    end
    check("A.3 the announcement uses ParaSim's descent rate", announced, "no announcement close to ~" .. expected .. "s")
end

-- During the descent, every jumper exists under its final unit name (ParaSim's guarantee): logged with its height
-- above the ground, so a soldier missing from the F10 map can be told apart from a soldier missing from the world.
local function checkDescent()
    local seen, missing, jumpers = 0, {}, 0
    for _, u in ipairs(gA.units) do
        if not u.besidePrevious then
            jumpers = jumpers + 1
            local unit = Unit.getByName(u.name)
            if unit and unit:isExist() then
                seen = seen + 1
                local p = unit:getPoint()
                local g = unit:getGroup()
                log("descent: %s (%s, group %s, coalition %d) %d m above the ground, %d m from the runway centre",
                    u.name, unit:getTypeName(), g and g:getName() or "?", unit:getCoalition(),
                    math.floor(p.y - land.getHeight({ x = p.x, y = p.z })), math.floor(dist(p, R)))
            else
                missing[#missing + 1] = u.name
            end
        end
    end
    check("A.3b during the descent, every jumper exists under its final name", seen == jumpers,
        seen .. "/" .. jumpers .. " seen; missing " .. table.concat(missing, ", "))
end

-- ── the landings ─────────────────────────────────────────────────────────────
local function virtualLandings()
    local n = 0
    for _, pl in ipairs(landed) do if not (gA and nameOf(pl) == gA.name) then n = n + 1 end end
    return n
end

local function checkLandings()
    local n = 0
    for _, pl in ipairs(landed) do if gA and nameOf(pl) == gA.name then n = n + 1 end end
    if staged("A") then
        check("A.4 the group came down and OnTroopsParachuteLanded fired", n >= 1, "no landing event")
        check("A.5 OnTroopsParachuteLanded once", n == 1, n .. " event(s)")
    end
    if gA then
        local grp = Group.getByName(gA.name)
        check("A.6 the group exists under its name", grp ~= nil, "no group " .. gA.name)
        local typesOk, missing, mortar, servant = true, {}, nil, nil
        for _, u in ipairs(gA.units) do
            local unit = Unit.getByName(u.name)
            if not unit then missing[#missing + 1] = u.name
            elseif unit:getTypeName() ~= u.type then
                typesOk = false; missing[#missing + 1] = u.name .. " is " .. unit:getTypeName()
            else
                log("landed: %s (%s) %d m from the runway centre", u.name, u.type, math.floor(dist(unit:getPoint(), R)))
            end
            if u.type == "2B11 mortar" then mortar = unit end
            if u.besidePrevious then servant = unit end
        end
        check("A.7 every unit stands under its name with its real type", typesOk and #missing == 0, table.concat(missing, ", "))
        check("A.8 the servant is 1 m from its mortar", mortar ~= nil and servant ~= nil
            and dist(mortar:getPoint(), servant:getPoint()) < 3, "servant or mortar missing, or too far")
        local jtacName
        for _, u in ipairs(gA.units) do if u.name:match("^JTAC%-") then jtacName = u.name end end
        local lasedJtac = false
        for _, n2 in ipairs(lased) do if n2 == jtacName then lasedJtac = true end end
        check("A.9 the JTAC is registered for the laser", lasedJtac, "startLaseTroopUnit not called for " .. tostring(jtacName))
        local registered = false
        for _, n2 in ipairs(tm._droppedGroups[BLUE] or {}) do if n2 == gA.name then registered = true end end
        check("A.10 the group is registered as dropped", registered and tm._droppedTemplates[gA.name] ~= nil,
            "not in _droppedGroups / _droppedTemplates")
        local orderedIt = false
        for _, o in ipairs(ordered) do if o.group == gA.name then orderedIt = true end end
        check("A.11 the group got its order", orderedIt, "_orderDropped not called")
        local badA = landedNamesProblems(gA.name, gA.units)
        check("A.12 the group and its units carry the landed troops' names (#363)", #badA == 0, table.concat(badA, ", "))
        log("A names: %s = %s", gA.name, (function()
            local t = {}
            for _, u in ipairs(gA.units) do t[#t + 1] = u.name end
            return table.concat(t, ", ")
        end)())
    end
    local virtualDrops = (staged("B") and 1 or 0) + (staged("C") and 1 or 0)
    if virtualDrops > 0 then
        check("BC.3 the virtual troops parachute landed its group(s)", virtualLandings() >= virtualDrops,
            virtualLandings() .. "/" .. virtualDrops .. " virtual landing(s)")
    end
    for _, pl in ipairs(landed) do
        local name = nameOf(pl)
        if name and not (gA and name == gA.name) then
            created[#created + 1] = name
            local vUnits = {}
            for _, u in ipairs(pl.spawnedGroup:getUnits() or {}) do vUnits[#vUnits + 1] = { name = u:getName() } end
            local badV = landedNamesProblems(name, vUnits)
            check("BC.4 the virtual group " .. name .. " carries the landed troops' names (#363)", #badV == 0,
                table.concat(badV, ", "))
            local vNames = {}
            for _, u in ipairs(vUnits) do vNames[#vNames + 1] = u.name end
            log("virtual names: %s = %s", name, table.concat(vNames, ", "))
            local u1 = pl.spawnedGroup:getUnit(1)
            if u1 then
                local p1 = u1:getPoint()
                log("virtual group %s landed %d m from target B (ENE), %d m from target C (SW)", name,
                    math.floor(dist(p1, E)), math.floor(dist(p1, S)))
            end
        end
    end
    finish()
end

-- ── the run: drop when the C-130 passes each release point, then wait for the landings ──
local pending = {}
if staged("B") then pending[#pending + 1] = { at = relB, fn = dropB } end
if staged("C") then pending[#pending + 1] = { at = relC, fn = dropC } end
if staged("A") then pending[#pending + 1] = { at = relA, fn = dropA } end
local t0, landingWait, descentChecked = timer.getTime(), nil, false
local function reached(p, rel) return (p.x - rel.x) * ux + (p.z - rel.z) * uz >= 0 end
local function tick(_, t)
    if not _SCN_ATP_RUNNING then return nil end
    if #pending > 0 then
        local tr = aircraft()
        if not tr then
            check("T.0 the C-130 reached the release points", false, "the C-130 is gone")
            finish()
            return nil
        end
        local p = tr:getPoint()
        while pending[1] and reached(p, pending[1].at) do
            local step = table.remove(pending, 1)
            if not protected(step.fn) then return nil end
        end
        if timer.getTime() - t0 > 180 then
            check("T.0 the C-130 reached the release points", false, #pending .. " drop(s) not reached after 180 s")
            finish()
            return nil
        end
        return t + 0.2
    end
    if staged("A") and not gA then finish(); return nil end
    if gA and not descentChecked and timer.getTime() - tA >= aDescent / 2 then
        descentChecked = true
        if not protected(checkDescent) then return nil end
    end
    landingWait = landingWait or timer.getTime()
    local aDown = not staged("A")
    for _, pl in ipairs(landed) do if gA and nameOf(pl) == gA.name then aDown = true end end
    local virtualDrops = (staged("B") and 1 or 0) + (staged("C") and 1 or 0)
    if (aDown and virtualLandings() >= virtualDrops) or timer.getTime() - landingWait > 300 then
        protected(checkLandings)
        return nil
    end
    return t + 1
end
log("C-130 %s heading 240 over the runway; releases %d m before B (ENE), %d m before C (SW), %d m before A (runway)",
    TR_UNIT, math.floor(dB), math.floor(dC), math.floor(aAhead))
timer.scheduleFunction(tick, nil, timer.getTime() + 1)
return _SCN_ATP_RESULT
end

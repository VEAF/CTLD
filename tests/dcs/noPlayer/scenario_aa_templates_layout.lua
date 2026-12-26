---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- FEAT-AA-SYSTEM-TEMPLATES tickets 08 and 10: every active AA template deploys in game at the place and with the
-- headings its template gives, turned by the main defence axis, for two axes; an inactive template is refused; two
-- crate sets give the layout of `layout(template, 2)` with no two units on top of each other.
--
-- Sites are spawned 8 km east of the first player (or of the map origin) and removed at the end.
--
-- @scenario  SCN-AA-TPL
-- @version   1.0 - 2026-12-26
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils or not CTLDCrateAssemblyManager then
    _SCN_AA_TPL_RESULT = "[SCN-AA-TPL] ABORT: CTLD not initialized"
    return _SCN_AA_TPL_RESULT
end

local pass, total, fails = 0, 0, {}
local function check(ok, what)
    total = total + 1
    if ok then pass = pass + 1 else fails[#fails + 1] = what end
end

local ok, err = pcall(function()
    local aam = CTLDCrateAssemblyManager.getInstance()
    local p = coalition.getPlayers(2)[1] or coalition.getPlayers(1)[1]
    local base = p and p:getPoint() or { x = 0, y = 0, z = 0 }
    local spawned = {}

    local function newGroup(before)
        for name in pairs(aam._completeSystems) do
            if not before[name] then return name end
        end
    end
    local function snapshot()
        local s = {}
        for name in pairs(aam._completeSystems) do s[name] = true end
        return s
    end
    local function headingOf(u)
        local pos = u:getPosition()
        return math.atan2(pos.x.z, pos.x.x) % (2 * math.pi)
    end
    local function angleGap(a, b)
        local d = math.abs(a - b) % (2 * math.pi)
        return math.min(d, 2 * math.pi - d)
    end

    local slot = 0
    for _, tmpl in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
        if tmpl.active ~= false then
            for _, axisDeg in ipairs({ 0, 90 }) do
                slot = slot + 1
                local point = { x = base.x + 8000 + (slot % 4) * 1500, y = 0, z = base.z + 8000 + math.floor(slot / 4) * 1500 }
                point.y = land.getHeight({ x = point.x, y = point.z })
                local axis = math.rad(axisDeg)
                local before = snapshot()
                local side = tmpl.side or 2
                local countryId = side == 1 and country.id.RUSSIA or country.id.USA
                local done = aam:spawnSystemAt(tmpl.name, point, side, countryId, axis)
                local tag = tmpl.name .. " axis " .. axisDeg
                check(done, tag .. ": spawned")
                local gname = done and newGroup(before)
                local grp = gname and Group.getByName(gname)
                if grp then
                    spawned[#spawned + 1] = grp
                    local d = CTLDCrateAssemblyManager.centreDistance(tmpl)
                    local centre = { x = point.x + math.cos(axis) * d, z = point.z + math.sin(axis) * d }
                    local positions, types, headings = aam:computeSite(tmpl, centre, axis)
                    local units = grp:getUnits()
                    check(#units == #positions, tag .. ": " .. #units .. " units, expected " .. #positions)
                    local worstPos, worstHdg, wrongType, nearest = 0, 0, 0, math.huge
                    for i, u in ipairs(units) do
                        local up = u:getPoint()
                        if positions[i] then
                            worstPos = math.max(worstPos, math.sqrt((up.x - positions[i].x) ^ 2 + (up.z - positions[i].z) ^ 2))
                            worstHdg = math.max(worstHdg, angleGap(headingOf(u), headings[i]))
                            if u:getTypeName() ~= types[i] then wrongType = wrongType + 1 end
                        end
                        nearest = math.min(nearest, math.sqrt((up.x - point.x) ^ 2 + (up.z - point.z) ^ 2))
                    end
                    check(worstPos < 1, string.format("%s: unit off its place by %.1f m", tag, worstPos))
                    check(worstHdg < math.rad(2), string.format("%s: heading off by %.1f deg", tag, math.deg(worstHdg)))
                    check(wrongType == 0, tag .. ": " .. wrongType .. " units of the wrong type")
                    check(nearest >= (tmpl.clearance or 50) - 1,
                        string.format("%s: a unit %.0f m from the aircraft, clearance %d", tag, nearest, tmpl.clearance or 50))
                end
            end
        end
    end
    check(slot >= 12, "at least six active templates, found " .. slot / 2)

    -- Two crate sets of the Patriot: the layout of two sets, no two units closer than 1 m.
    local pat = aam:getTemplateByName("Patriot AA System")
    if pat then
        local centre = { x = base.x + 8000, z = base.z + 14000 }
        local sets = {}
        for _, part in ipairs(pat.parts) do sets[part.DCSTypename] = 2 end
        local positions, types, headings = aam:computeSite(pat, centre, 0, sets)
        local grp = aam:_spawnGroup(positions, types, headings, country.id.USA)
        check(grp ~= nil, "Patriot two sets: spawned")
        if grp then
            spawned[#spawned + 1] = grp
            local units = grp:getUnits()
            check(#units == #CTLDCrateAssemblyManager.layout(pat, sets), "Patriot two sets: unit count")
            local closest = math.huge
            for i = 1, #units do
                for j = i + 1, #units do
                    local a, b = units[i]:getPoint(), units[j]:getPoint()
                    closest = math.min(closest, math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2))
                end
            end
            check(closest >= 1, string.format("Patriot two sets: two units %.1f m apart", closest))
        end
    end

    -- An inactive template is refused.
    local first = CTLDCrateAssemblyManager.TEMPLATES[1]
    local was = first.active
    first.active = false
    local before = snapshot()
    local refused = not aam:spawnSystemAt(first.name, { x = base.x + 8000, y = 0, z = base.z + 16000 }, first.side or 2,
        (first.side == 1) and country.id.RUSSIA or country.id.USA, 0)
    first.active = was
    check(refused and newGroup(before) == nil, first.name .. ": inactive template deployed")

    for _, g in ipairs(spawned) do
        aam._completeSystems[g:getName()] = nil
        g:destroy()
    end
end)

if not ok then
    _SCN_AA_TPL_RESULT = "[SCN-AA-TPL] FAIL: error " .. tostring(err)
elseif #fails > 0 then
    _SCN_AA_TPL_RESULT = string.format("[SCN-AA-TPL] FAIL %d/%d: %s", #fails, total, table.concat(fails, "; "))
else
    _SCN_AA_TPL_RESULT = string.format("[SCN-AA-TPL] PASS %d/%d", pass, total)
end
return _SCN_AA_TPL_RESULT

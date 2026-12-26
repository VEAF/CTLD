---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- FEAT-AA-SYSTEM-TEMPLATES ticket 10: a Patriot and a HAWK unpacked from their crates at two headings each. The
-- transport is a stand-in ground unit (no player needed) parked on an airfield runway, facing the heading under
-- test; the crates lie 40 m behind it. Each site must be built ahead of the stand-in, turned by its heading, at the
-- places its template gives, and the crates must be consumed. The sites are left in place for a visual check.
--
-- First injection returns STARTED; poll _SCN_AA_UNP_RESULT (about 5 s).
--
-- @scenario  SCN-AA-UNP
-- @version   1.0 - 2026-12-26
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils or not CTLDCrateAssemblyManager or not CTLDCrateManager then
    _SCN_AA_UNP_RESULT = "[SCN-AA-UNP] ABORT: CTLD not initialized"
    return _SCN_AA_UNP_RESULT
end

local CASES = {
    { template = "Patriot AA System", airfield = "Sukhumi-Babushara", along = -700, turn = 0 },
    { template = "Patriot AA System", airfield = "Sukhumi-Babushara", along = 300,  turn = 90 },
    { template = "HAWK AA System",    airfield = "Kobuleti",          along = -700, turn = 0 },
    { template = "HAWK AA System",    airfield = "Kobuleti",          along = 300,  turn = 90 },
}

_SCN_AA_UNP_RESULT = "[SCN-AA-UNP] RUNNING"
local aam  = CTLDCrateAssemblyManager.getInstance()
local cmgr = CTLDCrateManager.getInstance()
local prepared = {}

local ok, err = pcall(function()
    for k, c in ipairs(CASES) do
        local tmpl = aam:getTemplateByName(c.template)
        assert(tmpl, "no template " .. c.template)
        local rw = Airbase.getByName(c.airfield):getRunways()[1]
        local hdg = (rw.course + math.rad(c.turn)) % (2 * math.pi)
        local px = rw.position.x + math.cos(rw.course) * c.along
        local pz = rw.position.z + math.sin(rw.course) * c.along
        local name = "SCN_AA_UNP_PROXY_" .. k
        local old = Group.getByName(name)
        if old then old:destroy() end
        coalition.addGroup(country.id.USA, Group.Category.GROUND, {
            name = name, task = "Ground Nothing",
            units = { { name = name .. "-1", type = "Ural-375", x = px, y = pz, heading = hdg, skill = "Average",
                        playerCanDrive = false } },
        })
        local crates, first = {}, nil
        local n = 0
        for _, part in ipairs(tmpl.parts) do
            if part.crateWeight and not part.NoCrate then
                local desc = cmgr:findDescriptorByWeight(part.crateWeight)
                assert(desc, "no crate " .. tostring(part.crateWeight))
                for _ = 1, (desc.cratesRequired or 1) do
                    n = n + 1
                    local bx = px - math.cos(hdg) * 40 + math.cos(hdg + math.pi / 2) * (n - 3) * 12
                    local bz = pz - math.sin(hdg) * 40 + math.sin(hdg + math.pi / 2) * (n - 3) * 12
                    local crate = cmgr:spawnCrate(desc, { x = bx, y = land.getHeight({ x = bx, y = bz }), z = bz },
                        coalition.side.BLUE, "scenario_aa_templates_unpack", CTLDCrate.SPAWN_METHOD.MENU_CTLD,
                        country.id.USA)
                    assert(crate, "spawnCrate failed " .. tostring(part.crateWeight))
                    crates[#crates + 1] = crate.crateName
                    first = first or crate
                end
            end
        end
        prepared[k] = { case = c, tmpl = tmpl, proxy = name, hdg = hdg, crates = crates, first = first }
    end
end)
if not ok then
    _SCN_AA_UNP_RESULT = "[SCN-AA-UNP] ABORT: setup " .. tostring(err)
    return _SCN_AA_UNP_RESULT
end

local function angleGap(a, b)
    local d = math.abs(a - b) % (2 * math.pi)
    return math.min(d, 2 * math.pi - d)
end

timer.scheduleFunction(function()
    local pass, total, fails = 0, 0, {}
    local function check(cond, what)
        total = total + 1
        if cond then pass = pass + 1 else fails[#fails + 1] = what end
    end
    local runOk, runErr = pcall(function()
        for k, p in ipairs(prepared) do
            local tag = p.tmpl.name .. " heading " .. math.floor(math.deg(p.hdg) + 0.5)
            local proxy = Group.getByName(p.proxy):getUnit(1)
            local before = {}
            for g in pairs(aam._completeSystems) do before[g] = true end
            local done = aam:tryUnpackOrRepair(proxy, p.first, cmgr.crates, 500)
            check(done, tag .. ": unpack handled")
            local gname
            for g in pairs(aam._completeSystems) do if not before[g] then gname = g end end
            local grp = gname and Group.getByName(gname)
            check(grp ~= nil, tag .. ": site spawned")
            if grp then
                local pp = proxy:getPoint()
                local d = CTLDCrateAssemblyManager.centreDistance(p.tmpl)
                local centre = { x = pp.x + math.cos(p.hdg) * d, z = pp.z + math.sin(p.hdg) * d }
                local positions, types, headings = aam:computeSite(p.tmpl, centre, p.hdg)
                local units = grp:getUnits()
                check(#units == #positions, string.format("%s: %d units, expected %d", tag, #units, #positions))
                local worstPos, worstHdg = 0, 0
                for i, u in ipairs(units) do
                    if positions[i] then
                        local up = u:getPoint()
                        worstPos = math.max(worstPos, math.sqrt((up.x - positions[i].x) ^ 2 + (up.z - positions[i].z) ^ 2))
                        local pos = u:getPosition()
                        worstHdg = math.max(worstHdg, angleGap(math.atan2(pos.x.z, pos.x.x) % (2 * math.pi), headings[i]))
                        check(u:getTypeName() == types[i], tag .. ": unit " .. i .. " type")
                    end
                end
                check(worstPos < 1, string.format("%s: unit off its place by %.1f m", tag, worstPos))
                check(worstHdg < math.rad(2), string.format("%s: heading off by %.1f deg", tag, math.deg(worstHdg)))
            end
            local left = 0
            for _, cn in ipairs(p.crates) do if cmgr.crates[cn] then left = left + 1 end end
            check(left == 0, tag .. ": " .. left .. " crates left")
            Group.getByName(p.proxy):destroy()
        end
    end)
    if not runOk then
        _SCN_AA_UNP_RESULT = "[SCN-AA-UNP] FAIL: error " .. tostring(runErr)
    elseif #fails > 0 then
        _SCN_AA_UNP_RESULT = string.format("[SCN-AA-UNP] FAIL %d/%d: %s", #fails, total, table.concat(fails, "; "))
    else
        _SCN_AA_UNP_RESULT = string.format("[SCN-AA-UNP] PASS %d/%d", pass, total)
    end
    return nil
end, nil, timer.getTime() + 3)

return "[SCN-AA-UNP] STARTED"

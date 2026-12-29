---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_fob_construction.lua
-- CTLD — VEAF/CTLD#449, #450, #451, #459: a FOB built to the end by a truck that is destroyed meanwhile, a second one
--   refused while the first is under construction, the announcements, the beacon, and a pickup zone stock flag.
--   Far from every player. About 140 seconds.
--
-- Return contract: "[SCN-FOBBUILD] STARTED" then "[SCN-FOBBUILD] PASS <p>/<t>" | "... FAIL <f>/<t>: <reasons>"
--
-- @scenario  SCN-FOBBUILD
-- @version   1.0 — 2026-12-30
-- @result    expected: PASS
-- =============================================================================

if not ctld or not ctld.utils then
    _SCN_FOBBUILD_RESULT = "[SCN-FOBBUILD] ABORT: CTLD not initialized"
    return _SCN_FOBBUILD_RESULT
end
if _SCN_FOBBUILD_RUNNING then return _SCN_FOBBUILD_RESULT end
_SCN_FOBBUILD_RUNNING = true
_SCN_FOBBUILD_RESULT  = "[SCN-FOBBUILD] STARTED"

do
local TAG = "[SCN-FOBBUILD]"
local A, B, FLAG = "__scn_fb_a", "__scn_fb_b", "scnFobStockFlag"
local side = coalition.side.BLUE
local country_ = ctld.utils.resolveCountryId(side)

local cm, fm = CTLDCrateManager.getInstance(), CTLDFOBManager.getInstance()
local passed, failures, toCoalition, toGroup = 0, {}, {}, {}
local origCoalition, origGroup = trigger.action.outTextForCoalition, trigger.action.outTextForGroup
local crates = {}

trigger.action.outTextForCoalition = function(c, msg, ...)
    toCoalition[#toCoalition + 1] = tostring(msg)
    return origCoalition(c, msg, ...)
end
trigger.action.outTextForGroup = function(g, msg, ...)
    toGroup[#toGroup + 1] = tostring(msg)
    return origGroup(g, msg, ...)
end

local function check(id, desc, cond, detail)
    local line = id .. ": " .. desc .. (detail and (" | " .. tostring(detail)) or "")
    if cond then passed = passed + 1 else failures[#failures + 1] = line end
    ctld.utils.log("INFO", "%s [%s] %s", TAG, cond and "PASS" or "FAIL", line)
end

local function count(list, part)
    local n = 0
    for _, m in ipairs(list) do if m:find(part, 1, true) then n = n + 1 end end
    return n
end

local function finish()
    pcall(function()
        trigger.action.outTextForCoalition, trigger.action.outTextForGroup = origCoalition, origGroup
        for _, n in ipairs(crates) do if cm:getCrateByName(n) then cm:destroyCrate(n) end end
        for _, n in ipairs({ A, B }) do local g = Group.getByName(n); if g then g:destroy() end end
    end)
    local total = passed + #failures
    if #failures == 0 then
        _SCN_FOBBUILD_RESULT = string.format("%s PASS %d/%d", TAG, passed, total)
    else
        _SCN_FOBBUILD_RESULT = string.format("%s FAIL %d/%d: %s", TAG, #failures, total, table.concat(failures, " ;; "))
    end
    _SCN_FOBBUILD_RUNNING = false
    trigger.action.outText(_SCN_FOBBUILD_RESULT, 60)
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

local function at(x, z) return { x = x, y = land.getHeight({ x = x, y = z }), z = z } end

local function truck(name, p)
    coalition.addGroup(country_, Group.Category.GROUND, { name = name, task = "Ground Nothing", units = {
        { name = name, type = "M 818", x = p.x, y = p.z, heading = 0, skill = "Excellent", playerCanDrive = false } } })
end

local function fobCrates(p)
    local desc = cm:findDescriptorByUnitType("FOB")
    local names = {}
    for i = 1, desc.cratesRequired or 3 do
        local c = cm:spawnCrate(desc, at(p.x - 15, p.z + i * 4), side, "scnfob", nil, country_)
        names[i] = c.crateName
        crates[#crates + 1] = c.crateName
    end
    return names
end

local function left(names)
    local n = 0
    for _, name in ipairs(names) do if cm:getCrateByName(name) then n = n + 1 end end
    return n
end

local function fobs()
    local n, last = 0, nil
    for _, f in pairs(fm._fobs) do n = n + 1; last = f end
    return n, last
end

local function main()
    local site
    for d = 0, 20000, 1000 do
        local p = at(-325985 + d, 633105)
        if not site and land.getSurfaceType({ x = p.x, y = p.z }) == land.SurfaceType.LAND
            and fm:checkSpatialGuards(p, side) and fm:checkSpatialGuards(at(p.x + 100, p.z), side) then
            site = p
        end
    end
    assert(site, "no site away from every logistic zone")
    local siteB = at(site.x + 100, site.z + 120)
    truck(A, site)
    truck(B, siteB)

    step(3, function()
        local before = fobs()
        local first = fobCrates(site)
        fm:unpackFOBCrates(Unit.getByName(A), A, "FOB")
        check("1", "the first FOB starts and uses its crates", left(first) == 0, left(first))

        step(3, function()
            local second = fobCrates(siteB)
            fm:unpackFOBCrates(Unit.getByName(B), B, "FOB")
            check("2", "a second one is refused while the first is under construction, crates kept",
                left(second) == #second and count(toGroup, "under construction") == 1, toGroup[#toGroup])
            check("3", "one start announcement",
                count(toCoalition, "started building a FOB") == 1 and count(toCoalition, "construction started") == 0,
                table.concat(toCoalition, " / "))
            Unit.getByName(A):destroy()

            step(125, function()
                local n, fob = fobs()
                check("4", "the FOB is built though its truck is gone", n == before + 1, n)
                check("5", "it has its beacon", fob and fob.beacon ~= nil)
                local ends = ""
                for _, m in ipairs(toCoalition) do if m:find("FOB established", 1, true) then ends = m end end
                check("6", "the end is announced with a name, not the slot nor auto-unpack",
                    count(toCoalition, "FOB established by") == 1 and not ends:find(A, 1, true)
                        and count(toCoalition, "auto-unpack") == 0, ends)

                toGroup = {}
                fm:unpackFOBCrates(Unit.getByName(B), B, "FOB")
                check("7", "once built, the refusal says why",
                    count(toGroup, "inside a logistic zone") + count(toGroup, "from any logistic zone") == 1,
                    toGroup[#toGroup])

                local gs = ctld.gs
                ctld.gs = function(key)
                    if key == "troopZones" then return { { B, "none", 3, "yes", 0, FLAG } } end
                    if key == "wpZones" or key == "logisticUnits" then return {} end
                    return gs(key)
                end
                local zm = setmetatable({ _troopZones = {}, _logisticZones = {} }, { __index = CTLDZoneManager })
                local ok, err = pcall(zm._loadLegacyZones, zm)
                ctld.gs = gs
                check("8", "the declared stock flag holds the limit at start",
                    ok and trigger.misc.getUserFlag(FLAG) == 3, ok and trigger.misc.getUserFlag(FLAG) or err)
                trigger.action.setUserFlag(FLAG, 0)
                finish()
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

return _SCN_FOBBUILD_RESULT

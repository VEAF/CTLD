---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- @scenario  SCN-NEUTRALFOB
-- @coverage  review: neutral FOB crates build a FOB
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_NEUTRALFOB_RESULT = "[SCN-NEUTRALFOB] ABORT: CTLD not initialized"
    return _SCN_NEUTRALFOB_RESULT
end
local TAG = "[SCN-NEUTRALFOB]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_NEUTRALFOB_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_NEUTRALFOB_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_NEUTRALFOB_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_NEUTRALFOB_RESULT)
    trigger.action.outText(_SCN_NEUTRALFOB_RESULT, 30)
    return _SCN_NEUTRALFOB_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)


local blue = ctld.utils.resolveCountryId(coalition.side.BLUE)
local heli = "NEUTRALFOB_HELI" .. uid
local function spawnHeli(base)
    coalition.addGroup(blue, Group.Category.HELICOPTER, {
        name = heli, task = "Transport",
        route = { points = { { x = base.x, y = base.z, type = "TakeOffGround", action = "From Ground Area", speed = 0,
                               alt = base.y } } },
        units = { { type = "UH-1H", name = heli .. "_u", x = base.x, y = base.z, alt = base.y, heading = 0, speed = 0,
                    skill = "Excellent" } } })
end
local function finish(ok, detail)
    local h = Group.getByName(heli)
    if h then h:destroy() end
    verdict(ok, detail)
end

local cm = CTLDCrateManager.getInstance()
local desc = cm:findDescriptorByUnitType("FOB")
if not desc then return verdict(false, "no FOB crate descriptor") end
local site
for d = 3000, 20000, 500 do
    for _, o in ipairs({ { d, 0 }, { 0, d }, { d, d }, { -d, d }, { d, -d } }) do
        local p = at(o[1], o[2])
        if not site and land.getSurfaceType({ x = p.x, y = p.z }) == land.SurfaceType.LAND
            and CTLDFOBManager.getInstance():checkSpatialGuards(p, coalition.side.BLUE) then
            site = p
        end
    end
end
if not site then return verdict(false, "no site away from every logistic zone") end
_SCN_NEUTRALFOB_RESULT = TAG .. " STARTED"
spawnHeli(site)
after(5, function()
    local unit = Unit.getByName(heli .. "_u")
    local names = {}
    for i = 1, desc.cratesRequired or 3 do
        local crate = cm:spawnCrate(desc, { x = site.x + 15, y = site.y, z = site.z + i * 4 }, coalition.side.NEUTRAL,
            "scnfob", nil, blue)
        names[i] = crate.crateName
    end
    CTLDFOBManager.getInstance():unpackFOBCrates(unit, heli .. "_u", "FOB")
    after(3, function()
        local left = 0
        for _, n in ipairs(names) do
            if cm:getCrateByName(n) then left = left + 1; cm:destroyCrate(n) end
        end
        -- the construction runs for two minutes and needs its transport: it is left to it
        verdict(left == 0, string.format("%d of %d neutral crate(s) used by the BLUE build", #names - left, #names))
    end)
end)
return _SCN_NEUTRALFOB_RESULT

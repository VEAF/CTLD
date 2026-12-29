---@diagnostic disable
-- @tier: auto-check
-- =============================================================================
-- @scenario  SCN-423
-- @coverage  issue #423: a parachuted AA system crate stays a crate
-- Spawns everything 600 m or more from the player's aircraft.
-- =============================================================================
if not ctld or not ctld.utils then
    _SCN_423_RESULT = "[SCN-423] ABORT: CTLD not initialized"
    return _SCN_423_RESULT
end
local TAG = "[SCN-423]"
local player = coalition.getPlayers(coalition.side.BLUE)[1] or Unit.getByName("uh2-1") -- any friendly reference point
if not player then
    _SCN_423_RESULT = TAG .. " ABORT: no BLUE player"
    return _SCN_423_RESULT
end

local function at(dx, dz)
    local p = player:getPoint()
    local x, z = p.x + dx, p.z + dz
    return { x = x, y = land.getHeight({ x = x, y = z }), z = z }
end

local function verdict(ok, detail)
    _SCN_423_RESULT = TAG .. (ok and " PASS " or " FAIL: ") .. detail
    ctld.utils.log("INFO", "%s", _SCN_423_RESULT)
    trigger.action.outText(_SCN_423_RESULT, 30)
    return _SCN_423_RESULT
end

local function after(seconds, fn)
    timer.scheduleFunction(function()
        local ok, err = pcall(fn)
        if not ok then verdict(false, "error: " .. tostring(err)) end
    end, nil, timer.getTime() + seconds)
end

local uid = math.floor(timer.getTime() * 10)

_SCN_423_RESULT = TAG .. " STARTED"
local cm, aa = CTLDCrateManager.getInstance(), CTLDCrateAssemblyManager.getInstance()
local part, plain
for _, list in pairs(ctld.gs("spawnableCrates")) do
    for _, d in ipairs(list) do
        if d.unit then
            if aa:getTemplateForUnit(d.unit, d._repairFor, d.weight) then
                part = part or d
            elseif d.unit == "Hummer" then
                plain = d
            end
        end
    end
end
if not part or not plain then return verdict(false, "no AA part or plain descriptor") end

local function land_crate(desc, dz)
    local crate
    for i = 1, desc.cratesRequired or 1 do
        crate = cm:spawnCrate(desc, at(900, dz + i * 3), coalition.side.BLUE, "scn423")
        crate.fromParachute = true
    end
    cm:_checkAutoUnpack(crate) -- the last one to land
    return crate
end

local function blueGroups()
    local n = {}
    for _, g in ipairs(coalition.getGroups(coalition.side.BLUE, Group.Category.GROUND)) do n[g:getName()] = true end
    return n
end
local before = blueGroups()
local aaCrate = land_crate(part, 0)
local afterPart = blueGroups()
local spawnedByPart = 0
for n in pairs(afterPart) do if not before[n] then spawnedByPart = spawnedByPart + 1 end end
land_crate(plain, 400)
after(3, function()
    local spawnedByPlain = 0
    for n in pairs(blueGroups()) do
        if not afterPart[n] then
            spawnedByPlain = spawnedByPlain + 1
            Group.getByName(n):destroy()
        end
    end
    local kept = cm:getCrateByName(aaCrate.crateName) ~= nil and aaCrate:isOnGround()
    verdict(spawnedByPart == 0 and kept and spawnedByPlain == 1, string.format(
        "%s: %d group(s), crate kept %s; control %s: %d group(s)", part.unit, spawnedByPart, tostring(kept),
        plain.unit, spawnedByPlain))
end)
return _SCN_423_RESULT

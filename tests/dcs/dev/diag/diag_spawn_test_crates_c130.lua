---@diagnostic disable
-- diag_spawn_test_crates_c130.lua
-- FIX-NATIVE-GROUND-UNLOAD-LOST ticket 01 -- brings out test crates beside the player's parked C-130J-30 for a
-- loadmaster-tablet measurement. It asserts nothing about CTLD; it only spawns, safely:
--
--   * the positions are those of ONE Request Equipment set of N crates for this aircraft (the crate spawn plan of
--     ADR 0024: rows just clear of the hull), computed once, so successive batches never land on each other;
--   * the crates are created in batches of 5 by CTLDCrateManager:spawnCrate, as Request Equipment does;
--   * the aircraft must be on the ground and stationary; after each batch the aircraft's life and every crate created
--     are checked, and the spawn stops at the first damage.
--
-- Globals: _DIAG_TC_COUNT (default 18) before injection; result in _DIAG_TC_RESULT; the names created in
-- _DIAG_TC_CRATES (the observer watches them); _DIAG_TC.clean() destroys them. Inject with the runner's HTTP path,
-- never the MCP tool. Lua 5.1.
-- =============================================================================

if not ctld or not ctld.utils then return "[DIAG-TC] ABORT: CTLD not initialized" end
if _DIAG_TC and _DIAG_TC.running then return "[DIAG-TC] ABORT: already running" end

local TAG, BATCH, PAUSE = "[DIAG-TC]", 5, 3
-- 18 blue crates of 1000 kg from the catalogue (Combat Vehicles), by weight key.
local MIX = { 1000.02, 1000.02, 1000.02, 1000.02, 1000.02,     -- Humvee - TOW
              1000.05, 1000.05, 1000.05, 1000.05,               -- Heavy Tank - Abrams
              1000.04, 1000.04, 1000.04,                        -- Med Tank - LAV-25
              1000.01, 1000.01, 1000.01,                        -- Humvee - MG
              1000.03, 1000.03, 1000.03 }                       -- Light Tank - MRAP
local count = math.min(tonumber(_DIAG_TC_COUNT) or #MIX, #MIX)

local function log(fmt, ...) env.info(TAG .. " " .. string.format(fmt, ...)) end
local function done(result)
    _DIAG_TC_RESULT = TAG .. " " .. result
    _DIAG_TC.running = false
    log("%s", result)
    trigger.action.outText(_DIAG_TC_RESULT, 15)
    return _DIAG_TC_RESULT
end

_DIAG_TC = { running = true }
_DIAG_TC_CRATES = {}
_DIAG_TC_RESULT = TAG .. " STARTED"

-- ── the player's C-130J-30, parked ────────────────────────────────────────────
local aircraft
for _, side in ipairs({ coalition.side.BLUE, coalition.side.RED }) do
    for _, u in ipairs(coalition.getPlayers(side) or {}) do
        if u:getTypeName() == "C-130J-30" then aircraft = u end
    end
end
if not aircraft then return done("ABORT: no player C-130J-30") end
local v = aircraft:getVelocity()
if aircraft:inAir() or math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) > 0.5 then
    return done("ABORT: the C-130J-30 must be on the ground and stationary")
end

local mgr      = CTLDCrateManager.getInstance()
local plan     = mgr:getCrateSpawnPlan(aircraft:getTypeName())
local modelKey = mgr:_crateModelKey(aircraft)
local size     = mgr:getCrateSize(modelKey)
if not (plan and size) then return done("ABORT: no crate spawn plan or crate size for this aircraft") end
local sizes = {}
for i = 1, count do sizes[i] = size end
local positions, _, clock = mgr:_planCratePositions(aircraft, sizes, plan, 0)
local coalitionId = aircraft:getCoalition()
local countryId   = ctld.utils.resolveCountryId(coalitionId, aircraft)
local heading     = mgr:_aircraftHeading(aircraft)
local life0       = aircraft:getLife()
log("aircraft %s, life %.1f, %d crates at %s o'clock, plan %s %.1f m, crate size %.1f m", aircraft:getName(), life0,
    count, tostring(clock), tostring(plan.sector), plan.distance, size)

function _DIAG_TC.clean()
    for _, name in ipairs(_DIAG_TC_CRATES) do
        if mgr.crates[name] then mgr:destroyCrate(name) end
        local s = StaticObject.getByName(name)
        if s then pcall(s.destroy, s) end
    end
    log("cleaned %d crate(s)", #_DIAG_TC_CRATES)
    _DIAG_TC_CRATES = {}
end

local function damaged()
    if not aircraft:isExist() then return "the aircraft no longer exists" end
    if aircraft:getLife() < life0 then return string.format("aircraft life %.1f < %.1f", aircraft:getLife(), life0) end
    for _, name in ipairs(_DIAG_TC_CRATES) do
        local s = StaticObject.getByName(name)
        if not (s and s:isExist()) then return "crate " .. name .. " no longer exists" end
    end
end

local nextIndex = 1
local function batch()
    if not _DIAG_TC.running then return nil end
    local last = math.min(nextIndex + BATCH - 1, count)
    for i = nextIndex, last do
        local d = mgr:findDescriptorByWeight(MIX[i])
        local crate = d and mgr:spawnCrate(d, positions[i], coalitionId, aircraft:getName(),
            CTLDCrate.SPAWN_METHOD.MENU_CTLD, countryId, modelKey, heading)
        if crate then
            _DIAG_TC_CRATES[#_DIAG_TC_CRATES + 1] = crate.crateName
            log("crate %d: %s (%s)", i, crate.crateName, d.desc)
        else
            log("crate %d: NOT created (weight %s)", i, tostring(MIX[i]))
        end
    end
    nextIndex = last + 1
    timer.scheduleFunction(function()
        local why = damaged()
        if why then
            done(string.format("STOPPED after %d crate(s): %s", #_DIAG_TC_CRATES, why))
        elseif nextIndex > count then
            done(string.format("DONE %d crate(s), no damage", #_DIAG_TC_CRATES))
        else
            log("batch ok (%d so far), next in %d s", #_DIAG_TC_CRATES, PAUSE)
            timer.scheduleFunction(function() batch() return nil end, nil, timer.getTime() + PAUSE)
        end
        return nil
    end, nil, timer.getTime() + 2)
    return nil
end
batch()
return _DIAG_TC_RESULT

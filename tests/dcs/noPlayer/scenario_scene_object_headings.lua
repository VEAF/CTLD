---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_scene_object_headings.lua
-- CTLD — each object of a scene faces the scene's reference heading plus its step's relative heading
-- (FIX-SCENE-NORTH-CORRECTION, issue #369).
--
-- Plays a test scene of polar steps (statics only: tent, ammo storage, windsock — no FARP, nothing to
-- remove from the airbase list) from a reference unit turned 37°, far from every player, reads back the
-- real heading of each object DCS placed and compares it with the expected heading (±1°). Logs the
-- north correction at the place, i.e. how far the old code turned the objects. Then destroys the scene
-- and checks nothing is left.
--
-- Prerequisites: CTLD loaded (or --inject-ctld). Caucasus test mission.
--
-- Return contract: "[SCN-SCNHDG] PASS <p>/<t>" | "[SCN-SCNHDG] FAIL: <reason>" | "[SCN-SCNHDG] ABORT: <msg>"
--
-- @scenario  SCN-SCNHDG
-- @version   1.0 — 2026-12-14
-- @result    expected: PASS
-- =============================================================================

-- ── 1. CTLD-ready guard ──────────────────────────────────────────────────────
if not ctld or not ctld.utils then
    trigger.action.outText("[SCN-SCNHDG] ABORT: CTLD not initialized. Inject CTLD.lua first.", 15)
    _SCN_SCNHDG_RESULT = "[SCN-SCNHDG] ABORT: CTLD not initialized"
    return _SCN_SCNHDG_RESULT
end

-- ── 2. Double-injection guard ────────────────────────────────────────────────
if _SCN_SCNHDG_RUNNING then
    return _SCN_SCNHDG_RESULT or "[SCN-SCNHDG] RUNNING"
end
_SCN_SCNHDG_RUNNING = true
_SCN_SCNHDG_RESULT  = "[SCN-SCNHDG] STARTED"

do  -- isolation scope
-- ── 3. Constants ─────────────────────────────────────────────────────────────
local TAG        = "[SCN-SCNHDG]"
local MODEL      = "Spec_SceneObjectHeadings"
local REF_HDG    = 37                                -- degrees, map frame
local ANCHOR     = { x = -356482, z = 616908 }       -- open ground on Caucasus (countryside FARP scenario's anchor)
local MIN_PLAYER = 500                               -- metres between the scene and any player
local TOL        = 1                                 -- degrees
local STEPS      = {
    { key = "FARP_Tent",         distance = 40, angle = 0,   rel = 0   },
    { key = "FARP_Ammo_Storage", distance = 40, angle = 90,  rel = 90  },
    { key = "Windsock",          distance = 40, angle = 180, rel = 220 },
    { key = "FARP_Tent",         distance = 40, angle = 270, rel = 310 },
}

-- ── 4. Helpers ───────────────────────────────────────────────────────────────
local function log(msg) ctld.utils.log("INFO", "%s %s", TAG, msg) end

local passed, failed = 0, 0
local function check(id, desc, cond, detail)
    if cond then
        passed = passed + 1
        log("[PASS] " .. id .. ": " .. desc)
    else
        failed = failed + 1
        log("[FAIL] " .. id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
        error(id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
    end
end

-- Signed difference a - b in degrees, in (-180, 180].
local function diff(a, b)
    local d = (a - b) % 360
    if d > 180 then d = d - 360 end
    return d
end

local function headingOf(obj)
    local p = obj:getPosition()
    return (math.deg(math.atan2(p.x.z, p.x.x)) % 360 + 360) % 360
end

local scene, objs

-- ── 5. Cleanup ───────────────────────────────────────────────────────────────
local function cleanup()
    if scene then pcall(function() CTLDSceneManager.getInstance():destroyScene(scene) end) end
end

-- ── 6. Test logic (pcall) ────────────────────────────────────────────────────
local _ok, _err = pcall(function()
    local y = land.getHeight({ x = ANCHOR.x, y = ANCHOR.z })
    local pos = { x = ANCHOR.x, y = y, z = ANCHOR.z }

    -- No player near the scene.
    local nearest = math.huge
    for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
        for _, u in ipairs(coalition.getPlayers(side) or {}) do
            local p = u:getPoint()
            local d = math.sqrt((p.x - pos.x) ^ 2 + (p.z - pos.z) ^ 2)
            if d < nearest then nearest = d end
        end
    end
    check("SCNHDG.0", "no player within " .. MIN_PLAYER .. " m", nearest > MIN_PLAYER,
        string.format("nearest player %.0f m", nearest))

    local north = math.deg(ctld.utils.getNorthCorrectionInRadians("SCN-SCNHDG", pos))
    log(string.format("north correction here: %.3f deg (the old code subtracted atan(dz) instead: up to ~90 deg)", north))

    local steps = {}
    for _, s in ipairs(STEPS) do
        steps[#steps + 1] = { delayAfterPreviousStep = 0, registryKey = s.key,
            polar = { distance = s.distance, angle = s.angle }, relativeHeadingInDegrees = s.rel }
    end
    CTLDSceneManager.getInstance():registerSceneModel({ name = MODEL, steps = steps })

    local hdgRad = math.rad(REF_HDG)
    local refUnit = {
        isExist      = function() return true end,
        getName      = function() return "__scn_scnhdg__" end,
        getCoalition = function() return coalition.side.BLUE end,
        getCountry   = function() return country.id.USA end,
        getPoint     = function() return pos end,
        getPosition  = function() return { x = { x = math.cos(hdgRad), y = 0, z = math.sin(hdgRad) }, p = pos } end,
    }
    scene = CTLDSceneManager.getInstance():playScene(refUnit, MODEL, {}, nil)
    check("SCNHDG.1", "scene started", scene ~= nil)
    check("SCNHDG.2", "one object per step", #scene._spawnedObjs == #STEPS,
        string.format("%d objects for %d steps", #scene._spawnedObjs, #STEPS))

    local worst = 0
    for i, s in ipairs(STEPS) do
        local obj = scene._spawnedObjs[i]
        local got = headingOf(obj)
        local want = (REF_HDG + s.rel) % 360
        local off = diff(got, want)
        if math.abs(off) > math.abs(worst) then worst = off end
        log(string.format("step %d %s: heading %.2f, expected %.2f, off %.3f", i, s.key, got, want, off))
        check("SCNHDG.3." .. i, s.key .. " faces " .. want .. " deg", math.abs(off) <= TOL,
            string.format("got %.2f", got))
    end
    log(string.format("largest deviation %.3f deg over %d objects", worst, #STEPS))

    objs = scene._spawnedObjs
    CTLDSceneManager.getInstance():destroyScene(scene)
    scene = nil
end)

-- ── 7. Result ────────────────────────────────────────────────────────────────
pcall(cleanup)

local function finish(result)
    _SCN_SCNHDG_RESULT = result
    _SCN_SCNHDG_RUNNING = false
    trigger.action.outText(result, 30)
end

if not _ok then
    finish(TAG .. " FAIL: " .. tostring(_err))
    return _SCN_SCNHDG_RESULT
end

-- DCS removes a destroyed static at a later frame: count what is left two seconds on.
timer.scheduleFunction(function()
    local left = 0
    for _, o in ipairs(objs or {}) do
        local okExist, exists = pcall(function() return o:isExist() end)
        if okExist and exists then left = left + 1 end
    end
    local ok, err = pcall(check, "SCNHDG.4", "every object destroyed", left == 0, left .. " left")
    if ok then
        finish(TAG .. " PASS " .. passed .. "/" .. (passed + failed))
    else
        finish(TAG .. " FAIL: " .. tostring(err))
    end
end, nil, timer.getTime() + 2)
return _SCN_SCNHDG_RESULT

end  -- do isolation scope
return _SCN_SCNHDG_RESULT

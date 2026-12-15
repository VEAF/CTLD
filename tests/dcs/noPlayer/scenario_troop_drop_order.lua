---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- tests/dcs/noPlayer/scenario_troop_drop_order.lua
-- CTLD — a dropped group goes where its template's drop order sends it (FEAT-TROOP-DROP-ORDER).
--
-- Far from every player, on open ground, sets up a blue waypoint zone (a test zone added to the zone
-- manager, drawn on the F10 map) and a red rifleman holding fire, then drops four blue riflemen and gives
-- each the order CTLD gives a dropped group of that drop order:
--   A  zoneThenEnemyThenWander, inside the zone      -> marches to the zone's centre (away from the enemy)
--   B  zoneOnly, outside every zone                  -> marches to the zone's centre
--   C  enemyOnly, inside the zone                    -> marches to the enemy (away from the zone's centre)
--   D  enemyOnly, no enemy within its search distance -> stays where it was dropped
-- About 30 s later, compares the direction each group moved with the direction of its expected target.
-- Also checks how a template's drop order is read (values, old names, unknown value, every loaded template).
-- Then removes the groups, the zone and the drawings.
--
-- Prerequisites: CTLD loaded (or --inject-ctld). Caucasus test mission.
--
-- Return contract: "[SCN-DROPORD] STARTED" then "[SCN-DROPORD] PASS <p>/<t>" | "[SCN-DROPORD] FAIL: <reason>"
--                  | "[SCN-DROPORD] ABORT: <msg>"
--
-- @scenario  SCN-DROPORD
-- @version   1.0 — 2026-12-15
-- @result    expected: PASS
-- =============================================================================

-- ── 1. CTLD-ready guard ──────────────────────────────────────────────────────
if not ctld or not ctld.utils then
    trigger.action.outText("[SCN-DROPORD] ABORT: CTLD not initialized. Inject CTLD.lua first.", 15)
    _SCN_DROPORD_RESULT = "[SCN-DROPORD] ABORT: CTLD not initialized"
    return _SCN_DROPORD_RESULT
end

-- ── 2. Double-injection guard ────────────────────────────────────────────────
if _SCN_DROPORD_RUNNING then
    return _SCN_DROPORD_RESULT or "[SCN-DROPORD] RUNNING"
end
_SCN_DROPORD_RUNNING = true
_SCN_DROPORD_RESULT  = "[SCN-DROPORD] STARTED"

do  -- isolation scope
-- ── 3. Constants ─────────────────────────────────────────────────────────────
local TAG        = "[SCN-DROPORD]"
local ANCHOR     = { x = -325985, z = 633105 }   -- dry, flat ground on Caucasus (21 m of relief over the test area)
local MIN_PLAYER = 500                           -- metres between the test area and any player
local ZONE_NAME  = "__scn_dropord_wpz__"
local ZONE_R     = 500
local WAIT_S     = 30                            -- seconds between the orders and the measure
local MIN_MOVE   = 20                            -- metres a marching group must have covered
local MAX_STILL  = 10                            -- metres a group told nothing may have drifted
local MAX_ANGLE  = 25                            -- degrees between the move and the expected target
local SEARCH     = 5000                          -- search distance given to A, B and C
local MARK_BASE  = 99600

-- Offsets from the anchor (x north, z east).
local WPZ_OFF   = { x =  800, z =    0 }
local ENEMY_OFF = { x = -800, z =    0 }
local DROPS = {
    { id = "A", order = "zoneThenEnemyThenWander", off = { x = 600, z =    0 }, target = "zone",  other = "enemy" },
    { id = "B", order = "zoneOnly",                off = { x = 800, z = 1500 }, target = "zone",  other = "enemy" },
    { id = "C", order = "enemyOnly",               off = { x = 600, z =  100 }, target = "enemy", other = "zone"  },
    { id = "D", order = "enemyOnly",               off = { x =   0, z = -1500 }, target = nil, search = 100 },
}

-- ── 4. Helpers ───────────────────────────────────────────────────────────────
local function log(msg) ctld.utils.log("INFO", "%s %s", TAG, msg) end

local passed, failed = 0, 0
local function check(id, desc, cond, detail)
    if cond then
        passed = passed + 1
        log("[PASS] " .. id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
    else
        failed = failed + 1
        log("[FAIL] " .. id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
        error(id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
    end
end

local function at(off)
    local p = { x = ANCHOR.x + off.x, z = ANCHOR.z + off.z }
    p.y = land.getHeight({ x = p.x, y = p.z })
    return p
end

local function dist2d(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

-- Angle in degrees between the move from -> to and the direction from -> target.
local function angleTo(from, to, target)
    local mx, mz = to.x - from.x, to.z - from.z
    local tx, tz = target.x - from.x, target.z - from.z
    local m, t = math.sqrt(mx * mx + mz * mz), math.sqrt(tx * tx + tz * tz)
    if m == 0 or t == 0 then return 180 end
    local c = (mx * tx + mz * tz) / (m * t)
    if c > 1 then c = 1 elseif c < -1 then c = -1 end
    return math.deg(math.acos(c))
end

local function spawnRifleman(name, side, countryId, p)
    return coalition.addGroup(countryId, Group.Category.GROUND, {
        name = name, task = "Ground Nothing",
        units = { { name = name .. "_u1", type = "Soldier M4", x = p.x, y = p.z, heading = 0, skill = "Average",
                    playerCanDrive = false } },
    })
end

local function leaderPoint(name)
    local g = Group.getByName(name)
    if not g then return nil end
    local u = g:getUnit(1)
    if not (u and u:isExist()) then return nil end
    return u:getPoint()
end

local tm = CTLDTroopManager.getInstance()
local zm = CTLDZoneManager.getInstance()
local groups, marks = {}, {}
local start = {}
local wpzCentre, enemyPt

-- ── 5. Cleanup ───────────────────────────────────────────────────────────────
local function cleanup()
    for _, name in ipairs(groups) do
        pcall(function() local g = Group.getByName(name); if g then g:destroy() end end)
    end
    zm._troopZones[ZONE_NAME] = nil
    for _, id in ipairs(marks) do pcall(trigger.action.removeMark, id) end
end

local function finish(result)
    pcall(cleanup)
    _SCN_DROPORD_RESULT = result
    _SCN_DROPORD_RUNNING = false
    trigger.action.outText(result, 30)
end

-- ── 6. Setup and orders (pcall) ──────────────────────────────────────────────
local _ok, _err = pcall(function()
    wpzCentre = at(WPZ_OFF)
    enemyPt   = at(ENEMY_OFF)

    -- No player near the test area.
    local nearest = math.huge
    for _, side in ipairs({ coalition.side.RED, coalition.side.BLUE }) do
        for _, u in ipairs(coalition.getPlayers(side) or {}) do
            local d = dist2d(u:getPoint(), at({ x = 0, z = 0 }))
            if d < nearest then nearest = d end
        end
    end
    check("DROPORD.0", "no player within " .. (MIN_PLAYER + 2000) .. " m of the anchor", nearest > MIN_PLAYER + 2000,
        string.format("nearest player %.0f m", nearest))

    -- How a template's drop order is read.
    check("DROPORD.1.1", "dropOrder zoneOnly is read", tm:_dropOrderOf({ name = "__t1", dropOrder = "zoneOnly" }) == "zoneOnly")
    check("DROPORD.1.2", "old name gotoNearestWPZ reads as zoneOnly",
        tm:_dropOrderOf({ name = "__t2", dropOrder = "gotoNearestWPZ" }) == "zoneOnly")
    check("DROPORD.1.3", "old template task AttackNearestEnemyOnLos reads as enemyOnly",
        tm:_dropOrderOf({ name = "__t3", specificParams = { task = "AttackNearestEnemyOnLos" } }) == "enemyOnly")
    check("DROPORD.1.4", "an unknown value gives the default",
        tm:_dropOrderOf({ name = "__t4", dropOrder = "charge" }) == "zoneThenEnemyThenWander")
    local valid = { zoneThenEnemyThenWander = true, zoneOnly = true, enemyOnly = true }
    local count, bad = 0, {}
    for _, tmpl in ipairs(tm._templates) do
        count = count + 1
        local o = tm:_dropOrderOf(tmpl)
        if not valid[o] then bad[#bad + 1] = tostring(tmpl.name) .. "=" .. tostring(o) end
    end
    check("DROPORD.1.5", "every loaded template has a valid drop order", count > 0 and #bad == 0,
        count .. " templates" .. (#bad > 0 and (", bad: " .. table.concat(bad, ", ")) or ""))

    -- The waypoint zone (blue) and the enemy (red, holding fire).
    zm._troopZones[ZONE_NAME] = CTLDTroopZone:new({
        dcsName = ZONE_NAME, zoneName = ZONE_NAME, coalition = coalition.side.BLUE,
        center = wpzCentre, radius = ZONE_R, isWaypoint = true, active = true,
    })
    check("DROPORD.2.1", "drop A is inside the test zone", zm:getWaypointZoneAt(at(DROPS[1].off), coalition.side.BLUE) ~= nil)
    check("DROPORD.2.2", "drop B is outside every zone", zm:getWaypointZoneAt(at(DROPS[2].off), coalition.side.BLUE) == nil)
    marks[#marks + 1] = MARK_BASE
    trigger.action.circleToAll(-1, MARK_BASE, wpzCentre, ZONE_R, { 0, 0.8, 0, 1 }, { 0, 0.8, 0, 0.15 }, 1, true,
        "SCN-DROPORD waypoint zone")

    local red = spawnRifleman("__scn_dropord_red__", coalition.side.RED, country.id.RUSSIA, enemyPt)
    check("DROPORD.2.3", "enemy spawned", red ~= nil)
    groups[#groups + 1] = "__scn_dropord_red__"
    pcall(function() red:getController():setOption(AI.Option.Ground.id.ROE, AI.Option.Ground.val.ROE.WEAPON_HOLD) end)

    -- Nothing of the mission is nearer than the test zone and the test enemy.
    local nearestZone = zm:getNearestWaypointZone(at(DROPS[2].off), coalition.side.BLUE)
    check("DROPORD.2.4", "the test zone is the nearest waypoint zone of B",
        nearestZone ~= nil and nearestZone.zoneName == ZONE_NAME, "got " .. tostring(nearestZone and nearestZone.zoneName))
    local nearestEnemy = tm:_nearestEnemyPoint(at(DROPS[3].off), coalition.side.BLUE, SEARCH)
    check("DROPORD.2.5", "the test enemy is the nearest enemy of C",
        nearestEnemy ~= nil and dist2d(nearestEnemy, enemyPt) < 5,
        nearestEnemy and string.format("%.0f m from the test enemy", dist2d(nearestEnemy, enemyPt)) or "none")

    for i, d in ipairs(DROPS) do
        local name = "__scn_dropord_" .. d.id .. "__"
        local p = at(d.off)
        local g = spawnRifleman(name, coalition.side.BLUE, country.id.USA, p)
        check("DROPORD.3." .. d.id, "group " .. d.id .. " (" .. d.order .. ") spawned", g ~= nil)
        groups[#groups + 1] = name
        start[d.id] = p
        marks[#marks + 1] = MARK_BASE + i
        trigger.action.markToAll(MARK_BASE + i, "SCN-DROPORD " .. d.id .. " " .. d.order, p, true)
        tm:_orderDropped(name, p, coalition.side.BLUE, d.order, d.search or SEARCH)
    end
    log("orders given; measuring in " .. WAIT_S .. " s")
end)

if not _ok then
    finish(TAG .. " FAIL: " .. tostring(_err))
    return _SCN_DROPORD_RESULT
end

-- ── 7. Measure ───────────────────────────────────────────────────────────────
timer.scheduleFunction(function()
    local ok, err = pcall(function()
        local targets = { zone = wpzCentre, enemy = enemyPt }
        for _, d in ipairs(DROPS) do
            local name = "__scn_dropord_" .. d.id .. "__"
            local now = leaderPoint(name)
            check("DROPORD.4." .. d.id .. ".0", "group " .. d.id .. " alive", now ~= nil)
            local moved = dist2d(start[d.id], now)
            if d.target then
                local aT = angleTo(start[d.id], now, targets[d.target])
                local aO = angleTo(start[d.id], now, targets[d.other])
                local detail = string.format("moved %.0f m, %.0f deg off the %s, %.0f deg off the %s",
                    moved, aT, d.target, aO, d.other)
                check("DROPORD.4." .. d.id .. ".1", d.id .. " (" .. d.order .. ") marches", moved >= MIN_MOVE, detail)
                check("DROPORD.4." .. d.id .. ".2", d.id .. " heads for the " .. d.target, aT <= MAX_ANGLE, detail)
            else
                check("DROPORD.4." .. d.id .. ".1", d.id .. " (" .. d.order .. ", no enemy in range) stays put",
                    moved <= MAX_STILL, string.format("moved %.0f m", moved))
            end
        end
    end)
    if ok then
        finish(TAG .. " PASS " .. passed .. "/" .. (passed + failed))
    else
        finish(TAG .. " FAIL: " .. tostring(err))
    end
end, nil, timer.getTime() + WAIT_S)
return _SCN_DROPORD_RESULT

end  -- do isolation scope
return _SCN_DROPORD_RESULT

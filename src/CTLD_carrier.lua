-- ============================================================
-- CTLD_carrier.lua -- abandoned aircraft (GitHub #390)
--
-- An aircraft is abandoned when it no longer exists while CTLD holds cargo for it: crashed, destroyed, or its slot left
-- by the pilot. Nothing can be read from it then, so whoever holds cargo takes a snapshot of its carrier at every pass,
-- and one rule decides what becomes of the cargo: ctld.carrier.keeps(snapshot).
--
-- The "player left unit" event is not used: DCS also sends it when a mere crew member leaves an aircraft that still
-- flies.
-- ============================================================

ctld.carrier = ctld.carrier or {}

local _dead = {}   -- unit name -> runtime id of the unit a death or crash event named
local _taken = {}  -- abandoned aircraft -> { depth already occupied by its cargo put down, at what time }

--- Forget the death events seen so far.
function ctld.carrier.reset()
    _dead = {}
    _taken = {}
end

--- S_EVENT_DEAD / S_EVENT_CRASH: that unit crashed, its cargo is lost whatever its last known state.
function ctld.carrier.onDead(_, event)
    local initiator = event and event.initiator
    local name = ctld.utils.safeObjectName(initiator)
    if name then _dead[name] = initiator.id_ or true end
end

--- True when `unit` no longer exists. A slot retaken at once gives a new unit of the same name: not the same one.
-- @param unit     Unit  the unit the cargo was loaded into
-- @param snapshot table|nil  the last snapshot taken of it
function ctld.carrier.isGone(unit, snapshot)
    local ok, exists = pcall(function() return unit ~= nil and unit:isExist() end)
    if not (ok and exists) then return true end
    if snapshot and snapshot.name then
        local current = Unit.getByName(snapshot.name)
        if not current or current.id_ ~= snapshot.id then return true end
    end
    return false
end

--- Where the carrier is and how, as needed to put its cargo down once it is gone.
-- @return table|nil  nil when the unit cannot be read
function ctld.carrier.snapshot(unit)
    local ok, snap = pcall(function()
        local point = unit:getPoint()
        local typeName = unit:getTypeName()
        local plan = CTLDCrateManager.getCrateSpawnPlan(CTLDCrateManager, typeName)
        local okBox, box = pcall(function() return unit:getDesc().box end)
        local axis, distance, rowLength
        if plan then
            axis = (plan.sector == "side" and 90) or (plan.sector == "rear" and 180) or 0
            distance = plan.distance
            if okBox and box then
                rowLength = (plan.sector == "side") and (box.max.x - box.min.x) or (box.max.z - box.min.z)
            end
        else
            axis = 180
            distance = (ctld.utils.getSecureDistanceFromUnit(unit:getName()) or 10) + 5
        end
        return {
            name      = unit:getName(),
            id        = unit.id_,
            ref       = { x = point.x, y = point.z },
            heading   = ctld.utils.getHeadingInRadians("ctld.carrier.snapshot", unit, true),
            inAir     = ctld.utils.inAir(unit),
            axis      = axis,
            distance  = distance,
            rowLength = rowLength,
            safe      = ctld.utils.getSecureDistanceFromUnit(unit:getName()) or 10,
        }
    end)
    return ok and snap or nil
end

--- The one rule: the cargo of an abandoned aircraft is destroyed, unless the aircraft was on the ground, did not crash
-- and the mission keeps such cargo.
-- @return boolean  true when the cargo is to be put down where the aircraft was
function ctld.carrier.keeps(snapshot)
    if not snapshot or snapshot.inAir then return false end
    if _dead[snapshot.name] == (snapshot.id or true) then return false end
    return ctld.gs("keepCargoOnGroundAbandon") == true
end

--- Ground positions for `sizes` items put down where the aircraft was, in rows clear of its hull (the rows of a crate
-- request). Crates, vehicles and troops of one aircraft are placed by separate calls: each goes further out than the
-- previous one, so that none overlaps another or an aircraft taking the same slot.
-- @param sizes table  largest horizontal extent of each item, metres
-- @param clearance number|nil  extra distance for items placed by their centre (a troop group)
-- @return table  one {x, y, z} per item
function ctld.carrier.positions(snapshot, sizes, clearance)
    local gap = tonumber(ctld.gs("crateSpawnGap")) or 0.5
    local now = timer.getTime()
    local key = tostring(snapshot.name) .. "/" .. tostring(snapshot.id)
    local taken = _taken[key]
    local depth = (taken and now - taken.time < 10) and taken.depth or 0
    local largest = 0
    for _, size in ipairs(sizes) do largest = math.max(largest, size) end
    -- The first row of a later call starts half its own size beyond what is already there.
    local start = snapshot.distance + (clearance or 0) + (depth > 0 and depth + largest / 2 or 0)
    local rows = ctld.utils.getCrateRowPositions(snapshot.ref, snapshot.heading, snapshot.axis, start, sizes,
        gap, snapshot.rowLength)
    local axis = snapshot.heading + math.rad(snapshot.axis)
    local farthest = start
    local positions = {}
    for i, p in ipairs(rows) do
        farthest = math.max(farthest, (p.x - snapshot.ref.x) * math.cos(axis) + (p.z - snapshot.ref.y) * math.sin(axis))
        positions[i] = { x = p.x, y = land.getHeight({ x = p.x, y = p.z }), z = p.z }
    end
    _taken[key] = { depth = farthest - snapshot.distance + largest / 2 + gap, time = now }
    return positions
end

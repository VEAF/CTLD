---@diagnostic disable
-- tests/ci/functional/abandoned_troops_spec.lua
-- FEAT-ABANDONED-CARGO ticket 03 -- the troops of an abandoned aircraft (GitHub #390): gone with it, or put down
-- where it was when it was on the ground and keepCargoOnGroundAbandon is on.
-- ============================================================

describe("abandoned aircraft: troops", function()

    local tm, jm, aircraft, exists, airborne, keep, spawned, unloaded, deregistered, ordered
    local orig = {}

    local function makeAircraft()
        local unit = { id_ = 1 }
        unit.getName      = function() return "at_player" end
        unit.getTypeName  = function() return "UH-1H" end
        unit.isExist      = function() return exists end
        unit.getPoint     = function() return { x = 1000, y = 0, z = 2000 } end
        unit.getPosition  = function()
            return { p = unit.getPoint(), x = { x = 1, y = 0, z = 0 }, y = { x = 0, y = 1, z = 0 },
                     z = { x = 0, y = 0, z = 1 } }
        end
        unit.getDesc      = function() return { box = { min = { x = -8, y = 0, z = -7 }, max = { x = 8, y = 4, z = 7 } } } end
        unit.getCoalition = function() return coalition.side.BLUE end
        return unit
    end

    local function board()
        local group = CTLDTroopGroup:new({
            templateKey = "k", templateName = "Squad", unitTotal = 4, weight = 400,
            coalitionId = coalition.side.BLUE, countryId = 2, state = CTLDTroopGroup.STATE.TRZ_LOADED,
            _jtacUnits = { at_jtac = true },
        })
        tm:_board(aircraft, group)
        return group
    end

    before_each(function()
        exists, airborne, keep = true, false, false
        spawned, unloaded, deregistered = {}, {}, {}
        ordered = 0
        CTLDTroopManager._instance = nil
        EventDispatcher._instance = nil
        tm = CTLDTroopManager.getInstance()
        ctld.carrier.reset()
        aircraft = makeAircraft()
        jm = CTLDJTACManager.getInstance()
        orig.deregister, orig.lase = jm.deregisterJTAC, jm.startLaseTroopUnit
        jm.deregisterJTAC = function(_, n) deregistered[#deregistered + 1] = n end
        jm.startLaseTroopUnit = function() end
        orig.getByName = Unit.getByName
        Unit.getByName = function(n) if n == "at_player" and exists then return aircraft end end
        orig.gs = ctld.gs
        ctld.gs = function(k)
            if k == "keepCargoOnGroundAbandon" then return keep end
            return orig.gs(k)
        end
        orig.inAir, ctld.utils.inAir = ctld.utils.inAir, function() return airborne end
        orig.spawn = CTLDObjectRegistry.spawnObject
        CTLDObjectRegistry.spawnObject = function(_, _, _, x, z)
            spawned[#spawned + 1] = { x = x, z = z }
            local name = "AT_grp" .. #spawned
            return { getName = function() return name end, isExist = function() return true end,
                     getUnits = function() return {} end }
        end
        tm._orderDropped = function() ordered = ordered + 1 end
        EventDispatcher.getInstance():subscribe("OnTroopsUnloaded", function(p) unloaded[#unloaded + 1] = p end)
    end)

    after_each(function()
        jm.deregisterJTAC, jm.startLaseTroopUnit = orig.deregister, orig.lase
        Unit.getByName = orig.getByName
        ctld.gs, ctld.utils.inAir, CTLDObjectRegistry.spawnObject = orig.gs, orig.inAir, orig.spawn
        CTLDTroopManager._instance = nil
    end)

    local function abandon()
        tm:cleanupDeadTransports()
        exists = false
        tm:cleanupDeadTransports()
        tm:cleanupDeadTransports()
    end

    for _, case in ipairs({
        { "left in flight, option on", inAir = true, keep = true },
        { "left on the ground, option off", inAir = false, keep = false },
    }) do
        it(case[1] .. ": troops and JTAC gone", function()
            airborne, keep = case.inAir, case.keep
            board()
            abandon()
            assert.is_nil(tm._inTransit.at_player)
            assert.equals(0, #spawned)
            assert.same({ "at_jtac" }, deregistered)
        end)
    end

    it("crashed on the ground, option on: gone", function()
        keep = true
        board()
        ctld.carrier.onDead(nil, { initiator = aircraft })
        abandon()
        assert.equals(0, #spawned)
        assert.is_nil(tm._inTransit.at_player)
    end)

    it("left on the ground, option on: each group on the ground beside the aircraft, apart, extractable", function()
        keep = true
        board(); board()
        abandon()
        assert.equals(2, #spawned)
        assert.equals(0, ordered, "they stay where they are put")
        for _, p in ipairs(spawned) do
            assert.is_true(math.sqrt((p.x - 1000) ^ 2 + (p.z - 2000) ^ 2) >= 15, "clear of the aircraft")
        end
        assert.is_true(math.sqrt((spawned[1].x - spawned[2].x) ^ 2 + (spawned[1].z - spawned[2].z) ^ 2) >= 10)
        assert.same({ "AT_grp1", "AT_grp2" }, tm._droppedGroups[coalition.side.BLUE])
        assert.is_nil(tm._inTransit.at_player)
        assert.equals(2, #unloaded)
        assert.equals("abandoned", unloaded[1].method)
    end)

    it("slot retaken at once: the new aircraft carries nothing", function()
        board()
        exists = false
        local new = makeAircraft()
        new.id_, new.isExist = 2, function() return true end
        Unit.getByName = function() return new end
        tm:cleanupDeadTransports()
        assert.is_nil(tm._inTransit.at_player)
    end)

    it("an aircraft that still exists keeps its troops", function()
        board()
        tm:cleanupDeadTransports()
        tm:cleanupDeadTransports()
        assert.equals(1, #tm._inTransit.at_player)
    end)

    it("the player now in that slot gets the troop menu rebuilt", function()
        local pm = CTLDPlayerManager.getInstance()
        local previous, refreshed = pm._players.at_player, 0
        pm._players.at_player = { unitName = "at_player", groupId = 1 }
        tm.refreshMenuSection = function() refreshed = refreshed + 1 end
        board()
        abandon()
        pm._players.at_player = previous
        assert.equals(1, refreshed)
    end)
end)

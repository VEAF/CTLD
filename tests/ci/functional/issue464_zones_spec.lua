---@diagnostic disable
-- Minor defects of issue #464: zones, recon, beacons

describe("#464 zones, recon, beacons", function()
    local origGs, origByName, origFlag

    before_each(function()
        CTLDZoneManager._instance = nil
        CTLDBeaconManager._instance = nil
        origGs, origByName, origFlag = ctld.gs, Unit.getByName, trigger.action.setUserFlag
    end)

    after_each(function()
        ctld.gs, Unit.getByName, trigger.action.setUserFlag = origGs, origByName, origFlag
        CTLDZoneManager._instance = nil
        CTLDBeaconManager._instance = nil
    end)

    local function zone(pickup)
        return { active = true, coalition = 0, isAlive = function() return true end,
            isInZone = function() return true end, hasPickup = function() return pickup end }
    end

    it("finds the pickup zone under an overlapping waypoint zone", function()
        local zm = CTLDZoneManager.getInstance()
        zm._troopZones = { wpz = zone(false), trz = zone(true) }
        Unit.getByName = function()
            return { isExist = function() return true end, getCoalition = function() return 2 end,
                getPoint = function() return { x = 0, y = 0, z = 0 } end }
        end
        assert.equals(zm._troopZones.trz, zm:getTroopZoneForUnit("u"))
    end)

    it("writes no flag for an extract zone whose flag is nil", function()
        local z = CTLDTroopZone:new({ dcsName = "EXZ_a_nil_0", zoneName = "a", coalition = 0,
            center = { x = 0, y = 0, z = 0 }, radius = 10, isExtract = true, active = true })
        assert.is_true(z:hasExtract())
        local written = false
        trigger.action.setUserFlag = function() written = true end
        assert.is_false((z:incrementObjective(1)))
        assert.is_false(written)
    end)

    it("registers a logistic type born after the start", function()
        ctld.gs = function(k) if k == "logisticUnitTypes" then return { "Ural" } end return origGs(k) end
        local zm = CTLDZoneManager.getInstance()
        zm:onBirth({ initiator = { isExist = function() return true end, getName = function() return "born-464" end,
            getTypeName = function() return "Ural" end, getCoalition = function() return 2 end,
            getPoint = function() return { x = 0, y = 0, z = 0 } end } })
        assert.is_not_nil(zm._logisticZones["born-464"])
    end)

    it("recycles no frequency still in use", function()
        local bm = CTLDBeaconManager.getInstance()
        local free, used = { 1 }, { 2, 3 }
        assert.equals(1, bm:_pickFreq(free, used))
        assert.is_nil(bm:_pickFreq(free, used))
        assert.same({ 2, 3, 1 }, used)
    end)

    it("destroys the groups already spawned when one of the three fails", function()
        local bm = CTLDBeaconManager.getInstance()
        local n, destroyed = 0, 0
        bm._spawnBeaconUnit = function()
            n = n + 1
            if n == 3 then return nil end
            return { destroy = function() destroyed = destroyed + 1 end, getName = function() return "g" .. n end }
        end
        assert.is_nil((bm:createAtPoint({ x = 0, y = 0, z = 0 }, coalition.side.BLUE, country.id.USA)))
        assert.equals(2, destroyed)
    end)
end)

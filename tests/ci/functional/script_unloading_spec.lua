---@diagnostic disable
-- Script unloading (ctld.unloadTransport / unloadInProximityToEnemy) unloads vehicles again, as in v1.

describe("script unloading of vehicles", function()
    local origGs, origByName, origDetect, spawner, unit, tm, zm, origInZone, zone, inAir, setDown, restored

    local function aboard()
        local types = {}
        for _, v in ipairs(spawner:findLoadedVehicles(unit)) do types[#types + 1] = v.vehicleType end
        table.sort(types)
        return types
    end

    before_each(function()
        origByName = Unit.getByName
        CTLDVehicleSpawner._instance, CTLDTroopManager._instance = nil, nil
        spawner, tm = CTLDVehicleSpawner.getInstance(), CTLDTroopManager.getInstance()
        spawner._updateVehicleCargo = function() end
        spawner.refreshVehicleMenuSectionsForUnit = function() end
        setDown = {}
        spawner.unloadVehicle = function(self, veh, _, _, _, rear, extra)
            setDown[#setDown + 1] = { type = veh.vehicleType, extra = extra, rear = rear }
            veh:setState(CTLDVehicle.STATE.WAITING)
        end
        unit = { getName = function() return "big1" end, getTypeName = function() return "Big" end,
            isExist = function() return true end, getPlayerName = function() return nil end,
            getCoalition = function() return 2 end, getCountry = function() return 2 end,
            getPoint = function() return { x = 0, y = 0, z = 0 } end }
        Unit.getByName = function() return unit end
        inAir, restored, zone = false, 0, nil
        tm._isInAir = function() return inAir end
        zm = CTLDZoneManager.getInstance()
        origInZone = zm.isUnitInZone
        zm.isUnitInZone = function(_, _, kind) if kind == "pickup" then return zone end end
        for _, t in ipairs({ "A", "B", "B" }) do spawner:_createAboard(unit, t) end
    end)

    after_each(function()
        Unit.getByName, zm.isUnitInZone = origByName, origInZone
        CTLDVehicleSpawner._instance, CTLDTroopManager._instance = nil, nil
    end)

    it("without a list sets every vehicle down, spaced out", function()
        assert.is_true(tm:unloadTransport("big1"))
        assert.same({}, aboard())
        assert.same({ 0, 10, 20 }, { setDown[1].extra, setDown[2].extra, setDown[3].extra })
    end)

    it("an AI transport sets them down behind, a player in front", function()
        tm:unloadTransport("big1", { "A" })
        assert.is_true(setDown[1].rear)
        unit.getPlayerName = function() return "Joe" end
        tm:unloadTransport("big1", { "B" })
        assert.is_false(setDown[2].rear)
    end)

    it("delivers the vehicle an AI transport took from a zone's virtual stock", function()
        local core = CTLDCoreManager.getInstance()
        local orig, delivered = core._deliverAIVehicle, nil
        core._deliverAIVehicle = function(self, _, name, entry) delivered = entry.type
            self._aiTransportVehicle[name] = nil end
        for _, v in ipairs(spawner:findLoadedVehicles(unit)) do v:setState("LOST") end
        core._aiTransportVehicle.big1 = { type = "A" }
        assert.is_false(tm:unloadTransport("big1", { "Z" }))
        inAir = true
        assert.is_false(tm:unloadTransport("big1"))
        inAir = false
        assert.is_true(tm:unloadTransport("big1"))
        core._deliverAIVehicle = orig
        assert.equals("A", delivered)
        assert.is_nil(core._aiTransportVehicle.big1)
    end)

    it("gives the stock vehicle back in an AI pickup zone, but not when an enemy is in sight", function()
        local core = CTLDCoreManager.getInstance()
        local origDeliver, origZoneAt = core._deliverAIVehicle, zm.getAIPickupZoneAt
        origDetect = CTLDJTACDetector.findNearestVisibleEnemy
        local delivered, back = 0, 0
        core._deliverAIVehicle = function(self, _, name) delivered = delivered + 1
            self._aiTransportVehicle[name] = nil end
        zm.getAIPickupZoneAt = function() return { aiRestoreVehicleStock = function() back = back + 1 end } end
        CTLDJTACDetector.findNearestVisibleEnemy = function() return {} end
        for _, v in ipairs(spawner:findLoadedVehicles(unit)) do v:setState("LOST") end
        core._aiTransportVehicle.big1 = { type = "A" }
        assert.is_true(tm:unloadTransport("big1"))
        assert.same({ 0, 1 }, { delivered, back })
        core._aiTransportVehicle.big1 = { type = "A" }
        assert.is_true(tm:unloadInProximityToEnemy("big1", 500))
        assert.same({ 1, 1 }, { delivered, back })
        core._deliverAIVehicle, zm.getAIPickupZoneAt = origDeliver, origZoneAt
        CTLDJTACDetector.findNearestVisibleEnemy = origDetect
    end)

    it("with a list unloads one vehicle per item, ignoring what is not aboard", function()
        assert.is_true(ctld.unloadTransport("big1", { "B", "Z" }) == nil)
        assert.same({ "A", "B" }, aboard())
    end)

    it("in a pickup zone gives them back to the base and one stock to a zone counting groups", function()
        zone = { countsGroups = true, restoreStock = function(_, n) restored = restored + n end }
        assert.is_true(tm:unloadTransport("big1"))
        assert.same({}, aboard())
        assert.equals(0, #setDown)
        assert.equals(1, restored)
    end)

    it("keeps them aboard in flight", function()
        inAir = true
        assert.is_false(tm:unloadTransport("big1"))
        assert.equals(3, #aboard())
    end)

    it("unloadInProximityToEnemy sets the vehicles down once an enemy is seen", function()
        origDetect = CTLDJTACDetector.findNearestVisibleEnemy
        CTLDJTACDetector.findNearestVisibleEnemy = function() return nil end
        assert.is_false(tm:unloadInProximityToEnemy("big1", 500))
        CTLDJTACDetector.findNearestVisibleEnemy = function() return {} end
        assert.is_true(tm:unloadInProximityToEnemy("big1", 500))
        CTLDJTACDetector.findNearestVisibleEnemy = origDetect
        assert.same({}, aboard())
    end)
end)

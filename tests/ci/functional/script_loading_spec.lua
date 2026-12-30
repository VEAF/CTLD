---@diagnostic disable
-- Script loading (ctld.loadTransport / preLoadTransport) puts vehicles aboard again, as in v1.

describe("script loading of vehicles", function()
    local origGs, spawner, unit, nearby

    local function aboard()
        local types = {}
        for _, v in ipairs(spawner:findLoadedVehicles(unit)) do types[#types + 1] = v.vehicleType end
        table.sort(types)
        return types
    end

    before_each(function()
        origGs = ctld.gs
        ctld.gs = function(key)
            if key == "capabilitiesByType" then
                return { Big = { canTransportWholeVehicle = true, maxWholeVehiclesOnboard = 2,
                    loadableVehiclesBLUE = { "A", "B", "C" } } }
            end
            return origGs(key)
        end
        CTLDVehicleSpawner._instance = nil
        spawner = CTLDVehicleSpawner.getInstance()
        spawner._updateVehicleCargo = function() end
        spawner.refreshVehicleMenuSectionsForUnit = function() end
        nearby = {}
        spawner.findLoadableVehicles = function() return nearby end
        unit = { getName = function() return "big1" end, getTypeName = function() return "Big" end,
            getCoalition = function() return 2 end, getCountry = function() return 2 end,
            getPoint = function() return { x = 0, y = 0, z = 0 } end }
    end)

    after_each(function()
        ctld.gs = origGs
        CTLDVehicleSpawner._instance = nil
    end)

    local function yes() return true end

    it("without a list loads the first types up to the capacity", function()
        assert.equals(2, spawner:loadForScript(unit, nil, yes, true))
        assert.same({ "A", "B" }, aboard())
    end)

    it("without a list takes what stands nearby first, whatever its type, then creates the rest", function()
        local point = { getPoint = function() return { x = 5, y = 0, z = 0 } end }
        nearby = { { vehicleType = "C", unit = point } }
        spawner.loadVehicle = function(self, veh)
            nearby = {}
            self:_createAboard(unit, veh.vehicleType)
        end
        assert.equals(2, spawner:loadForScript(unit, nil, yes, true))
        assert.same({ "A", "C" }, aboard())
    end)

    describe("loadTransport and the pickup zone", function()
        local tm, origByName, origZone, zm, zone, consumed, inAir

        before_each(function()
            origByName = Unit.getByName
            unit.isExist = function() return true end
            Unit.getByName = function() return unit end
            CTLDTroopManager._instance = nil
            tm = CTLDTroopManager.getInstance()
            tm._templates = {}
            inAir, consumed = false, 0
            tm._isInAir = function() return inAir end
            tm._findNearestDropped = function() return nil end
            zm = CTLDZoneManager.getInstance()
            origZone = zm.getTroopZoneForUnit
            zone = { active = true, coalition = 0, countsGroups = true, pickMaxStock = 5, pickCurrentStock = 5,
                hasPickup = function() return true end,
                consumeStock = function(_, n) consumed = consumed + n return true end }
            zm.getTroopZoneForUnit = function() return zone end
        end)

        after_each(function()
            Unit.getByName, zm.getTroopZoneForUnit = origByName, origZone
            CTLDTroopManager._instance = nil
        end)

        it("pays one stock of a zone counting groups for the whole load", function()
            assert.is_true(tm:loadTransport("big1"))
            assert.same({ "A", "B" }, aboard())
            assert.equals(1, consumed)
        end)

        it("only asks a zone counting soldiers to have stock left", function()
            zone.countsGroups, zone.pickCurrentStock = false, 0
            assert.is_false(tm:loadTransport("big1"))
            zone.pickCurrentStock = 1
            assert.is_true(tm:loadTransport("big1"))
            assert.equals(0, consumed)
        end)

        it("creates nothing from an enemy or inactive zone, nor in flight", function()
            zone.coalition = 1
            assert.is_false(tm:loadTransport("big1"))
            zone.coalition, zone.active = 0, false
            assert.is_false(tm:loadTransport("big1"))
            zone.active, inAir = true, true
            assert.is_false(tm:loadTransport("big1"))
            assert.same({}, aboard())
        end)
    end)

    it("ctld.loadTransport passes the vehicle types on", function()
        local tm = CTLDTroopManager.getInstance()
        local orig, got = tm.loadTransport, nil
        tm.loadTransport = function(_, _, types) got = types end
        ctld.loadTransport("big1", { "A" })
        tm.loadTransport = orig
        assert.same({ "A" }, got)
    end)

    it("skips a type the aircraft does not carry and what exceeds its capacity", function()
        assert.equals(2, spawner:loadForScript(unit, { "Z", "C", "C", "A" }, yes, true))
        assert.same({ "C", "C" }, aboard())
    end)

    it("takes the vehicle standing nearby before creating one", function()
        local taken
        nearby = { { vehicleType = "B", unit = { getPoint = function() return { x = 5, y = 0, z = 0 } end } } }
        spawner.loadVehicle = function(_, veh) taken = veh end
        local asked = 0
        spawner:loadForScript(unit, { "B" }, function() asked = asked + 1 return true end, true)
        assert.equals(nearby[1], taken)
        assert.equals(0, asked)
    end)

    it("creates nothing without a pickup zone, asking once", function()
        local asked = 0
        assert.equals(0, spawner:loadForScript(unit, { "A", "B" }, function() asked = asked + 1 return false end, true))
        assert.equals(1, asked)
        assert.same({}, aboard())
    end)

    it("ctld.addCallback only says in the log that the callback will never be called", function()
        local orig, said = ctld.logWarning, nil
        ctld.logWarning = function(msg) said = msg end
        assert.has_no.errors(function() ctld.addCallback(function() end) end)
        ctld.logWarning = orig
        assert.is_truthy(said:find("never be called", 1, true))
    end)

    it("preLoadTransport with a list or with troops = false puts vehicles aboard", function()
        local orig = Unit.getByName
        Unit.getByName = function() unit.isExist = function() return true end return unit end
        local tm = CTLDTroopManager.getInstance()
        assert.is_true(tm:preLoadTransport("big1", { "C" }))
        assert.is_true(tm:preLoadTransport("big1", 10, false))
        Unit.getByName = orig
        assert.same({ "A", "C" }, aboard())
    end)
end)

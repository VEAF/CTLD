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

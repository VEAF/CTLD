---@diagnostic disable
-- tests/ci/functional/vehicle_group_spec.lua
-- VEAF/CTLD#457: a vehicle taken from a group of several must not replace that group when it is re-created.

describe("a vehicle loaded from a multi-vehicle group (#457)", function()
    local vs, vehicle, others, restores

    local function swap(tbl, key, value)
        local orig = tbl[key]
        tbl[key] = value
        restores[#restores + 1] = function() tbl[key] = orig end
    end

    local function unit(name)
        return {
            getName = function() return name end,
            isExist = function() return true end,
            getPoint = function() return { x = 0, y = 0, z = 0 } end,
            destroy = function() end,
        }
    end

    local transport = {
        getName = function() return "truck" end,
        getTypeName = function() return "UH-1H" end,
        getPoint = function() return { x = 0, y = 0, z = 0 } end,
        getCoalition = function() return coalition.side.BLUE end,
        getPosition = function() return { x = { x = 1, y = 0, z = 0 }, p = { x = 0, y = 0, z = 0 } } end,
        getDesc = function() return { box = { min = { x = -5, y = 0, z = -5 }, max = { x = 5, y = 2, z = 5 } } } end,
    }

    before_each(function()
        restores = {}
        CTLDVehicleSpawner._instance = nil
        vs = CTLDVehicleSpawner.getInstance()
        local carried = unit("convoy_b")
        others = { unit("convoy_a"), carried }
        carried.getGroup = function() return { getUnits = function() return others end } end
        vehicle = CTLDVehicle:new({ id = "v457", vehicleType = "Hummer", unit = carried,
            spawnData = { groupName = "convoy", unitName = "convoy_b", vehicleType = "Hummer",
                          countryId = 2, coalitionId = coalition.side.BLUE } })
        vs._vehicles.v457 = vehicle
        swap(vs, "_updateVehicleCargo", function() end)
        swap(vs, "findLoadedVehicles", function() return {} end)
    end)

    after_each(function()
        for i = #restores, 1, -1 do restores[i]() end
        CTLDVehicleSpawner._instance = nil
    end)

    it("gets a group name of its own and keeps its unit name", function()
        vs:loadVehicle(vehicle, transport, nil, "menu_ctld")
        assert.are_not.equal("convoy", vehicle.spawnData.groupName)
        assert.equals("convoy_b", vehicle.spawnData.unitName)
    end)

    it("leaves the JTAC of the group alone", function()
        local asked = {}
        swap(CTLDJTACManager.getInstance(), "setJTACInTransit", function(_, name) asked[#asked + 1] = name end)
        vs:loadVehicle(vehicle, transport, nil, "menu_ctld")
        assert.are_not.equal("convoy", asked[1])
    end)

    it("keeps the group name of a vehicle that is alone in its group", function()
        others[1] = others[2]
        others[2] = nil
        vs:loadVehicle(vehicle, transport, nil, "menu_ctld")
        assert.equals("convoy", vehicle.spawnData.groupName)
    end)

    it("is recovered by its unit name after a native carry, not as the first unit of the group", function()
        local carried = vehicle.unit
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        swap(Unit, "getByName", function(n) if n == "convoy_b" then return carried end end)
        swap(Group, "getByName", function() return { getUnit = function() return others[1] end } end)
        swap(CTLDTroopManager.getInstance(), "_orderDropped", function() end)
        vs:unloadVehicle(vehicle, transport, nil, "dcs_native")
        assert.equals(carried, vehicle.unit)
    end)
end)

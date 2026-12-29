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
            getPosition = function() return { x = { x = 1, y = 0, z = 0 }, p = { x = 0, y = 0, z = 0 } } end,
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
        swap(Group, "getByName", function(name)
            if name == "convoy" then return { getUnits = function() return others end,
                                              getUnit = function() return others[1] end } end
        end)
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
        swap(vs, "_respawnVehicle", function() return true, carried end)
        swap(CTLDTroopManager.getInstance(), "_orderDropped", function() end)
        vs:unloadVehicle(vehicle, transport, nil, "dcs_native")
        assert.equals(carried, vehicle.unit)
    end)

    it("keeps its group, and that group's JTAC is suspended, on a native carry", function()
        local asked = {}
        swap(CTLDJTACManager.getInstance(), "setJTACInTransit", function(_, name) asked[#asked + 1] = name end)
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        assert.equals("convoy", vehicle.spawnData.groupName)
        assert.equals(0, #asked)   -- convoy_a stays on the ground: the JTAC goes on working
        assert.is_true(vs:isNativelyCarried("convoy_b"))
    end)

    it("does not send the group marching when released from a native carry", function()
        local carried, ordered = vehicle.unit, 0
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        swap(Unit, "getByName", function(n) if n == "convoy_b" then return carried end end)
        swap(CTLDTroopManager.getInstance(), "_orderDropped", function() ordered = ordered + 1 end)
        vs:unloadVehicle(vehicle, transport, nil, "dcs_native")
        assert.equals(0, ordered)
    end)

    it("leaves its group when its aircraft is abandoned after a native carry", function()
        local resumed, madeUnder = {}, nil
        swap(CTLDJTACManager.getInstance(), "resumeJTAC", function(_, name) resumed[#resumed + 1] = name end)
        swap(ctld.carrier, "keeps", function() return true end)
        swap(ctld.carrier, "positions", function() return { { x = 0, y = 0, z = 0 } } end)
        swap(vs, "_respawnVehicle", function(_, veh) madeUnder = veh.spawnData.groupName return true end)
        swap(vs, "refreshVehicleMenuSectionsForUnit", function() end)
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        vehicle.carrierSnapshot = { ref = { x = 0, y = 0 }, distance = 0, heading = 0 }
        vs:_abandonVehicle("v457", vehicle)
        assert.are_not.equal("convoy", madeUnder)
        assert.equals(0, #resumed)   -- it had left the JTAC, which went on with convoy_a
    end)

    it("leaves the JTAC of the group alone when it is lost with its aircraft after a native carry", function()
        local resumed = {}
        swap(CTLDJTACManager.getInstance(), "resumeJTAC", function(_, name) resumed[#resumed + 1] = name end)
        swap(ctld.carrier, "keeps", function() return false end)
        swap(vs, "refreshVehicleMenuSectionsForUnit", function() end)
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        vs:_abandonVehicle("v457", vehicle)
        assert.is_nil(vs._vehicles.v457)
        assert.equals(0, #resumed)
    end)

    describe("the JTAC of a group of several", function()
        local jm, removed, resumed

        before_each(function()
            jm = CTLDJTACManager.getInstance()
            removed, resumed = {}, {}
            swap(jm, "jtacs", { convoy = { state = CTLDJTAC.STATE.IDLE } })
            swap(jm, "killJTAC", function(_, name) removed[#removed + 1] = name end)
            swap(jm, "resumeJTAC", function(_, name) resumed[#resumed + 1] = name end)
        end)

        it("stays when one vehicle is lost", function()
            vs:_loseJTAC(vehicle)
            assert.equals(0, #removed)
            assert.equals(0, #resumed)
        end)

        it("goes back to work when the lost vehicle had it in transit", function()
            jm.jtacs.convoy.state = CTLDJTAC.STATE.IN_TRANSIT
            vs:_loseJTAC(vehicle)
            assert.equals("convoy", resumed[1])
        end)

        it("is announced lost with the last vehicle", function()
            others[1] = others[2]
            others[2] = nil
            vs:_loseJTAC(vehicle)
            assert.equals("convoy", removed[1])
        end)
    end)

    it("suspends the JTAC when a native carry leaves no vehicle of the group on the ground", function()
        local asked = {}
        swap(CTLDJTACManager.getInstance(), "setJTACInTransit", function(_, name) asked[#asked + 1] = name end)
        others[1] = others[2]
        others[2] = nil
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        assert.equals("convoy", asked[1])
    end)

    for case, left in pairs({ ["keeps the JTAC of a group that keeps a vehicle"] = true,
                              ["removes the JTAC with the last vehicle"] = false }) do
        it("packing " .. case, function()
            local removed, packed = 0, unit("convoy_b")
            packed.getCoalition = function() return coalition.side.BLUE end
            packed.getTypeName = function() return "Hummer" end
            packed.getGroup = function()
                return { getName = function() return "convoy" end,
                         getUnits = function() return left and { unit("convoy_a"), packed } or { packed } end }
            end
            swap(Unit, "getByName", function(n)
                if n == "convoy_b" then return packed end
                if n == "truck" then
                    return { isExist = function() return true end,
                             getCoalition = function() return coalition.side.BLUE end }
                end
            end)
            local crates = CTLDCrateManager.getInstance()
            swap(crates, "findDescriptorByUnitType", function() return { desc = "Hummer", cratesRequired = 1 } end)
            swap(crates, "spawnCratesAllOrNothing", function() return { {} }, 1 end)
            swap(CTLDJTACManager.getInstance(), "deregisterJTAC", function() removed = removed + 1 end)
            swap(ctld.scheduler, "schedule", function() end)
            vs:packVehicle("truck", "convoy_b", { groupId = 1, unitName = "truck" })
            assert.equals(left and 0 or 1, removed)
        end)
    end

    it("observes from the first live vehicle that is not in a hold", function()
        local group = { getUnits = function() return { unit("convoy_b"), unit("convoy_a") } end }
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        local jm = CTLDJTACManager.getInstance()
        assert.equals("convoy_a", jm:_groupObserver(group):getName())
        local seen, carried = jm:_groupObserver({ getUnits = function() return { unit("convoy_b") } end })
        assert.is_nil(seen)
        assert.is_false(carried)   -- it left the role to convoy_a: nothing to wait for
        vehicle.leavesGroup = nil
        local _, held = jm:_groupObserver({ getUnits = function() return { unit("convoy_b") } end })
        assert.is_true(held)
    end)

    it("destroys a natively carried vehicle that is lost, as one held by CTLD is", function()
        local destroyed = 0
        vehicle.unit.destroy = function() destroyed = destroyed + 1 end
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        vs:_dropLostVehicle("v457", vehicle, { x = 0, y = 0, z = 0 })
        assert.equals(1, destroyed)
        assert.is_nil(vs._vehicles.v457)
    end)

    it("leaves its group when released, if another vehicle stayed on the ground", function()
        local carried, destroyed, madeUnder = vehicle.unit, 0, nil
        carried.destroy = function() destroyed = destroyed + 1 end
        swap(vs, "_respawnVehicle", function(_, veh) madeUnder = veh.spawnData.groupName return true, carried end)
        swap(Unit, "getByName", function(n) if n == "convoy_b" then return carried end end)
        swap(CTLDTroopManager.getInstance(), "_orderDropped", function() end)
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        assert.is_true(vs:hasLeftGroup("convoy_b"))
        vs:unloadVehicle(vehicle, transport, nil, "dcs_native")
        assert.equals(1, destroyed)
        assert.are_not.equal("convoy", madeUnder)
        assert.is_false(vs:hasLeftGroup("convoy_b"))
    end)

    it("announces the JTAC lost with its last holder, though a vehicle that left is still in a hold", function()
        local jm, removed = CTLDJTACManager.getInstance(), {}
        swap(jm, "jtacs", { convoy = { state = CTLDJTAC.STATE.IDLE } })
        swap(jm, "killJTAC", function(_, name) removed[#removed + 1] = name end)
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        vs:_loseJTAC({ spawnData = { groupName = "convoy", unitName = "convoy_a" } })
        assert.equals("convoy", removed[1])
    end)

    it("takes the JTAC with it when the others are already in a hold, whatever it is loaded by", function()
        local jm, moved = CTLDJTACManager.getInstance(), {}
        swap(jm, "moveJTAC", function(_, from, to) moved[#moved + 1] = { from, to } end)
        swap(vs, "hasLeftGroup", function(_, name) return name == "convoy_a" end)
        vs:loadVehicle(vehicle, transport, nil, "menu_ctld")
        assert.equals("convoy", moved[1][1])
        assert.equals(vehicle.spawnData.groupName, moved[1][2])
    end)

    it("is lost like any vehicle when it cannot be re-created out of its group", function()
        local carried = vehicle.unit
        swap(vs, "_respawnVehicle", function() return false end)
        swap(Unit, "getByName", function(n) if n == "convoy_b" then return carried end end)
        vs:loadVehicle(vehicle, transport, nil, "dcs_native")
        vs:unloadVehicle(vehicle, transport, nil, "dcs_native")
        assert.is_nil(vs._vehicles.v457)
    end)

    it("moves a JTAC to another group name with its settings", function()
        local jm = CTLDJTACManager.getInstance()
        local jtac = { groupName = "convoy", laserCode = 1511, state = CTLDJTAC.STATE.IN_TRANSIT }
        swap(jm, "jtacs", { convoy = jtac })
        swap(ctld.scheduler, "schedule", function() end)
        swap(CTLDPlayerManager.getInstance(), "refreshAll", function() end)
        jm:moveJTAC("convoy", "CTLD_VEH_9")
        assert.is_nil(jm.jtacs.convoy)
        assert.equals(jtac, jm.jtacs.CTLD_VEH_9)
        assert.equals("CTLD_VEH_9", jtac.groupName)
    end)
end)

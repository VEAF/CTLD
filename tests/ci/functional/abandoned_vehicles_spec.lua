---@diagnostic disable
-- tests/ci/functional/abandoned_vehicles_spec.lua
-- FEAT-ABANDONED-CARGO ticket 02 -- the vehicles of an abandoned aircraft (GitHub #390): destroyed, or put
-- down where the aircraft was when it was on the ground and keepCargoOnGroundAbandon is on.
-- ============================================================

describe("abandoned aircraft: vehicles", function()

    local vs, jm, aircraft, exists, airborne, keep, unitAlive, added, dead, unloaded, resumed, deregistered
    local orig = {}

    local function makeAircraft()
        local unit = { id_ = 1 }
        unit.getName     = function() return "av_player" end
        unit.getTypeName = function() return "C-130J-30" end
        unit.isExist     = function() return exists end
        unit.getPoint    = function() return { x = 1000, y = 0, z = 2000 } end
        unit.getPosition = function()
            return { p = unit.getPoint(), x = { x = 1, y = 0, z = 0 }, y = { x = 0, y = 1, z = 0 },
                     z = { x = 0, y = 0, z = 1 } }
        end
        unit.getDesc     = function() return { box = { min = { x = -15, y = 0, z = -20 }, max = { x = 15, y = 10, z = 20 } } } end
        unit.getCoalition = function() return coalition.side.BLUE end
        return unit
    end

    -- A vehicle aboard `aircraft`; loaded by DCS it keeps a live unit, which DCS moves to the map origin.
    local function loadedVehicle(method)
        local veh = CTLDVehicle:new({
            id = "veh_a", vehicleType = "M1045 HMMWV TOW",
            spawnData = { groupName = "AV_grp", unitName = "AV_grp-1", vehicleType = "M1045 HMMWV TOW",
                          countryId = 2, coalitionId = coalition.side.BLUE },
        })
        veh.state, veh.loadMethod, veh.loadTransportName = CTLDVehicle.STATE.LOADED, method, "av_player"
        veh.loadTransport = aircraft
        if method == "dcs_native" then
            unitAlive = true
            veh.unit = {
                getName  = function() return "AV_grp-1" end,
                isExist  = function() return unitAlive end,
                getPoint = function() return { x = 0, y = -90, z = 0 } end,
                destroy  = function() unitAlive = false end,
            }
        end
        vs._vehicles[veh.id] = veh
        return veh
    end

    before_each(function()
        exists, airborne, keep, unitAlive = true, false, false, false
        added, dead, unloaded, resumed, deregistered = {}, {}, {}, {}, {}
        CTLDVehicleSpawner._instance = nil
        EventDispatcher._instance = nil
        vs = CTLDVehicleSpawner.getInstance()
        vs._vehicles, vs._unitToVehicle = {}, {}
        ctld.carrier.reset()
        aircraft = makeAircraft()
        jm = CTLDJTACManager.getInstance()
        orig.jtacs, orig.resume, orig.deregister = jm.jtacs, jm.resumeJTAC, jm.deregisterJTAC
        orig.kill = jm.killJTAC
        jm.jtacs = { AV_grp = {} }
        jm.resumeJTAC = function(_, g) resumed[#resumed + 1] = g end
        jm.deregisterJTAC = function(_, g) deregistered[#deregistered + 1] = g end
        jm.killJTAC = function(_, g) deregistered[#deregistered + 1] = g end
        orig.getByName = Unit.getByName
        Unit.getByName = function(n) if n == "av_player" and exists then return aircraft end end
        orig.gs = ctld.gs
        ctld.gs = function(k)
            if k == "keepCargoOnGroundAbandon" then return keep end
            return orig.gs(k)
        end
        orig.inAir, ctld.utils.inAir = ctld.utils.inAir, function() return airborne end
        orig.dynAdd = ctld.utils.dynAdd
        ctld.utils.dynAdd = function(_, data) added[#added + 1] = data; return { name = data.name } end
        orig.group = Group.getByName
        Group.getByName = function(n)
            if #added == 0 or n ~= "AV_grp" then return nil end
            return { getUnit = function()
                return { getName = function() return "AV_grp-1" end, isExist = function() return true end }
            end }
        end
        local ed = EventDispatcher.getInstance()
        ed:subscribe("OnVehicleDead", function(p) dead[#dead + 1] = p end)
        ed:subscribe("OnVehicleUnloaded", function(p) unloaded[#unloaded + 1] = p end)
    end)

    after_each(function()
        jm.jtacs, jm.resumeJTAC, jm.deregisterJTAC = orig.jtacs, orig.resume, orig.deregister
        jm.killJTAC = orig.kill
        Unit.getByName, Group.getByName = orig.getByName, orig.group
        ctld.gs, ctld.utils.inAir, ctld.utils.dynAdd = orig.gs, orig.inAir, orig.dynAdd
    end)

    local function abandon()
        vs:_checkNativeLoading()
        exists = false
        vs:_checkNativeLoading()
        vs:_checkNativeLoading()
    end

    for _, method in ipairs({ "menu_ctld", "dcs_native" }) do
        describe("vehicle loaded by " .. method, function()
            for _, case in ipairs({
                { "left in flight, option on", inAir = true, keep = true },
                { "left on the ground, option off", inAir = false, keep = false },
            }) do
                it(case[1] .. ": destroyed, death event once, JTAC released", function()
                    airborne, keep = case.inAir, case.keep
                    loadedVehicle(method)
                    abandon()
                    assert.is_nil(vs._vehicles.veh_a)
                    assert.is_false(unitAlive)
                    assert.equals(0, #added)
                    assert.equals(1, #dead)
                    assert.same({ "AV_grp" }, deregistered)
                end)
            end

            it("left on the ground, option on: one vehicle where the aircraft was, loadable, JTAC working", function()
                keep = true
                local ordered = 0
                local tm = CTLDTroopManager.getInstance()
                tm._orderDropped = function() ordered = ordered + 1 end
                local veh = loadedVehicle(method)
                abandon()
                assert.equals(1, #added)
                local u = added[1].units[1]
                local dist = math.sqrt((u.x - 1000) ^ 2 + (u.y - 2000) ^ 2)
                assert.is_true(dist > 10 and dist < 80, "at " .. dist .. " m of the aircraft")
                assert.equals(CTLDVehicle.STATE.WAITING, veh.state)
                assert.is_nil(veh.loadTransportName)
                assert.equals("veh_a", vs._unitToVehicle["AV_grp-1"])
                assert.is_false(unitAlive)
                assert.equals(0, #dead)
                assert.equals("abandoned", unloaded[1].method)
                tm._orderDropped = nil
                assert.equals(0, ordered, "it stays where it is put")
                assert.same({ "AV_grp" }, resumed)
            end)
        end)
    end

    it("kept vehicles do not stand where kept crates were put from the same aircraft", function()
        keep = true
        local snap = ctld.carrier.snapshot(aircraft)
        local crate = ctld.carrier.positions(snap, { 2 })[1]
        local vehicle = ctld.carrier.positions(snap, { 8 })[1]
        assert.is_true(math.sqrt((crate.x - vehicle.x) ^ 2 + (crate.z - vehicle.z) ^ 2) >= 5)
    end)

    it("an aircraft that still exists keeps its vehicle", function()
        local veh = loadedVehicle("menu_ctld")
        vs:_checkNativeLoading()
        vs:_checkNativeLoading()
        assert.equals(CTLDVehicle.STATE.LOADED, veh.state)
    end)

    it("put down as far from the aircraft as the troops are, its own half length added (UH-1H)", function()
        keep = true
        aircraft.getTypeName = function() return "UH-1H" end
        local safe = ctld.utils.getSecureDistanceFromUnit("av_player") or 10
        loadedVehicle("menu_ctld")
        abandon()
        local u = added[1].units[1]
        assert.is_true(math.sqrt((u.x - 1000) ^ 2 + (u.y - 2000) ^ 2) >= safe + 4)
    end)

    it("the player now in that slot gets the vehicle menu rebuilt", function()
        local refreshed = {}
        vs.refreshVehicleMenuSectionsForUnit = function(_, n) refreshed[#refreshed + 1] = n end
        loadedVehicle("menu_ctld")
        abandon()
        assert.same({ "av_player" }, refreshed)
    end)
end)

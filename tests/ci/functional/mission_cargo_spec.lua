---@diagnostic disable
-- VEAF/CTLD#454: cargo placed in the Mission Editor is counted by ctld.cratesInZone, as in v1.

describe("#454 mission cargo counted in a zone", function()
    local origZone, origStatic, origSchedule, origFlag, origMission, mgr, flag, cargo

    before_each(function()
        CTLDCrateManager._instance = nil
        origZone, origStatic = trigger.misc.getZone, StaticObject.getByName
        origSchedule, origFlag = ctld.scheduler.schedule, trigger.action.setUserFlag
        ctld.scheduler.schedule = function() end
        trigger.misc.getZone = function() return { point = { x = 0, y = 0, z = 0 }, radius = 100 } end
        trigger.action.setUserFlag = function(_, v) flag = v end
        cargo = { x = 10 }
        StaticObject.getByName = function(name)
            if name ~= "cr-454" or not cargo then return nil end
            return { isExist = function() return true end, getLife = function() return 1 end,
                getPoint = function() return { x = cargo.x, y = 0, z = 0 } end }
        end
        origMission = env.mission
        env.mission = { coalition = { blue = { country = { { static = { group = {
            { units = { { name = "cr-454", canCargo = true } } },
            { units = { { name = "decor", canCargo = false } } },
        } } } } } } }
        mgr = CTLDCrateManager.getInstance()
        mgr.crates = {}
        mgr:registerMMCrate({ getName = function() return "cr-454" end }, { typeName = "ammo_cargo" })
    end)

    after_each(function()
        trigger.misc.getZone, StaticObject.getByName = origZone, origStatic
        ctld.scheduler.schedule, trigger.action.setUserFlag = origSchedule, origFlag
        env.mission = origMission
        CTLDCrateManager._instance = nil
    end)

    it("counts it while it lies in the zone", function()
        mgr:startCrateCountWatcher("z", 5)
        assert.equals(1, flag)
        cargo.x = 500
        mgr:startCrateCountWatcher("z", 5)
        assert.equals(0, flag)
    end)

    it("does not count it once destroyed", function()
        cargo = nil
        mgr:startCrateCountWatcher("z", 5)
        assert.equals(0, flag)
    end)

    it("ignores cargo the mission maker did not tick: FARP decor, scripted statics", function()
        mgr._missionCargo = nil
        mgr:registerMMCrate({ getName = function() return "decor" end }, { typeName = "ammo_cargo" })
        mgr:registerMMCrate({ getName = function() return "ammo_box_cargo-1" end }, { typeName = "ammo_cargo" })
        assert.is_nil(mgr._missionCargo)
    end)

    it("does not make a CTLD crate of it", function()
        assert.is_nil(mgr:getCrateByName("cr-454"))
    end)
end)

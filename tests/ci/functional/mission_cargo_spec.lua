---@diagnostic disable
-- VEAF/CTLD#454: cargo placed in the Mission Editor is counted by ctld.cratesInZone, as in v1.

describe("#454 mission cargo counted in a zone", function()
    local origZone, origStatic, origSchedule, origFlag, mgr, flag, cargo

    before_each(function()
        _cmInstance = nil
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
        mgr = CTLDCrateManager.getInstance()
        mgr.crates = {}
        mgr:registerMMCrate({ getName = function() return "cr-454" end }, { typeName = "ammo_cargo" })
    end)

    after_each(function()
        trigger.misc.getZone, StaticObject.getByName = origZone, origStatic
        ctld.scheduler.schedule, trigger.action.setUserFlag = origSchedule, origFlag
        _cmInstance = nil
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

    it("does not make a CTLD crate of it", function()
        assert.is_nil(mgr:getCrateByName("cr-454"))
    end)
end)

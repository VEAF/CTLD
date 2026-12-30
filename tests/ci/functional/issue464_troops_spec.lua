---@diagnostic disable
-- Minor defects of issue #464: troops

describe("#464 troops", function()
    local tm, origGs, origByName, origGroup, messages, origOut

    local function unit(name, side)
        return {
            getName      = function() return name end,
            getCoalition = function() return side or coalition.side.BLUE end,
            getCountry   = function() return 2 end,
            getTypeName  = function() return "UH-1H" end,
            getGroup     = function() return { getID = function() return 1 end } end,
            isExist      = function() return true end,
        }
    end

    before_each(function()
        CTLDTroopManager._instance = nil
        CTLDZoneManager._instance = nil
        origGs, origByName, origGroup, origOut = ctld.gs, Unit.getByName, Group.getByName, trigger.action.outTextForGroup
        ctld.gs = function(k)
            if k == "nbLimitSpawnedTroops" then return { 10, 10 } end
            return origGs(k)
        end
        messages = {}
        trigger.action.outTextForGroup = function(_, text) messages[#messages + 1] = text end
        tm = CTLDTroopManager.getInstance()
    end)

    after_each(function()
        ctld.gs, Unit.getByName, Group.getByName, trigger.action.outTextForGroup = origGs, origByName, origGroup, origOut
        CTLDTroopManager._instance = nil
        CTLDJTACManager._instance = nil
    end)

    it("counts the troops aboard the side's transports in the coalition limit", function()
        tm._inTransit["other"] = { { coalitionId = coalition.side.BLUE, unitTotal = 8, weight = 800 } }
        local zone = { coalition = 0, active = true, isInZone = function() return true end,
            hasPickup = function() return false end }
        local ok = tm:embarkFromTroopZone((function() local u = unit("me"); u.getPoint = function() return {x=0,y=0,z=0} end; return u end)(), zone, { name = "eight", total = 8, inf = 8 })
        assert.is_false(ok)
        assert.equals(ctld.tr("Infantry coalition limit reached, cannot load more troops."), messages[#messages])
    end)

    it("keeps civ and declared roles in a custom group", function()
        assert.is_true(tm:createLoadableGroup({ name = "crowd", composition = { civ = 4, guide = 2 },
            componentTypes = { guide = { [1] = "Soldier M4", [2] = "Soldier M4" } } }))
        assert.equals(6, tm:_findTemplate("crowd").total)
        assert.is_true(tm:editLoadableGroup("crowd", { composition = { civ = 3 } }))
        assert.equals(3, tm:_findTemplate("crowd").total)
    end)

    it("loadTransport skips a disabled or other-side template", function()
        tm._templates = { { name = "off", disabled = true }, { name = "red", side = coalition.side.RED },
            { name = "ok" } }
        local zm = CTLDZoneManager.getInstance()
        local u = unit("me")
        u.getPoint = function() return { x = 0, y = 0, z = 0 } end
        Unit.getByName = function() return u end
        tm._isInAir = function() return false end
        zm.getTroopZoneForUnit = function()
            return { active = true, coalition = 0, hasPickup = function() return true end }
        end
        local loaded
        tm.embarkFromTroopZone = function(_, _, _, tmpl) loaded = tmpl.name; return true end
        assert.is_true(tm:loadTransport("me"))
        assert.equals("ok", loaded)
    end)

    it("disembarks into an extract zone that has no flag", function()
        local u = unit("me")
        u.getPoint = function() return { x = 0, y = 0, z = 0 } end
        u.getVelocity = function() return { x = 0, y = 0, z = 0 } end
        u.getPosition = function() return { p = { x = 0, y = 0, z = 0 }, x = { x = 1, y = 0, z = 0 } } end
        CTLDZoneManager.getInstance().isUnitInZone = function() return { zoneName = "EXZ_a_nil_0" } end
        local written = false
        local origFlag = trigger.action.setUserFlag
        trigger.action.setUserFlag = function() written = true end
        local deployed = false
        tm._inTransit["me"] = { { coalitionId = coalition.side.BLUE, unitTotal = 4, templateName = "t",
            weight = 0, deploy = function() deployed = true end } }
        local ok, err = pcall(tm.disembark, tm, u)
        trigger.action.setUserFlag = origFlag
        assert.is_true(ok, tostring(err))
        assert.is_true(deployed)
        assert.is_false(written)
    end)

    it("drops the retry of a JTAC stopped before its activation", function()
        CTLDJTACManager._instance = nil
        local jm = CTLDJTACManager.getInstance()
        local spawned, retry = false, nil
        jm.spawnJTAC = function() spawned = true end
        local active = false
        Group.getByName = function()
            return { getUnits = function() return { { isActive = function() return active end } } end }
        end
        local orig = ctld.scheduler.schedule
        ctld.scheduler.schedule = function(fn) retry = fn end
        jm:autoLase("late", 1688)
        jm:stopAutoLase("late")
        active = true
        retry()
        ctld.scheduler.schedule = orig
        assert.is_false(spawned)
    end)

    it("retries autoLase for a group not yet activated", function()
        CTLDJTACManager._instance = nil
        local jm = CTLDJTACManager.getInstance()
        local spawned, retry = false, nil
        jm.spawnJTAC = function() spawned = true end
        local active = false
        Group.getByName = function()
            return { getUnits = function() return { { isActive = function() return active end } } end }
        end
        local orig = ctld.scheduler.schedule
        ctld.scheduler.schedule = function(fn) retry = fn end
        jm:autoLase("late", 1688)
        assert.is_false(spawned)
        active = true
        retry()
        ctld.scheduler.schedule = orig
        assert.is_true(spawned)
    end)
end)

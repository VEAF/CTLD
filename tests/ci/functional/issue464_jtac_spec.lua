---@diagnostic disable
-- Minor defects of issue #464: JTAC, players, Fat Cow

describe("#464 JTAC and AI transports", function()
    local origLog

    before_each(function()
        CTLDJTACManager._instance = nil
        origLog = ctld.utils.log
    end)

    after_each(function()
        ctld.utils.log = origLog
        CTLDJTACManager._instance = nil
    end)

    it("turns standby off without registering the JTAC again", function()
        local jm = CTLDJTACManager.getInstance()
        local started = false
        jm.startLase = function() started = true end
        jm._rebuildJTACCommandBranch = function() end
        jm.jtacs["g"] = { standbyMode = true }
        jm:toggleStandby("g", 1)
        assert.is_false(jm.jtacs["g"].standbyMode)
        assert.is_false(started)
    end)

    it("announces the death of an infantry JTAC whose group DCS no longer lists", function()
        CTLDTroopManager._instance = nil
        local tm = CTLDTroopManager.getInstance()
        local jm = CTLDJTACManager.getInstance()
        local killed
        jm.killJTAC = function(_, name) killed = name end
        jm.jtacs["JTAC_x"] = { unitName = "JTAC_x" }
        tm:onUnitDead({ initiator = { getName = function() return "JTAC_x" end } })
        CTLDTroopManager._instance = nil
        assert.equals("JTAC_x", killed)
    end)

    it("logs an AI transport warning once until it leaves", function()
        local n = 0
        ctld.utils.log = function(level) if level == "WARN" then n = n + 1 end end
        local core = setmetatable({}, CTLDCoreManager)
        core:_warnOnce("u", "stock", "x")
        core:_warnOnce("u", "stock", "x")
        assert.equals(1, n)
        core:_forgetWarnings("u")
        core:_warnOnce("u", "stock", "x")
        assert.equals(2, n)
    end)
end)

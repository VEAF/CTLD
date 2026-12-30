---@diagnostic disable
-- Minor defects of issue #464: crates, vehicles, scenes

describe("#464 crates, vehicles, scenes", function()
    local origGs, origAddGroup, origSchedule

    before_each(function()
        origGs, origAddGroup, origSchedule = ctld.gs, coalition.addGroup, ctld.scheduler.schedule
        ctld.scheduler.schedule = function() end
        _smInstance = nil
        CTLDJTACManager._instance = nil
        _cmInstance = nil
    end)

    after_each(function()
        ctld.gs, coalition.addGroup, ctld.scheduler.schedule = origGs, origAddGroup, origSchedule
        CTLDJTACManager._instance = nil
        _cmInstance = nil
    end)

    it("turns smoke auto-resume off at the first toggle when the setting has it on", function()
        ctld.gs = function(k) if k == "smokeAutoResume" then return true end return origGs(k) end
        local sm = CTLDSmokeManager.getInstance()
        sm._players["p-464"] = nil
        assert.is_false(sm:toggle("p-464"))
    end)

    it("dynAdd reports a group DCS refused", function()
        coalition.addGroup = function() error("refused") end
        local result = ctld.utils.dynAdd("spec", { country = country.id.USA, category = Group.Category.GROUND,
            name = "refused-464", units = { { type = "Hummer", x = 0, y = 0 } } })
        assert.is_false(result)
    end)

    it("gives the JTAC slot back when the spawn is refused", function()
        coalition.addGroup = function() error("refused") end
        local jm = CTLDJTACManager.getInstance()
        local mgr = CTLDCrateManager.getInstance()
        local ok = mgr:_spawnUnpacked({ unit = "Hummer", isJTAC = true }, { x = 0, y = 0, z = 0 },
            coalition.side.BLUE, country.id.USA)
        assert.is_false(ok)
        assert.equals(0, jm._jtacSlotsUsed[coalition.side.BLUE] or 0)
    end)

    it("leaves a slung crate out of Parachute Crates", function()
        ctld.gs = function(k) if k == "parachuteMinAltitudeCrates" then return 0 end return origGs(k) end
        local mgr = CTLDCrateManager.getInstance()
        local parachuted = {}
        local function crate(name, slung)
            return { crateName = name, inTransitOnSlingload = slung,
                isLoadedByCTLD = function() return true end,
                startParachute = function() parachuted[#parachuted + 1] = name end }
        end
        mgr.crates = { slung = crate("slung", true), aboard = crate("aboard", false) }
        mgr.isCarriedBy = function() return true end
        local transport = { getPoint = function() return { x = 0, y = 500, z = 0 } end,
            getName = function() return "t" end, getVelocity = function() return { x = 0, y = 0, z = 0 } end,
            isExist = function() return true end }
        pcall(mgr.parachuteCrates, mgr, transport, { groupId = 1, unitName = "p" })
        assert.same({ "aboard" }, parachuted)
    end)
end)

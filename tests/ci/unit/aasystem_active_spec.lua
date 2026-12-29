---@diagnostic disable
-- tests/ci/unit/aasystem_active_spec.lua
-- FEAT-AA-SYSTEM-TEMPLATES ticket 12: an inactive AA system template is gone from the mission.

describe("inactive AA system templates (FEAT-AA-SYSTEM-TEMPLATES)", function()

    local M = CTLDCrateAssemblyManager
    local saved

    local function setActive(name, value)
        for _, t in ipairs(M.TEMPLATES) do
            if t.name == name then t.active = value end
        end
    end

    local function offered(weight)
        for _, cat in pairs(CTLDCrateManager.getInstance()._processedCrates or {}) do
            for _, e in ipairs(cat.singleCrates or {}) do
                if e.singleCrate and e.singleCrate.weight == weight then return true end
            end
        end
        return false
    end

    before_each(function()
        saved = {}
        for i, t in ipairs(M.TEMPLATES) do saved[i] = t.active end
    end)

    after_each(function()
        for i, t in ipairs(M.TEMPLATES) do t.active = saved[i] end
        CTLDCrateManager.getInstance():_processSpawnableCrates()
    end)

    it("the default templates are active", function()
        for _, t in ipairs(M.TEMPLATES) do assert.is_true(t.active, t.name) end
    end)

    it("the crates of an inactive template are not offered in Request Equipment", function()
        CTLDCrateManager.getInstance():_processSpawnableCrates()
        assert.is_true(offered(1004.21))
        setActive("KUB AA System", false)
        CTLDCrateManager.getInstance():_processSpawnableCrates()
        assert.is_false(offered(1004.21))
        assert.is_false(offered(1004.22))
        assert.is_true(offered(1004.31))
    end)

    it("neither are its repair crate and the crates of elements that need none", function()
        CTLDCrateManager.getInstance():_processSpawnableCrates()
        assert.is_true(offered(1004.04))
        assert.is_true(offered(1004.06))
        setActive("HAWK AA System", false)
        CTLDCrateManager.getInstance():_processSpawnableCrates()
        assert.is_false(offered(1004.04))  -- PCP
        assert.is_false(offered(1004.05))  -- CWAR
        assert.is_false(offered(1004.06))  -- repair
        assert.is_true(offered(1004.31))
    end)

    it("a unit type shared with an inactive template builds the active one", function()
        local hawk
        for _, t in ipairs(M.TEMPLATES) do
            if t.name == "HAWK AA System" then hawk = t end
        end
        local copy = {}
        for k, v in pairs(hawk) do copy[k] = v end
        copy.name = "HAWK AA System (copy)"
        M.TEMPLATES[#M.TEMPLATES + 1] = copy
        hawk.active = false
        local found = M.getInstance():getTemplateForUnit("Hawk pcp", nil, 1004.04)
        M.TEMPLATES[#M.TEMPLATES] = nil
        assert.equals("HAWK AA System (copy)", found.name)
    end)

    it("a crate of an inactive template does not unpack and the pilot is told", function()
        setActive("KUB AA System", false)
        local said
        local orig = trigger.action.outTextForGroup
        trigger.action.outTextForGroup = function(_, text) said = text end
        local heli = { getID = function() return 1 end, getCoalition = function() return coalition.side.BLUE end,
            getGroup = function() return { getID = function() return 7 end } end }
        local spyAssemble = spy.on(M.getInstance(), "_assemble")
        local handled = M.getInstance():tryUnpackOrRepair(heli,
            { descriptor = { unit = "Kub 2P25 ln", weight = 1004.21 } }, {}, 100)
        trigger.action.outTextForGroup = orig
        M.getInstance()._assemble:revert()
        assert.is_true(handled)
        assert.spy(spyAssemble).was_not_called()
        assert.is_truthy(said and said:find("KUB AA System", 1, true))
    end)

    it("an AI pickup zone never picks an inactive template from its stock", function()
        setActive("KUB AA System", false)
        local zone = setmetatable({ _aiVehicleStock = { isAll = false, init = {}, current = { ["KUB AA System"] = 3 } } },
            { __index = CTLDTroopZone })
        assert.is_nil(zone:aiPickVehicleEntry())
        setActive("KUB AA System", true)
        assert.equals("KUB AA System", zone:aiPickVehicleEntry().type)
    end)

    it("the AI delivery of an inactive template is refused", function()
        setActive("KUB AA System", false)
        assert.is_false(M.getInstance():spawnSystemAt("KUB AA System", { x = 0, y = 0, z = 0 }, 2, 2, 0))
    end)
end)

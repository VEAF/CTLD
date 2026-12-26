---@diagnostic disable
-- tests/ci/unit/crate_duplicate_weight_spec.lua
-- FEAT-AA-SYSTEM-TEMPLATES ticket 04: a crate weight used twice is logged at mission start.

describe("duplicate crate weights are logged at start (FEAT-AA-SYSTEM-TEMPLATES)", function()

    local origLog, origGs, lines

    before_each(function()
        lines = {}
        origLog, origGs = ctld.utils.log, ctld.gs
        ctld.utils.log = function(level, fmt, ...)
            lines[#lines + 1] = level .. " " .. string.format(fmt, ...)
        end
    end)

    after_each(function()
        ctld.utils.log, ctld.gs = origLog, origGs
        -- Leave the crate manager built from the real catalogue for the other specs.
        CTLDCrateManager.getInstance():_processSpawnableCrates()
    end)

    local function dupLines()
        local n = 0
        for _, l in ipairs(lines) do
            if l:find("crate weight", 1, true) and l:find("used by", 1, true) then n = n + 1 end
        end
        return n
    end

    it("logs nothing for the default catalogue", function()
        CTLDCrateManager.getInstance():_processSpawnableCrates()
        CTLDCrateAssemblyManager.buildTemplates(ctld.gs("aaSystemTemplates"))
        assert.equals(0, dupLines())
    end)

    it("logs one line naming both crates for a spawnable crate weight used twice", function()
        ctld.gs = function(k)
            if k == "spawnableCrates" then
                return {
                    Support  = { { unit = "Ural-375", desc = "Ural Ammo", weight = 1001.01 } },
                    Vehicles = { { unit = "M 818", desc = "Truck", weight = 1001.01 } },
                }
            end
            return origGs(k)
        end
        CTLDCrateManager.getInstance():_processSpawnableCrates()
        assert.equals(1, dupLines())
        local l = table.concat(lines, "\n")
        assert.is_truthy(l:find("Ural Ammo", 1, true))
        assert.is_truthy(l:find("Truck", 1, true))
    end)

    it("logs two templates naming the same crate weight", function()
        CTLDCrateAssemblyManager.buildTemplates({
            ["A AA System"] = { side = 2, elements = { { unit = "X", crateWeight = 1004.01, units = {} } } },
            ["B AA System"] = { side = 2, elements = { { unit = "Y", crateWeight = 1004.01, units = {} } } },
        })
        assert.equals(1, dupLines())
    end)
end)

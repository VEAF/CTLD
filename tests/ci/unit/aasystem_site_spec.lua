---@diagnostic disable
-- tests/ci/unit/aasystem_site_spec.lua
-- FEAT-AA-SYSTEM-TEMPLATES ticket 02: one site computation from (template, centre, main defence axis).
-- Unit positions are stored as angle, distance and heading relative to the main defence axis
-- (the polar convention of scene steps, ctld.utils.getRelativeCoords).

local function near(a, b) return math.abs(a - b) < 1e-6 end

local function template()
    return {
        name  = "Test AA System",
        parts = {
            { DCSTypename = "Radar", units = { { angle = 0,   distance = 50, heading = 0 } } },
            { DCSTypename = "Ln",    units = { { angle = 90,  distance = 40, heading = 0 },
                                               { angle = 180, distance = 30, heading = 180 } } },
        },
    }
end

describe("CTLDCrateAssemblyManager:computeSite", function()

    local centre = { x = 1000, y = 0, z = 2000 }

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
    end)

    it("places every unit of every part, in template order", function()
        local m = CTLDCrateAssemblyManager.getInstance()
        local _, types = m:computeSite(template(), centre, 0)
        assert.same({ "Radar", "Ln", "Ln" }, types)
    end)

    it("axis 0 (grid north): angle 0 is north of the centre and the heading is the axis", function()
        local m = CTLDCrateAssemblyManager.getInstance()
        local pos, _, hdg = m:computeSite(template(), centre, 0)
        assert.is_true(near(pos[1].x, 1050) and near(pos[1].z, 2000))
        assert.is_true(near(hdg[1], 0))
        -- angle 90 = to the right of the axis: east
        assert.is_true(near(pos[2].x, 1000) and near(pos[2].z, 2040))
    end)

    it("axis 90 (east) turns the whole site: the first unit faces east, east of the centre", function()
        local m = CTLDCrateAssemblyManager.getInstance()
        local pos, _, hdg = m:computeSite(template(), centre, math.rad(90))
        assert.is_true(near(pos[1].x, 1000) and near(pos[1].z, 2050))
        assert.is_true(near(hdg[1], math.rad(90)))
        -- angle 180 from axis 90 = west; heading 180 relative = 270
        assert.is_true(near(pos[3].x, 1000) and near(pos[3].z, 1970))
        assert.is_true(near(hdg[3], math.rad(270)))
    end)

    it("headings stay in [0, 2*pi)", function()
        local m = CTLDCrateAssemblyManager.getInstance()
        local _, _, hdg = m:computeSite(template(), centre, math.rad(350))
        for _, h in ipairs(hdg) do assert.is_true(h >= 0 and h < 2 * math.pi) end
    end)
end)

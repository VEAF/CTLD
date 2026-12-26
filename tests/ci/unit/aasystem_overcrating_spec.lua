---@diagnostic disable
-- tests/ci/unit/aasystem_overcrating_spec.lua
-- FEAT-AA-SYSTEM-TEMPLATES ticket 03: over-crating options per element, minimum spacing, clearance from the aircraft.

describe("CTLDCrateAssemblyManager over-crating (FEAT-AA-SYSTEM-TEMPLATES)", function()

    local M = CTLDCrateAssemblyManager

    local function template(opts, parts)
        local t = {
            name = "Test AA System", side = 2, parts = parts,
            overCrating = "reinforce", minSpacing = 10, depthStep = 30, clearance = 50,
        }
        for k, v in pairs(opts or {}) do t[k] = v end
        return t
    end

    local function ring(n, from, step, dist, outward)
        local u = {}
        for i = 1, n do
            local a = from + step * (i - 1)
            u[i] = { angle = a, distance = dist or 50, heading = outward and a or 0 }
        end
        return u
    end

    local function xz(u)
        local a = math.rad(u.angle)
        return u.distance * math.cos(a), u.distance * math.sin(a)
    end

    local function minSpacing(units)
        local m
        for i = 1, #units do
            for j = i + 1, #units do
                if units[i].extra or units[j].extra then
                local x1, z1 = xz(units[i])
                local x2, z2 = xz(units[j])
                local d = math.sqrt((x1 - x2) ^ 2 + (z1 - z2) ^ 2)
                if not m or d < m then m = d end
                end
            end
        end
        return m
    end

    local function near(a, b) return math.abs(a - b) < 1e-6 end

    it("one set keeps its drawing even closer than the minimum spacing", function()
        local t = template({ minSpacing = 30 }, { { DCSTypename = "L", units = ring(3, 0, 10, 50, true) } })
        local out = M.layout(t, { L = 1 })
        assert.equals(50, out[1].distance)
    end)

    it("one set lays out the drawn units only", function()
        local t = template(nil, { { DCSTypename = "R", units = ring(2, 0, 90, 50, true) } })
        assert.equals(2, #M.layout(t, nil))
        assert.equals(2, #M.layout(t, { R = 1 }))
    end)

    it("cover the opposite sector: 2 Patriot radar sets back to back", function()
        local t = template(nil, { { DCSTypename = "Patriot str", overCrating = "opposite",
                                    units = { { angle = 0, distance = 50, heading = 0 } } } })
        local out = M.layout(t, { ["Patriot str"] = 2 })
        assert.equals(2, #out)
        assert.is_true(near(out[2].angle, 180))
        assert.is_true(near(out[2].heading, 180))
    end)

    it("reinforce the sector: the CTLD 2 stacking, extra units between the drawn ones, same facing", function()
        local t = template(nil, { { DCSTypename = "L", units = ring(3, 0, 30, 50, false) } })
        local out = M.layout(t, { L = 2 })
        assert.equals(6, #out)
        local seen = {}
        for _, u in ipairs(out) do seen[#seen + 1] = u.angle; assert.equals(0, u.heading) end
        table.sort(seen)
        for i, a in ipairs({ 0, 15, 30, 45, 60, 75 }) do assert.is_true(near(seen[i], a)) end
    end)

    it("in depth: the extra set 30 m further out, same angle and facing", function()
        local t = template(nil, { { DCSTypename = "L", overCrating = "depth", units = ring(2, -10, 20, 50, false) } })
        local out = M.layout(t, { L = 2 })
        assert.equals(4, #out)
        assert.equals(80, out[3].distance)
        assert.equals(-10, out[3].angle)
        assert.equals(0, out[3].heading)
    end)

    it("the ring grows by itself: 16 Patriot launchers never closer than the minimum spacing", function()
        local t = template(nil,
            { { DCSTypename = "Patriot ln", units = ring(8, 0, 11.25, 50, true) } })
        local out = M.layout(t, { ["Patriot ln"] = 2 })
        assert.equals(16, #out)
        assert.is_true(minSpacing(out) >= 10 - 1e-6)
    end)

    it("reinforce never moves the drawn units, only the extra ones step outward", function()
        local t = template(nil, { { DCSTypename = "Patriot ln", units = ring(8, 0, 11.25, 50, true) } })
        local out = M.layout(t, { ["Patriot ln"] = 2 })
        for _, u in ipairs(out) do
            if not u.extra then assert.equals(50, u.distance) else assert.is_true(u.distance > 50) end
        end
    end)

    it("an extra unit keeps the minimum spacing from the units of the other elements too", function()
        -- Two elements drawn at the same bearing: the extra radar set lands on the command post unless it steps out.
        local t = template({}, {
            { DCSTypename = "R", units = { { angle = 0, distance = 22, heading = 0 }, { angle = 180, distance = 22, heading = 180 } } },
            { DCSTypename = "C", units = { { angle = 90, distance = 22, heading = 90 } } },
        })
        local out = M.layout(t, { R = 2, C = 1 })
        assert.is_true(minSpacing(out) >= 10 - 1e-6)
    end)

    it("opposite keeps the minimum spacing too", function()
        local t = template({ minSpacing = 30 },
            { { DCSTypename = "L", overCrating = "opposite", units = ring(4, 0, 10, 50, true) } })
        local out = M.layout(t, { L = 3 })
        assert.equals(12, #out)
        assert.is_true(minSpacing(out) >= 30 - 1e-6)
    end)

    it("in depth: a unit drawn off the ring gets its extra set behind it, never towards the centre", function()
        local t = template(nil, { { DCSTypename = "L", overCrating = "depth",
                                    units = { { angle = 45, distance = 120, heading = 45 } } } })
        local out = M.layout(t, { L = 2 })
        assert.equals(150, out[2].distance)
    end)

    it("an element option overrides the template default", function()
        local t = template({ overCrating = "opposite" }, {
            { DCSTypename = "A", units = { { angle = 0, distance = 50, heading = 0 } } },
            { DCSTypename = "B", overCrating = "depth", units = { { angle = 90, distance = 50, heading = 90 } } },
        })
        local out = M.layout(t, { A = 2, B = 2 })
        assert.is_true(near(out[2].angle, 180))
        assert.equals(80, out[4].distance)
    end)

    it("the centre stays at least 100 m ahead and every unit a clearance from the aircraft", function()
        local small = template(nil, { { DCSTypename = "L", units = ring(3, 0, 120, 50, true) } })
        assert.equals(100, M.centreDistance(small))
        local big = template({ minSpacing = 40, clearance = 50 },
            { { DCSTypename = "L", units = ring(8, 0, 11.25, 50, true) } })
        local sets = { L = 2 }
        local d = M.centreDistance(big, sets)
        for _, u in ipairs(M.layout(big, sets)) do
            -- aircraft at -d along the axis, centre at 0
            local x, z = xz(u)
            assert.is_true(math.sqrt((x + d) ^ 2 + z ^ 2) >= 50 - 1e-6)
        end
        assert.is_true(d > 100)
    end)

    it("the default templates read their over-crating fields from the catalogue", function()
        for _, t in ipairs(M.TEMPLATES) do
            assert.equals("reinforce", t.overCrating)
            assert.equals(10, t.minSpacing)
            assert.equals(30, t.depthStep)
            assert.equals(50, t.clearance)
        end
    end)
end)

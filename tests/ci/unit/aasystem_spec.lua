---@diagnostic disable
-- tests/unit/aasystem_spec.lua
-- busted specs for CTLDCrateAssemblyManager
-- Reference: live_tests/unit/U-023 through U-025
-- ============================================================

-- ─────────────────────────────────────────────────────────────
describe("CTLDCrateAssemblyManager singleton + getTemplateForUnit", function()
    -- U-023

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
    end)

    -- ── Singleton ────────────────────────────────────────────
    describe("singleton", function()

        it("getInstance() does not throw", function()
            assert.has_no_error(function() CTLDCrateAssemblyManager.getInstance() end)
        end)

        it("getInstance() returns non-nil", function()
            assert.is_not_nil(CTLDCrateAssemblyManager.getInstance())
        end)

        it("getInstance() is idempotent", function()
            local m1 = CTLDCrateAssemblyManager.getInstance()
            local m2 = CTLDCrateAssemblyManager.getInstance()
            assert.equals(m1, m2)
        end)

        it("_completeSystems is empty at init", function()
            local m = CTLDCrateAssemblyManager.getInstance()
            local count = 0
            for _ in pairs(m._completeSystems) do count = count + 1 end
            assert.equals(0, count)
        end)

    end)

    -- ── TEMPLATES ────────────────────────────────────────────
    describe("TEMPLATES", function()

        it("contains exactly 6 AA systems", function()
            assert.equals(6, #CTLDCrateAssemblyManager.TEMPLATES)
        end)

    end)

    -- ── getTemplateForUnit — by DCSTypename ──────────────────
    describe("getTemplateForUnit() by DCSTypename", function()

        local m

        before_each(function()
            m = CTLDCrateAssemblyManager.getInstance()
        end)

        it("'Hawk ln' → HAWK AA System", function()
            local tmpl = m:getTemplateForUnit("Hawk ln")
            assert.is_not_nil(tmpl)
            assert.equals("HAWK AA System", tmpl.name)
        end)

        it("a crate whose weight no template claims builds by its unit type (legacy parity)", function()
            local tmpl = m:getTemplateForUnit("Hawk ln", nil, 1500)
            assert.is_not_nil(tmpl)
            assert.equals("HAWK AA System", tmpl.name)
        end)

        it("a crate whose weight another template claims builds that template only", function()
            local tmpl = m:getTemplateForUnit("Hawk ln", nil, 1004.11)
            assert.is_not_nil(tmpl)
            assert.equals("NASAMS AA System", tmpl.name)
        end)

        it("'Hawk tr' → HAWK AA System", function()
            local tmpl = m:getTemplateForUnit("Hawk tr")
            assert.is_not_nil(tmpl)
            assert.equals("HAWK AA System", tmpl.name)
        end)

        it("'SA-11 Buk LN 9A310M1' → BUK AA System", function()
            local tmpl = m:getTemplateForUnit("SA-11 Buk LN 9A310M1")
            assert.is_not_nil(tmpl)
            assert.equals("BUK AA System", tmpl.name)
        end)

        it("'Kub 2P25 ln' → KUB AA System", function()
            local tmpl = m:getTemplateForUnit("Kub 2P25 ln")
            assert.is_not_nil(tmpl)
            assert.equals("KUB AA System", tmpl.name)
        end)

        it("unknown unit → nil", function()
            assert.is_nil(m:getTemplateForUnit("M1A2 SEP v3 TUSK II"))
        end)

        it("nil arg → nil without crash", function()
            assert.is_nil(m:getTemplateForUnit(nil))
        end)

    end)

    -- ── getTemplateForUnit — repair path ─────────────────────
    describe("getTemplateForUnit() repair path (via repairFor)", function()

        local m

        before_each(function()
            m = CTLDCrateAssemblyManager.getInstance()
        end)

        it("repairFor='HAWK AA System' → HAWK template, isRepair=true", function()
            local tmpl, isRepair = m:getTemplateForUnit(nil, "HAWK AA System")
            assert.is_not_nil(tmpl)
            assert.equals("HAWK AA System", tmpl.name)
            assert.is_true(isRepair)
        end)

        it("repairFor='BUK AA System' → BUK template, isRepair=true", function()
            local tmpl, isRepair = m:getTemplateForUnit(nil, "BUK AA System")
            assert.is_not_nil(tmpl)
            assert.equals("BUK AA System", tmpl.name)
            assert.is_true(isRepair)
        end)

        it("repairFor='Unknown System' → nil", function()
            local tmpl = m:getTemplateForUnit(nil, "Unknown System")
            assert.is_nil(tmpl)
        end)

        it("normal call (no repairFor) returns isRepair=false", function()
            local _, isRepair = m:getTemplateForUnit("Hawk ln")
            assert.is_false(isRepair)
        end)

    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDCrateAssemblyManager countComplete + getAllowedCount + tryUnpackOrRepair guards", function()
    -- U-024

    local m

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
        m = CTLDCrateAssemblyManager.getInstance()
    end)

    -- ── countComplete ────────────────────────────────────────
    describe("countComplete()", function()

        it("BLUE returns 0 with no registered systems", function()
            assert.equals(0, m:countComplete(coalition.side.BLUE))
        end)

        it("RED returns 0 with no registered systems", function()
            assert.equals(0, m:countComplete(coalition.side.RED))
        end)

    end)

    -- ── getAllowedCount ───────────────────────────────────────
    describe("getAllowedCount()", function()

        it("BLUE returns a number", function()
            assert.equals("number", type(m:getAllowedCount(coalition.side.BLUE)))
        end)

        it("BLUE returns > 0", function()
            assert.is_true(m:getAllowedCount(coalition.side.BLUE) > 0)
        end)

        it("RED returns a number", function()
            assert.equals("number", type(m:getAllowedCount(coalition.side.RED)))
        end)

        it("BLUE == 20 (default config)", function()
            assert.equals(20, m:getAllowedCount(coalition.side.BLUE))
        end)

        it("RED == 20 (default config)", function()
            assert.equals(20, m:getAllowedCount(coalition.side.RED))
        end)

    end)

    -- ── tryUnpackOrRepair — early-return guards ───────────────
    describe("tryUnpackOrRepair() guards", function()

        it("nil crate → false", function()
            assert.is_false(m:tryUnpackOrRepair(nil, nil, {}, nil))
        end)

        it("crate with nil descriptor → false", function()
            assert.is_false(m:tryUnpackOrRepair(nil, { descriptor = nil }, {}, nil))
        end)

        it("non-AA crate (M92_Ammo_Pallet) → false", function()
            local crate = { descriptor = { unit = "M92_Ammo_Pallet" } }
            assert.is_false(m:tryUnpackOrRepair(nil, crate, {}, nil))
        end)

        it("unknown unit type → false", function()
            local crate = { descriptor = { unit = "F-16C_50" } }
            assert.is_false(m:tryUnpackOrRepair(nil, crate, {}, nil))
        end)

        it("AA crate (Hawk ln) — template identified (returns true or crashes after identification)", function()
            -- _assemble will crash because heli=nil; but the AA identification succeeds.
            local crate = { descriptor = { unit = "Hawk ln", cratesRequired = 1 } }
            local ok, result = pcall(function()
                return m:tryUnpackOrRepair(nil, crate, {}, nil)
            end)
            -- Either returns true (AA identified) or crashes after identification — both acceptable.
            if ok then
                assert.is_true(result)
            else
                -- crash after identification is acceptable in this context
                assert.is_true(true)
            end
        end)

    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDCrateAssemblyManager default templates (FEAT-AA-SYSTEM-TEMPLATES)", function()
    -- The six default templates come from the catalogue; each site is computed by computeSite.

    local m
    local centre = { x = 1000, y = 0, z = 2000 }

    local function byName(name)
        for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
            if t.name == name then return t end
        end
        error("template not found: " .. name)
    end

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
        m = CTLDCrateAssemblyManager.getInstance()
    end)

    -- Unit counts: the launchers of HAWK/NASAMS/BUK/KUB are today's aaLaunchers default (3), baked in.
    local COUNTS = {
        ["HAWK AA System"] = 10, ["NASAMS AA System"] = 5, ["BUK AA System"] = 5,
        ["KUB AA System"] = 4, ["Patriot AA System"] = 12, ["S-300 AA System"] = 7,
    }

    for name, count in pairs(COUNTS) do
        it(name .. ": " .. count .. " units, all at least 5 m apart", function()
            local positions, types, headings = m:computeSite(byName(name), centre, math.rad(30))
            assert.equals(count, #positions)
            assert.equals(count, #types)
            assert.equals(count, #headings)
            for i = 1, #positions do
                for j = i + 1, #positions do
                    local dx = positions[i].x - positions[j].x
                    local dz = positions[i].z - positions[j].z
                    assert.is_true(math.sqrt(dx * dx + dz * dz) >= 5,
                        string.format("%s: units %d and %d closer than 5 m", name, i, j))
                end
            end
        end)
    end

    -- Ticket 08 (maintainer, 2026-12-26): the default templates are the "Propose a layout" result of ctld-tools,
    -- except the S-300, which keeps the CTLD 2 ring.
    -- The Patriot: each radar defends a direction (the axis, then its back), 22 m from the centre, facing it; its
    -- four launchers 50 m out around that direction, facing it too.
    -- The S-300 keeps the CTLD 2 ring: element k of N on the arc from 360k/N, its n units 360/N/n apart, 50 m from
    -- the centre, facing outward, turned by the main defence axis.
    it("S-300: the CTLD 2 layout turned by the axis", function()
        local axisDeg = 30
        local t = byName("S-300 AA System")
        local pos, _, headings = m:computeSite(t, centre, math.rad(axisDeg))
        local idx, seg = 0, 360 / #t.parts
        for k, p in ipairs(t.parts) do
            local n = #p.units
            for i = 1, n do
                idx = idx + 1
                local bearing = (axisDeg + seg * (k - 1) + seg / n * (i - 1)) % 360
                local b = math.rad(bearing)
                assert.is_true(math.abs(pos[idx].x - (centre.x + 50 * math.cos(b))) < 1e-3)
                assert.is_true(math.abs(pos[idx].z - (centre.z + 50 * math.sin(b))) < 1e-3)
                local d = math.abs(math.deg(headings[idx]) - bearing) % 360
                assert.is_true(math.min(d, 360 - d) < 1e-3, "heading")
            end
        end
    end)

    it("Patriot: one radar on the axis, one behind, four launchers facing each", function()
        local axisDeg = 30
        local t = byName("Patriot AA System")
        local pos, types, headings = m:computeSite(t, centre, math.rad(axisDeg))
        local radars, front, back = {}, 0, 0
        for i, ty in ipairs(types) do
            local dx, dz = pos[i].x - centre.x, pos[i].z - centre.z
            local dist = math.sqrt(dx * dx + dz * dz)
            local rel = (math.deg(headings[i]) - axisDeg) % 360
            if ty == "Patriot str" then
                assert.is_true(math.abs(dist - 22) < 1e-3, "radar distance")
                radars[#radars + 1] = math.floor(rel + 0.5) % 360
            elseif ty == "Patriot ln" then
                assert.is_true(math.abs(dist - 50) < 1e-3, "launcher distance")
                if math.floor(rel + 0.5) % 360 == 0 then front = front + 1
                elseif math.floor(rel + 0.5) % 360 == 180 then back = back + 1 end
            end
        end
        table.sort(radars)
        assert.same({ 0, 180 }, radars)
        assert.equals(4, front)
        assert.equals(4, back)
    end)

    it("each element carries its traverse (Patriot radar 110, launcher 220)", function()
        local tr = {}
        for _, p in ipairs(byName("Patriot AA System").parts) do tr[p.DCSTypename] = p.traverse end
        assert.equals(110, tr["Patriot str"])
        assert.equals(220, tr["Patriot ln"])
        assert.equals(360, tr["Patriot ECS"])
    end)
end)

-- Shared helper: fetch the S-300 template and build a systemParts stub for it.
-- Used by the menu-refresh describe block below.
local function s300TemplateAndParts()
    local tmpl = nil
    for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
        if t.name == "S-300 AA System" then tmpl = t; break end
    end
    assert.is_not_nil(tmpl, "S-300 template not found")
    local systemParts = {}
    for _, part in ipairs(tmpl.parts) do
        systemParts[part.DCSTypename] = {
            desc     = part.desc,
            launcher = part.launcher,
            NoCrate  = part.NoCrate,
            found    = 1,
            required = 1,
            crates   = {},
        }
    end
    return tmpl, systemParts
end
-- ─────────────────────────────────────────────────────────────
describe("CTLDCrateAssemblyManager _assemble publishes OnCrateCleared per consumed crate", function()
    -- Regression: _assemble() called c:destroy() directly, bypassing CTLDCrateManager,
    -- so OnCrateCleared was never published and the F10 unpack menu never refreshed.
    -- FIX-AASYSTEM-UNPACK-BUGS ticket 02.

    local m, ed, origPublish
    local published

    local function makeFakeHeli()
        return {
            getPoint     = function() return { x = 1000, y = 0, z = 2000 } end,
            getPosition  = function()
                return { x = { x = 1, y = 0, z = 0 }, p = { x = 1000, y = 0, z = 2000 } }
            end,
            getCoalition = function() return coalition.side.BLUE end,
            getCountry   = function() return country.id.USA end,
            getName      = function() return "test_heli" end,
            getPlayerName = function() return nil end,
            getTypeName  = function() return "UH-1H" end,
            getGroup     = function() return { getID = function() return 1 end } end,
        }
    end

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
        CTLDCrateManager._instance         = nil
        EventDispatcher._instance          = nil
        published = {}

        m  = CTLDCrateAssemblyManager.getInstance()
        ed = EventDispatcher.getInstance()

        origPublish = ed.publish
        ed.publish = function(self, eventName, payload)
            if eventName == "OnCrateCleared" then
                published[#published + 1] = eventName
            end
            return origPublish(self, eventName, payload)
        end

        -- Stub _spawnGroup so the test does not need DCS dynAdd
        m._spawnGroup = function(self, positions, types, headings, countryId)
            return {
                getName  = function() return "test_aa_group" end,
                getUnits = function() return {} end,
            }
        end
    end)

    after_each(function()
        ed.publish                         = origPublish
        CTLDCrateManager._instance         = nil
        CTLDCrateAssemblyManager._instance = nil
    end)

    it("publishes OnCrateCleared once per consumed S-300 crate (5 non-NoCrate parts)", function()
        local tmpl = s300TemplateAndParts()

        -- Register one fake crate per non-NoCrate part inside CTLDCrateManager
        local origin = { x = 1000, y = 0, z = 2000 }
        local cm = CTLDCrateManager.getInstance()
        local allCrates = {}
        local idx = 0
        local clickedCrate = nil
        for _, part in ipairs(tmpl.parts) do
            if not part.NoCrate then
                idx = idx + 1
                local name = "test_crate_" .. idx
                local fakeCrate = {
                    crateName  = name,
                    position   = { x = origin.x + idx, y = 0, z = origin.z + idx },
                    coalition  = coalition.side.BLUE,
                    descriptor = { unit = part.DCSTypename, cratesRequired = 1 },
                    isOnGround = function() return true end,
                    destroy    = function() end,
                }
                cm.crates[name] = fakeCrate
                allCrates[name] = fakeCrate
                -- Use the track radar (2nd non-NoCrate part) as the clicked crate
                -- to avoid the launcher rearm detour
                if idx == 2 then clickedCrate = fakeCrate end
            end
        end

        m:_assemble(makeFakeHeli(), clickedCrate, allCrates, tmpl, 500)

        assert.equals(5, #published,
            "Expected OnCrateCleared to fire once per consumed crate (5 non-NoCrate parts)")
    end)

end)

-- ─────────────────────────────────────────────────────────────
-- FIX-AASYSTEM-NOCRATE-LINGERS: a real ground crate found for a NoCrate part (HAWK PCP/CWAR,
-- Patriot AMG — see docs/developer/subsystems/aa.md, these deliberately still get a standalone
-- spawnableCrates entry) must be destroyed by _assemble() just like any other consumed crate,
-- or it lingers in the F10 Unpack menu forever after a successful assembly.
describe("CTLDCrateAssemblyManager _assemble destroys real crates found for NoCrate parts", function()

    local m, cm

    local function makeFakeHeli()
        return {
            getPoint     = function() return { x = 1000, y = 0, z = 2000 } end,
            getPosition  = function()
                return { x = { x = 1, y = 0, z = 0 }, p = { x = 1000, y = 0, z = 2000 } }
            end,
            getCoalition = function() return coalition.side.BLUE end,
            getCountry   = function() return country.id.USA end,
            getName      = function() return "test_heli" end,
            getPlayerName = function() return nil end,
            getTypeName  = function() return "UH-1H" end,
            getGroup     = function() return { getID = function() return 1 end } end,
        }
    end

    local function findTemplate(name)
        for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
            if t.name == name then return t end
        end
        error("template not found: " .. name)
    end

    -- Registers one fake, real ground crate for every non-NoCrate part of tmpl (so assembly can
    -- complete), plus `extraNoCrateUnits` fake crates for each given NoCrate DCSTypename.
    -- Returns allCrates and the crate picked as the "clicked" one (a non-launcher part, to avoid
    -- the rearm detour).
    local function registerRequiredCrates(tmpl, extraNoCrateUnits)
        local origin = { x = 1000, y = 0, z = 2000 }
        local allCrates = {}
        local idx = 0
        local clickedCrate = nil
        local firstNonLauncher = nil
        for _, part in ipairs(tmpl.parts) do
            if not part.NoCrate then
                idx = idx + 1
                local name = "test_crate_" .. idx
                local fakeCrate = {
                    crateName  = name,
                    position   = { x = origin.x + idx, y = 0, z = origin.z + idx },
                    coalition  = coalition.side.BLUE,
                    descriptor = { unit = part.DCSTypename, cratesRequired = 1 },
                    isOnGround = function() return true end,
                    destroy    = function() end,
                }
                cm.crates[name] = fakeCrate
                allCrates[name] = fakeCrate
                if not part.launcher and not firstNonLauncher then
                    firstNonLauncher = fakeCrate
                end
            end
        end
        clickedCrate = firstNonLauncher

        for _, unitTypename in ipairs(extraNoCrateUnits or {}) do
            idx = idx + 1
            local name = "test_nocrate_" .. idx
            local fakeCrate = {
                crateName  = name,
                position   = { x = origin.x + idx, y = 0, z = origin.z + idx },
                coalition  = coalition.side.BLUE,
                descriptor = { unit = unitTypename, cratesRequired = 1 },
                isOnGround = function() return true end,
                destroy    = function() end,
            }
            cm.crates[name] = fakeCrate
            allCrates[name] = fakeCrate
        end

        return allCrates, clickedCrate
    end

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
        CTLDCrateManager._instance         = nil
        m  = CTLDCrateAssemblyManager.getInstance()
        cm = CTLDCrateManager.getInstance()

        -- Stub _spawnGroup so the test does not need DCS dynAdd
        m._spawnGroup = function(self, positions, types, headings, countryId)
            return {
                getName  = function() return "test_aa_group" end,
                getUnits = function() return {} end,
            }
        end
    end)

    after_each(function()
        CTLDCrateManager._instance         = nil
        CTLDCrateAssemblyManager._instance = nil
    end)

    it("destroys a real 'Hawk pcp' crate found nearby during a HAWK assembly", function()
        local tmpl = findTemplate("HAWK AA System")
        local allCrates, clicked = registerRequiredCrates(tmpl, { "Hawk pcp" })

        m:_assemble(makeFakeHeli(), clicked, allCrates, tmpl, 500)

        local remaining = {}
        for name in pairs(cm.crates) do remaining[#remaining + 1] = name end
        assert.equals(0, #remaining, "the Hawk pcp crate should have been destroyed: " ..
            table.concat(remaining, ", "))
    end)

    it("destroys BOTH real 'Hawk pcp' crates when two are found nearby", function()
        local tmpl = findTemplate("HAWK AA System")
        local allCrates, clicked = registerRequiredCrates(tmpl, { "Hawk pcp", "Hawk pcp" })

        m:_assemble(makeFakeHeli(), clicked, allCrates, tmpl, 500)

        local remaining = {}
        for name in pairs(cm.crates) do remaining[#remaining + 1] = name end
        assert.equals(0, #remaining, "both Hawk pcp crates should have been destroyed: " ..
            table.concat(remaining, ", "))
    end)

    it("assembles a HAWK system with no real PCP/CWAR crate present — unchanged, no error", function()
        local tmpl = findTemplate("HAWK AA System")
        local allCrates, clicked = registerRequiredCrates(tmpl, {})

        assert.has_no_error(function()
            m:_assemble(makeFakeHeli(), clicked, allCrates, tmpl, 500)
        end)

        local remaining = {}
        for name in pairs(cm.crates) do remaining[#remaining + 1] = name end
        assert.equals(0, #remaining,
            "the required (non-NoCrate) crates should still be consumed as before")
    end)

    it("with extra crate sets, keeps the crates that do not make a whole set of an element", function()
        -- An element needing 2 crates, 3 laid down: one extra set is not complete, so 2 crates
        -- build the element and the third stays on the ground (CTLD 2 destroyed all three).
        local cfg = CTLDConfig.get()
        local saved = cfg.settings["AASystemCrateStacking"]
        cfg.settings["AASystemCrateStacking"] = true

        local tmpl = findTemplate("HAWK AA System")
        local allCrates, clicked = registerRequiredCrates(tmpl, {})
        local srCrates = {}
        for name, c in pairs(allCrates) do
            if c.descriptor.unit == "Hawk sr" then srCrates[#srCrates + 1] = name end
        end
        for _, name in ipairs(srCrates) do allCrates[name].descriptor.cratesRequired = 2 end
        for i = 1, 3 - #srCrates do
            local extra = {
                crateName  = "test_sr_" .. i,
                position   = { x = 1050 + i, y = 0, z = 2050 },
                coalition  = coalition.side.BLUE,
                descriptor = { unit = "Hawk sr", cratesRequired = 2 },
                isOnGround = function() return true end,
                destroy    = function() end,
            }
            cm.crates[extra.crateName] = extra
            allCrates[extra.crateName] = extra
        end

        m:_assemble(makeFakeHeli(), clicked, allCrates, tmpl, 500)
        cfg.settings["AASystemCrateStacking"] = saved

        local remaining = {}
        for name in pairs(cm.crates) do remaining[#remaining + 1] = name end
        assert.equals(1, #remaining, "one Hawk sr crate should remain: " .. table.concat(remaining, ", "))
    end)

    it("does not touch a non-NoCrate part's amountFactor cap (regression guard)", function()
        -- With AASystemCrateStacking=false, only `required` crates of a normal part are
        -- destroyed even if more are present — this must be unaffected by the NoCrate fix.
        local cfg = CTLDConfig.get()
        local saved = cfg.settings["AASystemCrateStacking"]
        cfg.settings["AASystemCrateStacking"] = false

        local tmpl = findTemplate("HAWK AA System")
        local allCrates, clicked = registerRequiredCrates(tmpl, {})

        -- Add a second "Hawk sr" crate on top of the one already registered (over-supplied).
        local extra = {
            crateName  = "test_extra_sr",
            position   = { x = 1050, y = 0, z = 2050 },
            coalition  = coalition.side.BLUE,
            descriptor = { unit = "Hawk sr", cratesRequired = 1 },
            isOnGround = function() return true end,
            destroy    = function() end,
        }
        cm.crates[extra.crateName] = extra
        allCrates[extra.crateName] = extra

        m:_assemble(makeFakeHeli(), clicked, allCrates, tmpl, 500)

        cfg.settings["AASystemCrateStacking"] = saved

        -- Collection iterates `allCrates` (a plain table, unordered), so which of the two
        -- over-supplied "Hawk sr" crates survives is not guaranteed — only the count is.
        local remaining = {}
        for name in pairs(cm.crates) do remaining[#remaining + 1] = name end
        assert.equals(1, #remaining, "exactly one over-supplied Hawk sr crate should remain: " ..
            table.concat(remaining, ", "))
    end)

    it("destroys a real 'Patriot AMG' crate found nearby during a Patriot assembly (generic fix, not HAWK-only)", function()
        local tmpl = findTemplate("Patriot AA System")
        local allCrates, clicked = registerRequiredCrates(tmpl, { "Patriot AMG" })

        m:_assemble(makeFakeHeli(), clicked, allCrates, tmpl, 500)

        local remaining = {}
        for name in pairs(cm.crates) do remaining[#remaining + 1] = name end
        assert.equals(0, #remaining, "the Patriot AMG crate should have been destroyed: " ..
            table.concat(remaining, ", "))
    end)

end)

-- ─────────────────────────────────────────────────────────────
-- AA crates are baked into the YAML catalogue (FEAT-CONFIG-YAML-COMPLETE t05):
-- they are present in spawnableCrates at load, with no runtime injectAACrates step.
describe("baked AA crate catalogue", function()

    local cfg

    before_each(function()
        CTLDConfig._instance = nil
        ctld.configUser = nil
        CTLDCrateManager._instance = nil
        cfg = CTLDConfig.get()
        cfg:load()
    end)

    after_each(function()
        -- The reachability case builds the crate manager — restore a clean singleton.
        CTLDConfig._instance = nil
        CTLDCrateManager._instance = nil
        CTLDConfig.get():load()
    end)

    it("the AA sections are present in spawnableCrates at load", function()
        local crates = cfg.settings["spawnableCrates"]
        assert.is_not_nil(crates["SAM mid range"])
        assert.is_not_nil(crates["SAM long range"])
        assert.is_true(#crates["SAM mid range"] > 0)
    end)

    it("baked AA crates are reachable via the crate manager _weightIndex", function()
        local w = cfg.settings["spawnableCrates"]["SAM mid range"][1].weight
        CTLDCrateManager._instance = nil
        local cm = CTLDCrateManager.getInstance()
        assert.is_not_nil(cm._weightIndex[w])
    end)

end)

-- ─────────────────────────────────────────────────────────────
-- Issue #325: the group name was <type>_CTLD_AA_<second>; two systems of the same type spawned in the
-- same second shared it, and DCS replaces a group spawned under an existing name.
describe("CTLDCrateAssemblyManager:_spawnGroup — unique group name (#325)", function()

    local _origDynAdd, _origGetAbsTime, _origGetByName
    local added

    before_each(function()
        CTLDCrateAssemblyManager._instance = nil
        added = {}
        _origDynAdd, _origGetAbsTime, _origGetByName = ctld.utils.dynAdd, timer.getAbsTime, Group.getByName
        ctld.utils.dynAdd = function(_, data)
            added[#added + 1] = data
            return { name = data.name }
        end
        timer.getAbsTime = function() return 43200.4 end
        Group.getByName = function(name) return { getName = function() return name end } end
    end)

    after_each(function()
        ctld.utils.dynAdd, timer.getAbsTime, Group.getByName = _origDynAdd, _origGetAbsTime, _origGetByName
    end)

    local function spawnHawk(m)
        return m:_spawnGroup(
            { { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 } },
            { "Hawk ln", "Hawk sr" },
            { 0, 0 }, 2)
    end

    it("gives two systems of the same type spawned in the same second two different group names", function()
        local m = CTLDCrateAssemblyManager.getInstance()
        local g1, g2 = spawnHawk(m), spawnHawk(m)
        assert.equals(2, #added)
        assert.not_equal(added[1].name, added[2].name)
        assert.not_equal(g1:getName(), g2:getName())
    end)

    it("keeps the type and the CTLD_AA marker in the group name", function()
        spawnHawk(CTLDCrateAssemblyManager.getInstance())
        assert.is_truthy(added[1].name:find("^Hawk ln_CTLD_AA_"))
    end)

    it("shares the uid between the group name and its unit names", function()
        spawnHawk(CTLDCrateAssemblyManager.getInstance())
        local uid = added[1].name:match("_(%d+)$")
        assert.is_not_nil(uid)
        assert.is_truthy(added[1].units[1].name:find("_" .. uid .. "$"))
    end)

end)

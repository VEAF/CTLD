---@diagnostic disable
-- tests/ci/unit/config_aa_migration_spec.lua
-- FEAT-AA-SYSTEM-TEMPLATES ticket 02: a snapshot older than catalogue 2.9.0 has no aaSystemTemplates and may set
-- aaLaunchers. It gets the default templates, with the launcher count of its aaLaunchers for the systems whose
-- launchers that setting used to size (HAWK, NASAMS, BUK, KUB).

describe("CTLDConfig: AA templates for a snapshot older than 2.9.0", function()

    local DEFAULT = ctld.configDefault

    -- The default YAML without its aaSystemTemplates block, as a 2.8.0 snapshot, optionally with aaLaunchers.
    local function oldSnapshot(launchers)
        local out, skipping = {}, false
        for line in DEFAULT:gmatch("[^\r\n]+") do
            if line:match("^  aaSystemTemplates:") then
                skipping = true
            elseif skipping and line:match("^  %S") then
                skipping = false
            end
            if not skipping then out[#out + 1] = line end
        end
        local yaml = table.concat(out, "\n"):gsub('configVersion: "[%d%.]+"', 'configVersion: "2.8.0"')
        if launchers then
            yaml = yaml:gsub("mm_facing:\n", "mm_facing:\n  aaLaunchers: " .. launchers .. "\n", 1)
        end
        return yaml
    end

    local function load(yaml)
        CTLDConfig._instance = nil
        ctld.configUser = yaml
        CTLDConfig.get():load()
    end

    local function launchersOf(name)
        for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
            if t.name == name then
                for _, p in ipairs(t.parts) do
                    if p.launcher then return #p.units end
                end
            end
        end
    end

    -- The build generates ctld.configListSince from the catalogue shapes; busted does not load it.
    local savedSince
    before_each(function()
        savedSince = ctld.configListSince
        ctld.configListSince = { aaSystemTemplates = "2.9.0" }
    end)

    after_each(function()
        ctld.configListSince = savedSince
        ctld.configUser = nil
        CTLDConfig._instance = nil
        CTLDConfig.get():load()
    end)

    it("gets the six default templates", function()
        load(oldSnapshot(nil))
        assert.equals(6, #CTLDCrateAssemblyManager.TEMPLATES)
        assert.equals(3, launchersOf("HAWK AA System"))
    end)

    it("sizes the HAWK, NASAMS, BUK and KUB launchers with its aaLaunchers", function()
        load(oldSnapshot(5))
        assert.equals(5, launchersOf("HAWK AA System"))
        assert.equals(5, launchersOf("NASAMS AA System"))
        assert.equals(5, launchersOf("BUK AA System"))
        assert.equals(5, launchersOf("KUB AA System"))
    end)

    it("leaves the Patriot and S-300 launchers as drawn", function()
        load(oldSnapshot(5))
        assert.equals(8, launchersOf("Patriot AA System"))
        assert.equals(1, launchersOf("S-300 AA System"))
    end)

    it("keeps the resized launchers apart (at least 5 m)", function()
        load(oldSnapshot(6))
        local m = CTLDCrateAssemblyManager.getInstance()
        for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
            local pos = m:computeSite(t, { x = 0, y = 0, z = 0 }, 0)
            for i = 1, #pos do
                for j = i + 1, #pos do
                    local dx, dz = pos[i].x - pos[j].x, pos[i].z - pos[j].z
                    assert.is_true(math.sqrt(dx * dx + dz * dz) >= 5, t.name)
                end
            end
        end
    end)
end)

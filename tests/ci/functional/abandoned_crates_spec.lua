---@diagnostic disable
-- tests/ci/functional/abandoned_crates_spec.lua
-- FEAT-ABANDONED-CARGO ticket 01 -- the crates of an abandoned aircraft (GitHub #390): destroyed, or put
-- down where the aircraft was when it was on the ground and keepCargoOnGroundAbandon is on.
-- ============================================================

describe("abandoned aircraft: crates", function()

    local cm, aircraft, exists, airborne, keep, logs, cleared, unloaded, statics, respawns
    local origGs, origGetByName, origStaticByName, origInAir, origLog

    local function makeStatic(name, x, z)
        local static = { alive = true }
        static.getName  = function() return name end
        static.isExist  = function() return static.alive end
        static.getPoint = function() return { x = x, y = 0, z = z } end
        static.destroy  = function() static.alive = false end
        statics[name] = static
        return static
    end

    local function makeUnit(id)
        local unit = { id_ = id }
        unit.getName     = function() return "ab_player" end
        unit.getTypeName = function() return "C-130J-30" end
        unit.isExist     = function() return exists and aircraft == unit end
        unit.getPoint    = function() return { x = 1000, y = 0, z = 2000 } end
        unit.getPosition = function()
            return { p = unit.getPoint(), x = { x = 1, y = 0, z = 0 }, y = { x = 0, y = 1, z = 0 },
                     z = { x = 0, y = 0, z = 1 } }
        end
        unit.getDesc     = function() return { box = { min = { x = -15, y = 0, z = -20 }, max = { x = 15, y = 10, z = 20 } } } end
        unit.getCoalition = function() return coalition.side.BLUE end
        return unit
    end

    -- A crate aboard `aircraft`: loaded through the F10 menu (object removed), or by DCS (object kept).
    local function loadedCrate(name, mode)
        local crate = CTLDCrate:new({
            crateName = name, descriptor = { unit = "ammo_cargo", desc = "Ammo", cratesRequired = 1, weight = 1000 },
            spawnMethod = CTLDCrate.SPAWN_METHOD.CRATE_SPAWN, position = { x = 0, y = 0, z = 0 },
            coalition = coalition.side.BLUE,
        })
        cm.crates[name] = crate
        crate:load(aircraft)
        if mode == "native" then
            crate.loadedByDCSNative = true
            crate.dcsStatic = makeStatic(name, 0, 0)   -- DCS moves it to the map origin when the slot is left
        elseif mode == "sling" then
            crate.inTransitOnSlingload = true
        end
        return crate
    end

    local function count(tbl)
        local n = 0
        for _ in pairs(tbl) do n = n + 1 end
        return n
    end

    local function pass() cm:_checkAbandonedCrates() end

    local function logged(name)
        local n = 0
        for _, text in ipairs(logs) do
            if text:find("abandoned", 1, true) and text:find(name, 1, true) then n = n + 1 end
        end
        return n
    end

    before_each(function()
        exists, airborne, keep = true, false, false
        logs, cleared, unloaded, statics, respawns = {}, {}, {}, {}, {}
        CTLDCrateManager._instance = nil
        EventDispatcher._instance = nil
        cm = CTLDCrateManager.getInstance()
        cm.crates = {}
        cm._spawnStatic = function(_, _, position)
            local name = "respawned_" .. (#respawns + 1)
            respawns[#respawns + 1] = { name = name, position = position }
            return name, makeStatic(name, position.x, position.z)
        end
        ctld.carrier.reset()
        aircraft = makeUnit(1)
        origGetByName = Unit.getByName
        Unit.getByName = function(n) if n == "ab_player" and exists then return aircraft end end
        origStaticByName = StaticObject.getByName
        StaticObject.getByName = function(n) local s = statics[n]; if s and s.alive then return s end end
        origGs = ctld.gs
        ctld.gs = function(k)
            if k == "keepCargoOnGroundAbandon" then return keep end
            return origGs(k)
        end
        origInAir = ctld.utils.inAir
        ctld.utils.inAir = function() return airborne end
        origLog = ctld.utils.log
        ctld.utils.log = function(_, fmt, ...)
            logs[#logs + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt
        end
        local ed = EventDispatcher.getInstance()
        ed:subscribe("OnCrateCleared", function(p) cleared[#cleared + 1] = p end)
        ed:subscribe("OnCrateUnloaded", function(p) unloaded[#unloaded + 1] = p end)
    end)

    after_each(function()
        Unit.getByName, StaticObject.getByName = origGetByName, origStaticByName
        ctld.gs, ctld.utils.inAir, ctld.utils.log = origGs, origInAir, origLog
    end)

    for _, mode in ipairs({ "menu", "native", "sling" }) do
        describe("crate loaded by " .. mode, function()
            for _, case in ipairs({
                { "left in flight, option off", inAir = true, keep = false },
                { "left in flight, option on", inAir = true, keep = true },
                { "left on the ground, option off", inAir = false, keep = false },
            }) do
                it(case[1] .. ": destroyed", function()
                    airborne, keep = case.inAir, case.keep
                    loadedCrate("ab_a", mode)
                    pass()
                    exists = false
                    pass()
                    assert.equals(0, count(cm.crates))
                    assert.equals(0, #respawns)
                    if statics.ab_a then assert.is_false(statics.ab_a.alive) end
                    assert.equals("destroyed", cleared[#cleared].reason)
                    assert.equals(1, logged("ab_a"))
                end)
            end

            it("left on the ground, option on: one crate where the aircraft was, loadable again", function()
                keep = true
                loadedCrate("ab_a", mode)
                pass()
                exists = false
                pass()
                assert.equals(1, count(cm.crates))
                local crate = cm.crates.respawned_1
                assert.is_true(crate:isOnGround())
                assert.is_nil(crate.loadedBy)
                assert.is_false(crate.inTransitOnSlingload)
                local dx, dz = crate.position.x - 1000, crate.position.z - 2000
                local dist = math.sqrt(dx * dx + dz * dz)
                assert.is_true(dist > 10 and dist < 60, "at " .. dist .. " m of the aircraft")
                if statics.ab_a then assert.is_false(statics.ab_a.alive) end
                assert.equals("abandoned", unloaded[1].method)
                assert.equals(1, logged("respawned_1"))
            end)
        end)
    end

    it("several crates kept on the ground do not overlap", function()
        keep = true
        for i = 1, 6 do loadedCrate("ab_" .. i, "menu") end
        pass()
        exists = false
        pass()
        assert.equals(6, #respawns)
        for i = 1, 6 do
            for j = i + 1, 6 do
                local a, b = respawns[i].position, respawns[j].position
                assert.is_true(math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) > 1.5)
            end
        end
    end)

    it("a crash destroys the cargo even on the ground with the option on", function()
        keep = true
        loadedCrate("ab_a", "menu")
        pass()
        ctld.carrier:onDead({ initiator = aircraft })
        exists = false
        pass()
        assert.equals(0, count(cm.crates))
        assert.equals(0, #respawns)
    end)

    it("an aircraft that still exists keeps its crates (a crew member left)", function()
        loadedCrate("ab_a", "menu")
        pass()
        pass()
        assert.is_true(cm.crates.ab_a:isLoaded())
    end)

    it("a slot retaken before the next pass: the new aircraft carries nothing", function()
        keep = true
        loadedCrate("ab_a", "menu")
        pass()
        aircraft = makeUnit(2)
        pass()
        assert.is_true(cm.crates.respawned_1:isOnGround())
    end)

    it("an aircraft gone before it was ever seen: destroyed", function()
        keep = true
        loadedCrate("ab_a", "menu")
        exists = false
        pass()
        assert.equals(0, count(cm.crates))
    end)

    it("loaded again by another aircraft after its former one is gone: stays aboard", function()
        local crate = loadedCrate("moved", "virtual")
        pass()
        crate:unload({ x = 1010, y = 0, z = 2010 })
        aircraft = makeUnit(2)   -- the pilot changed slot: the former unit is gone
        local other = makeUnit(3)
        other.getName, other.isExist = function() return "ab_other" end, function() return true end
        Unit.getByName = function(n) if n == "ab_other" then return other end end
        crate:load(other)
        pass()
        assert.equals(crate, cm.crates.moved)
        assert.is_true(crate:isLoaded())
    end)

    it("the player now in that slot gets the crate menu rebuilt", function()
        local pm = CTLDPlayerManager.getInstance()
        local previous, refreshed = pm._players.ab_player, 0
        pm._players.ab_player = { unitName = "ab_player", groupId = 1 }
        cm.refreshLoadCrateSection = function() refreshed = refreshed + 1 end
        cm.refreshUnpackSectionForUnit = function() end
        cm.refreshRequestEquipmentSection = function() end
        loadedCrate("menu", "virtual")
        pass()
        exists = false
        pass()
        pm._players.ab_player = previous
        assert.equals(1, refreshed)
    end)
end)

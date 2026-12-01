---@diagnostic disable
-- tests/ci/functional/troop_skill_spec.lua
-- FEAT-TROOP-SKILL ticket 02: setTroopSkill changes the skill of the troop groups that appear after the call; a group keeps
-- the skill it was given for its whole life, so an extracted group is dropped again with it.
-- Driven through CTLDTroopManager:disembark and embarkFromField with doubles of the aircraft, the object registry (it
-- records the skill CTLD asks for) and the DCS groups it creates.
-- ============================================================

local function makeUnit(name)
    return {
        _name        = name,
        getName      = function(self) return self._name end,
        getCoalition = function() return coalition.side.BLUE end,
        getCountry   = function() return 2 end,
        getTypeName  = function() return "UH-1H" end,
        getPoint     = function() return { x = 0, y = 5, z = 0 } end,
        getPosition  = function() return { x = { x = 1, y = 0, z = 0 }, p = { x = 0, y = 5, z = 0 } } end,
        getVelocity  = function() return { x = 0, y = 0, z = 0 } end,
        getGroup     = function() return { getID = function() return 9901 end } end,
        isExist      = function() return true end,
    }
end

local function makeZone()
    return { coalition = 0, active = true, pickMaxStock = 0, pickCurrentStock = 10, zoneName = "TRZ_test",
             isInZone = function() return true end, hasPickup = function() return true end,
             consumeStock = function() end, restoreStock = function() end }
end

local function makeTemplate()
    return { name = "Alpha Squad", total = 4, _dbKey = "Alpha_Squad", inf = 3, mg = 1, at = 0, aa = 0,
             mortar = 0, jtac = 0, civ = 0, specificParams = {} }
end

describe("the skill of CTLD's troops during the mission (FEAT-TROOP-SKILL)", function()

    local tm, aircraft, saved, zmSaved
    local spawned, groups, logs

    local function board() tm:embarkFromTroopZone(aircraft, makeZone(), makeTemplate()) end
    local function drop() assert.is_true(tm:disembark(aircraft)) end

    local function logged(level, needle)
        for _, l in ipairs(logs) do
            if l.level == level and l.text:find(needle, 1, true) then return true end
        end
        return false
    end

    before_each(function()
        CTLDTroopManager._instance   = nil
        CTLDPlayerManager._instance  = nil
        ctld.MenuManager._instance   = nil
        EventDispatcher._instance    = nil
        CTLDZoneManager._instance    = nil
        CTLDJTACManager._instance    = nil
        CTLDVehicleSpawner._instance = nil
        _cmInstance                  = nil

        saved = { gs = ctld.gs, spawn = CTLDObjectRegistry.spawnObject, getByName = Group.getByName, log = ctld.utils.log }
        ctld.gs = function(k)
            if k == "capabilitiesByType" then return { ["UH-1H"] = { troopsEnabled = true, maxTroopsOnboard = 10 } } end
            if k == "numberOfTroops"          then return 10 end
            if k == "nbLimitSpawnedTroops"    then return { 0, 0 } end
            if k == "maxTransportWeight"      then return 0 end
            if k == "spawnDistanceInCircle"   then return 10 end
            if k == "enableFastRopeInsertion" then return false end
            if k == "maxExtractDistance"      then return 125 end
            if k == "maximumSearchDistance" or k == "maximumMoveDistance" then return 0 end
            if k == "troopSkill"              then return "Good" end
            return saved.gs(k)
        end

        spawned, groups, logs = {}, {}, {}
        -- The registry double creates a one-soldier group 14 m from the aircraft and records the skill it was asked for.
        CTLDObjectRegistry.spawnObject = function(_, _, _, _, _, _, opts)
            local name = "Dropped-" .. (#spawned + 1)
            local soldier = { getPoint = function() return { x = 10, y = 5, z = 10 } end,
                              getCountry = function() return 2 end,
                              getName = function() return name .. "-1" end,
                              isExist = function() return true end }
            local g = { _gone = false }
            g.getName  = function() return name end
            g.getUnits = function() return g._gone and {} or { soldier } end
            g.getUnit  = function() return soldier end
            g.isExist  = function() return not g._gone end
            g.destroy  = function() g._gone = true end
            groups[name] = g
            spawned[#spawned + 1] = { name = name, skill = opts and opts.skill }
            return g
        end
        Group.getByName = function(name) return groups[name] or saved.getByName(name) end
        ctld.utils.log = function(level, fmt, ...)
            local ok, text = pcall(string.format, fmt, ...)
            logs[#logs + 1] = { level = level, text = ok and text or fmt }
        end

        tm       = CTLDTroopManager.getInstance()
        aircraft = makeUnit("UH-1H-1")
        tm._isInAir = function() return false end
        local zm = CTLDZoneManager.getInstance()
        zmSaved = { isUnitInZone = zm.isUnitInZone, getWaypointZoneAt = zm.getWaypointZoneAt }
        zm.isUnitInZone      = function() return nil end
        zm.getWaypointZoneAt = function() return nil end
    end)

    after_each(function()
        ctld.gs, CTLDObjectRegistry.spawnObject = saved.gs, saved.spawn
        Group.getByName, ctld.utils.log = saved.getByName, saved.log
        local zm = CTLDZoneManager.getInstance()
        zm.isUnitInZone, zm.getWaypointZoneAt = zmSaved.isUnitInZone, zmSaved.getWaypointZoneAt
    end)

    it("starts from troopSkill", function()
        board()
        drop()
        assert.equals("Good", spawned[1].skill)
    end)

    it("setTroopSkill accepts a DCS level, says so, and gives it to the groups that appear after the call", function()
        assert.is_true(tm:setTroopSkill("Average"))
        assert.is_true(logged("INFO", "Average"))
        board()
        drop()
        assert.equals("Average", spawned[1].skill)
    end)

    it("setTroopSkill accepts Random", function()
        assert.is_true(tm:setTroopSkill("Random"))
        board()
        drop()
        assert.equals("Random", spawned[1].skill)
    end)

    it("setTroopSkill refuses an unknown value with a warning, and nothing changes", function()
        assert.is_false(tm:setTroopSkill("Expert"))
        assert.is_false(tm:setTroopSkill(nil))
        assert.is_true(logged("WARN", "Expert"))
        board()
        drop()
        assert.equals("Good", spawned[1].skill)
    end)

    it("a group spawned by a script records its level, as every troop group CTLD spawns", function()
        -- its own template: the configured ones may have been emptied by another spec
        assert.is_true(tm:createLoadableGroup({ name = "Skill Squad", composition = { inf = 4 } }))
        assert.is_true(tm:spawnGroupAtPoint("blue", 4, { x = 0, y = 0, z = 0 }, 0))
        tm:setTroopSkill("Average")
        assert.equals("Good", tm._groupSkills["Dropped-1"])
    end)

    it("a group boarded before the call but dropped after it appears with the new level", function()
        board()
        tm:setTroopSkill("Average")
        drop()
        assert.equals("Average", spawned[1].skill)
    end)

    it("a group in the field keeps its level: extracted after the call, it is dropped again with it", function()
        board()
        drop()                                                 -- appears as Good
        tm:setTroopSkill("Average")
        assert.is_true(tm:embarkFromField(aircraft))
        drop()
        assert.equals(2, #spawned)
        assert.equals("Good", spawned[2].skill)
    end)

    it("a group extracted twice keeps the level it first had", function()
        board()
        drop()
        tm:setTroopSkill("Average")
        assert.is_true(tm:embarkFromField(aircraft))
        drop()
        tm:setTroopSkill("High")
        assert.is_true(tm:embarkFromField(aircraft))
        drop()
        assert.equals("Good", spawned[3].skill)
    end)
end)

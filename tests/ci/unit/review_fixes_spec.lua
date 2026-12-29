---@diagnostic disable
-- Regression specs for issues #418, #419, #420, #425, #427 and #429.

local BLUE, RED = coalition.side.BLUE, coalition.side.RED
local PT = { x = 0, y = 0, z = 0 }

describe("isInFOBTroopZone away from every FOB (#418)", function()
    it("answers false outside the pickup radius", function()
        local saved = CTLDFOBManager._instance
        CTLDFOBManager._instance = nil
        local fm = CTLDFOBManager.getInstance()
        fm._fobs = { f1 = { coalitionId = BLUE, position = PT, _troopPickup = true,
                            isAlive = function() return true end } }
        local zm = CTLDZoneManager.getInstance()
        local far = { x = 100000, y = 0, z = 0 }
        assert.is_false(fm:isInFOBTroopZone(far, BLUE))
        CTLDFOBManager._instance = saved
    end)
end)

describe("configuration comments at the end of a line (#419)", function()
    local t = CTLDConfig.parseYAML(table.concat({
        "section:   # a block",
        "  off: false   # default: true",
        "  count: 8\t# max",
        "  quoted: \"Zone #1\"   # trailing",
        "  single: 'it''s #2'",
        "  glued: FOB#3",
        "  list:  # items",
        "    - one # first",
    }, "\n"))

    it("keeps booleans and numbers", function()
        assert.equals(false, t.section.off)
        assert.equals(8, t.section.count)
    end)

    it("keeps a # that is inside quotes or glued to a word", function()
        assert.equals("Zone #1", t.section.quoted)
        assert.equals("it''s #2", t.section.single)
        assert.equals("FOB#3", t.section.glued)
    end)

    it("keeps a block whose key carries a comment", function()
        assert.equals("one", t.section.list[1])
    end)
end)

describe("unloading inside a pickup zone (#427)", function()
    local zm, orig

    before_each(function()
        zm = setmetatable({ _troopZones = {}, _logisticZones = {} }, CTLDZoneManager)
        orig = Unit.getByName
        Unit.getByName = function()
            return { isExist = function() return true end, getPoint = function() return PT end,
                     getCoalition = function() return BLUE end }
        end
    end)

    after_each(function() Unit.getByName = orig end)

    local function zone(side)
        zm._troopZones.z = { active = true, coalition = side, isAlive = function() return true end,
            isInZone = function() return true end, hasPickup = function() return true end,
            hasExtract = function() return true end }
    end

    it("ignores an enemy pickup zone", function()
        zone(RED)
        assert.is_nil(zm:isUnitInZone("U", "pickup"))
    end)

    it("finds a friendly or common pickup zone", function()
        zone(BLUE)
        assert.is_not_nil(zm:isUnitInZone("U", "pickup"))
        zone(0)
        assert.is_not_nil(zm:isUnitInZone("U", "pickup"))
    end)

    it("ignores an AI pickup zone for a player, not for an AI transport", function()
        zone(BLUE)
        zm._troopZones.z.isAIPickup = true
        assert.is_not_nil(zm:isUnitInZone("U", "pickup"))
        Unit.getByName = function()
            return { isExist = function() return true end, getPoint = function() return PT end,
                     getCoalition = function() return BLUE end, getPlayerName = function() return "pilot" end }
        end
        assert.is_nil(zm:isUnitInZone("U", "pickup"))
    end)

    it("still finds an enemy extract zone", function()
        zone(RED)
        assert.is_not_nil(zm:isUnitInZone("U", "extract"))
    end)
end)

describe("packing an enemy vehicle (#425)", function()
    local orig, savedCM

    local function unit(side)
        return { isExist = function() return true end, getPoint = function() return PT end,
                 getCoalition = function() return side end, getTypeName = function() return "Truck" end }
    end

    before_each(function()
        orig = Unit.getByName
        savedCM = CTLDCrateManager.getInstance
        CTLDCrateManager.getInstance = function()
            return { findDescriptorByUnitType = function() return { unit = "Truck" } end }
        end
        Unit.getByName = function(n) return unit(n == "enemy" and RED or BLUE) end
    end)

    after_each(function()
        Unit.getByName = orig
        CTLDCrateManager.getInstance = savedCM
    end)

    it("is not offered", function()
        local vs = setmetatable({ _vehicles = {
            a = { getState = function() return CTLDVehicle.STATE.WAITING end, spawnData = { unitName = "enemy" } },
            b = { getState = function() return CTLDVehicle.STATE.WAITING end, spawnData = { unitName = "friend" } },
        } }, CTLDVehicleSpawner)
        local found = vs:findPackableVehicles(unit(BLUE))
        assert.equals(1, #found)
        assert.equals("friend", found[1].unitName)
    end)
end)

describe("targets of a JTAC that dies or is carried (#429)", function()
    local function manager()
        local jtac = { unitName = "J1", state = "lasing", coalitionId = BLUE, codeImposed = true,
                       kill = function() end, setInTransit = function() end }
        return setmetatable({ jtacs = { G1 = jtac }, _claimedTargets = { T = "J1", Other = "J2" },
                              _publishEvent = function() end }, CTLDJTACManager)
    end

    it("are released when it is killed", function()
        local mgr = manager()
        local saved = CTLDPlayerManager.getInstance
        CTLDPlayerManager.getInstance = function() return { refreshAll = function() end } end
        mgr:killJTAC("G1")
        CTLDPlayerManager.getInstance = saved
        assert.is_nil(mgr._claimedTargets.T)
        assert.equals("J2", mgr._claimedTargets.Other)
    end)

    it("are released while it is carried", function()
        local mgr = manager()
        mgr:setJTACInTransit("G1", {})
        assert.is_nil(mgr._claimedTargets.T)
    end)
end)

describe("a parachuted vehicle keeps its country (#424)", function()
    it("spawns under the country of its spawn data", function()
        local orig, used = ctld.utils.spawnFromDescriptor, nil
        ctld.utils.spawnFromDescriptor = function(_, country) used = country end
        local vs = setmetatable({}, CTLDVehicleSpawner)
        pcall(vs._spawnGroundUnit, vs, { groupName = "g", unitName = "u", vehicleType = "Truck",
                                         countryId = 71, coalitionId = RED }, PT, 0)
        ctld.utils.spawnFromDescriptor = orig
        assert.equals(71, used)
    end)
end)

describe("a halted ground JTAC resumes its route (#428)", function()
    local resumed, orig

    before_each(function()
        resumed = {}
        orig = { group = Group.getByName, go = trigger.action.groupContinueMoving, unit = Unit.getByName,
                 find = CTLDJTACDetector.findAllVisibleEnemies }
        Group.getByName = function(n) return { isExist = function() return true end, getName = function() return n end } end
        trigger.action.groupContinueMoving = function(g) resumed[#resumed + 1] = g:getName() end
        Unit.getByName = function() return { isExist = function() return true end } end
        CTLDJTACDetector.findAllVisibleEnemies = function() return {} end
    end)

    after_each(function()
        Group.getByName, trigger.action.groupContinueMoving = orig.group, orig.go
        Unit.getByName, CTLDJTACDetector.findAllVisibleEnemies = orig.unit, orig.find
    end)

    local function manager(jtacs)
        return setmetatable({ jtacs = jtacs, _claimedTargets = {} }, CTLDJTACManager)
    end

    it("once no other target is in sight, and only once", function()
        local mgr = manager({ G1 = { unitName = "J1", state = "idle", haltedGroup = "G1" } })
        mgr:_autoLaseLoop("G1", 0)
        mgr:_autoLaseLoop("G1", 1)
        assert.same({ "G1" }, resumed)
    end)

    it("on standby", function()
        local mgr = manager({ G1 = { unitName = "J1", state = "idle", haltedGroup = "G1", standbyMode = true } })
        mgr:_autoLaseLoop("G1", 0)
        assert.same({ "G1" }, resumed)
    end)

    it("not while another JTAC of the same group is still lasing", function()
        local mgr = manager({ G1 = { unitName = "J1", state = "idle", haltedGroup = "G" },
                              G2 = { unitName = "J2", haltedGroup = "G", currentTarget = {} } })
        mgr:_autoLaseLoop("G1", 0)
        assert.same({}, resumed)
    end)
end)

describe("crates of the other side (#422)", function()
    local function crate(side)
        return { coalition = side, position = PT, fromParachute = true, canBeUnpacked = true,
                 isOnGround = function() return true end, descriptor = { unit = "Truck" } }
    end

    local function manager()
        return setmetatable({ crates = { blue = crate(BLUE), red = crate(RED), placed = crate(0) } },
            CTLDCrateManager)
    end

    local function sides(list)
        local seen = {}
        for _, c in ipairs(list) do seen[#seen + 1] = c.coalition end
        table.sort(seen)
        return seen
    end

    it("are not offered to a transport; neutral ones are, to both", function()
        assert.same({ 0, BLUE }, sides(manager():getCratesInRange(PT, 50, BLUE)))
        assert.same({ 0, RED }, sides(manager():getCratesInRange(PT, 50, RED)))
    end)

    it("are all returned when no side is asked", function()
        assert.equals(3, #manager():getCratesInRange(PT, 50))
    end)
end)

describe("parachuted AA system crates (#423)", function()
    local orig, spawned

    before_each(function()
        orig, spawned = CTLDCrateAssemblyManager.getInstance, 0
        CTLDCrateAssemblyManager.getInstance = function()
            return { getTemplateForUnit = function(_, unit) return unit == "Hawk ln" and {} or nil end }
        end
    end)

    after_each(function() CTLDCrateAssemblyManager.getInstance = orig end)

    local function land(unit)
        local crate = { crateName = "c", coalition = BLUE, position = PT, fromParachute = true,
                        canBeUnpacked = true, isOnGround = function() return true end,
                        descriptor = { unit = unit, desc = unit } }
        local mgr = setmetatable({ crates = { c = crate }, unpackCrate = function() end,
            _spawnUnpacked = function() spawned = spawned + 1 return true, "g" end }, CTLDCrateManager)
        mgr:_checkAutoUnpack(crate)
    end

    it("stay crates, to be assembled", function()
        land("Hawk ln")
        assert.equals(0, spawned)
    end)

    it("other equipment is still unpacked on landing", function()
        land("Truck")
        assert.equals(1, spawned)
    end)
end)

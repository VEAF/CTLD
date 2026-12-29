---@diagnostic disable
-- tests/ci/functional/troop_march_spec.lua
-- FEAT-IMMOBILE-TYPES-MARCH (ADR 0031): during a march CTLD orders, an immobile unit is carried by its servant (the mortar)
-- or walks under a stand-in of the same name (the DCS JTAC type), and the group is rebuilt where it arrives or stops.
-- Driven through CTLDTroopManager:_orderDropped (a waypoint zone gives the destination) with a small fake DCS world: groups
-- whose units can move, die and be destroyed, a group rebuild under the same name (which, as in DCS, replaces the old
-- group), and the deaths DCS reports for a destroyed or replaced unit.
-- ============================================================

describe("a dropped group marches with its immobile units (ADR 0031)", function()

    local tm, groups, spawns, orders, queue, now, logs
    local saved
    local DEST = { x = 1000, y = 0, z = 0 }   -- the waypoint zone's centre
    local BLUE = 2

    -- ── the fake world ───────────────────────────────────────────
    local function report(unit) tm:onUnitDead({ initiator = unit }) end   -- DCS reports a destroyed unit as dead

    local makeGroup
    local function makeUnit(group, def)
        local u = { _name = def.name, _type = def.type, _p = { x = def.x, y = 0, z = def.z }, _alive = true, _group = group }
        u.getName     = function(self) return self._name end
        u.getTypeName = function(self) return self._type end
        u.getPoint    = function(self) return { x = self._p.x, y = 0, z = self._p.z } end
        u._hdg        = def.heading or 0
        u.getPosition = function(self)
            return { x = { x = math.cos(self._hdg), y = 0, z = math.sin(self._hdg) }, p = self:getPoint() }
        end
        u.isExist     = function(self) return self._alive end
        u.getLife     = function(self) return self._alive and 1 or 0 end
        u.getCountry  = function() return 2 end
        u.getCoalition = function() return BLUE end
        u.getGroup    = function(self) return self._group end
        u.destroy     = function(self)
            if not self._alive then return end
            report(self)                 -- as in DCS: the dead unit can still be read when its death is reported
            self._alive = false
        end
        return u
    end

    makeGroup = function(name, defs)
        local g = { _name = name, _units = {} }
        g.getName      = function(self) return self._name end
        g.getCoalition = function() return BLUE end
        g.getID        = function() return 77 end
        g.isExist      = function(self) return groups[self._name] == self end
        g.getUnits     = function(self)
            local alive = {}
            for _, u in ipairs(self._units) do if u._alive then alive[#alive + 1] = u end end
            return alive
        end
        g.getUnit      = function(self, i) return self:getUnits()[i] end
        g.getSize      = function(self) return #self:getUnits() end
        g.getController = function(self)
            return { setOption = function() end,
                     setTask = function(_, task) orders[#orders + 1] = { group = self, task = task } end }
        end
        g.destroy      = function(self)
            groups[self._name] = nil
            for _, u in ipairs(self._units) do u:destroy() end
        end
        for _, d in ipairs(defs) do g._units[#g._units + 1] = makeUnit(g, d) end
        groups[name] = g
        return g
    end

    local function unit(name)
        for _, g in pairs(groups) do
            for _, u in ipairs(g._units) do if u._name == name and u._alive then return u end end
        end
    end

    local function dropped(name, defs)
        local g = makeGroup(name, defs)
        table.insert(tm._droppedGroups[BLUE], name)
        tm._droppedTemplates[name] = { key = "k", name = name, weight = 400, total = 4 }
        tm._groupSkills[name] = "Good"   -- what CTLD records when a troop group appears (FEAT-TROOP-SKILL)
        return g
    end

    -- Runs every scheduled function due by `t`; a function that returns a time runs again then.
    local function runUntil(t)
        local guard = 0
        while true do
            guard = guard + 1
            assert(guard < 10000, "scheduler loop")
            local idx, best
            for i, s in ipairs(queue) do
                if s.t <= t and (not best or s.t < best.t) then idx, best = i, s end
            end
            if not idx then break end
            table.remove(queue, idx)
            now = best.t
            local nextT = best.fn(best.arg, now)
            if type(nextT) == "number" then queue[#queue + 1] = { fn = best.fn, arg = best.arg, t = nextT } end
        end
        now = t
    end

    local function moveAll(group, dx, dz)
        for _, u in ipairs(group._units) do
            if u._alive then u._p.x, u._p.z = u._p.x + dx, u._p.z + dz end
        end
    end

    local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

    local function logged(level, text)
        for _, l in ipairs(logs) do
            if l.level == level and string.find(l.text, text, 1, true) then return true end
        end
        return false
    end

    before_each(function()
        CTLDTroopManager._instance = nil
        CTLDJTACManager._instance  = nil
        CTLDZoneManager._instance  = nil
        EventDispatcher._instance  = nil
        groups, spawns, orders, queue, now, logs = {}, {}, {}, {}, 0, {}
        saved = {
            groupGet = Group.getByName, unitGet = Unit.getByName, addGroup = coalition.addGroup,
            schedule = timer.scheduleFunction, getTime = timer.getTime, log = ctld.utils.log, gs = ctld.gs,
            AI = rawget(_G, "AI"),
        }
        _G.AI = { Option = { Ground = {
            id  = { ALARM_STATE = 9, ROE = 0 },
            val = { ALARM_STATE = { AUTO = 0 }, ROE = { OPEN_FIRE = 2 } },
        } } }
        Group.getByName = function(n) return groups[n] end
        Unit.getByName  = function(n) return unit(n) end
        coalition.addGroup = function(countryId, _, data)
            local old = groups[data.name]
            local defs = {}
            for _, u in ipairs(data.units) do
                defs[#defs + 1] = { name = u.name, type = u.type, x = u.x, z = u.y, heading = u.heading }
            end
            spawns[#spawns + 1] = { country = countryId, data = data }
            -- As in DCS: a group of the same name is replaced; its units' deaths are reported while it still stands.
            if old then for _, u in ipairs(old._units) do u:destroy() end end
            return makeGroup(data.name, defs)
        end
        timer.scheduleFunction = function(fn, arg, t) queue[#queue + 1] = { fn = fn, arg = arg, t = t }; return #queue end
        timer.getTime = function() return now end
        ctld.utils.log = function(level, fmt, ...)
            local ok, text = pcall(string.format, fmt, ...)
            logs[#logs + 1] = { level = level, text = ok and text or fmt }
        end
        ctld.gs = function(k)
            if k == "maximumSearchDistance" then return 0 end
            if k == "maximumMoveDistance" then return 0 end
            return saved.gs(k)
        end
        tm = CTLDTroopManager.getInstance()
        CTLDZoneManager.getInstance().getWaypointZoneAt = function()
            return { zoneName = "WPZ_test", getCenter = function() return DEST end }
        end
    end)

    after_each(function()
        Group.getByName, Unit.getByName, coalition.addGroup = saved.groupGet, saved.unitGet, saved.addGroup
        timer.scheduleFunction, timer.getTime, ctld.utils.log, ctld.gs = saved.schedule, saved.getTime, saved.log, saved.gs
        _G.AI = saved.AI
        CTLDTroopManager._instance = nil
        CTLDZoneManager._instance  = nil
    end)

    local function mortarTeam(name)
        return dropped(name, {
            { name = name .. "-1", type = "2B11 mortar",    x = 0, z = 0 },
            { name = "SVNT-" .. name .. "-2", type = "Soldier M4 GRG", x = 1, z = 0 },
            { name = name .. "-3", type = "Soldier M4 GRG", x = 3, z = 0 },
        })
    end

    local function order(name) tm:_orderDropped(name, { x = 0, y = 0, z = 0 }, BLUE, nil) end

    -- ── ticket 01: the carried mortar ─────────────────────────────

    it("a group with no immobile unit marches as before: a route, no rebuild, nothing removed", function()
        dropped("Rifles", { { name = "Rifles-1", type = "Soldier M4 GRG", x = 0, z = 0 },
                            { name = "Rifles-2", type = "Soldier M249",   x = 1, z = 0 } })
        order("Rifles")
        runUntil(2)
        assert.equals(1, #orders)
        assert.equals(0, #spawns)
        assert.is_not_nil(unit("Rifles-1"))
        runUntil(200)
        assert.equals(0, #spawns)
    end)

    it("at departure the mortar leaves the field, carried, and the group gets its route", function()
        mortarTeam("Team")
        order("Team")
        runUntil(2)
        assert.is_nil(unit("Team-1"), "the mortar is off the field")
        assert.is_not_nil(unit("SVNT-Team-2"))
        assert.equals(1, #orders)
        assert.equals("Mission", orders[1].task.id)
        assert.is_true(logged("INFO", "Team"))
    end)

    it("the mortar's removal is not taken for a death: the group stays dropped and whole", function()
        mortarTeam("Team")
        order("Team")
        runUntil(2)
        assert.is_not_nil(groups["Team"])
        local found = false
        for _, n in ipairs(tm._droppedGroups[BLUE]) do if n == "Team" then found = true end end
        assert.is_true(found)
    end)

    it("a group of a mortar and its servant only is not removed as orphaned servants", function()
        dropped("Duo", { { name = "Duo-1", type = "2B11 mortar", x = 0, z = 0 },
                         { name = "SVNT-Duo-2", type = "Soldier M4 GRG", x = 1, z = 0 } })
        order("Duo")
        runUntil(2)
        assert.is_not_nil(groups["Duo"], "the servant still stands")
        assert.is_not_nil(unit("SVNT-Duo-2"))
    end)

    it("a carried mortar still counts as a troop (extraction mid-march)", function()
        local g = mortarTeam("Team")
        assert.equals(2, tm:_countLogicalUnits(g))
        order("Team")
        runUntil(2)
        assert.equals(2, tm:_countLogicalUnits(groups["Team"]), "mortar carried + rifleman")
    end)

    it("arrived within 50 m of the destination: the mortar is back 1 m from its servant", function()
        local g = mortarTeam("Team")
        order("Team")
        runUntil(2)
        moveAll(g, 980, 0)                                   -- 20 m short of the destination
        runUntil(8)
        local mortar = unit("Team-1")
        assert.is_not_nil(mortar, "the group is rebuilt with its mortar")
        assert.equals("2B11 mortar", mortar:getTypeName())
        assert.is_true(dist(mortar:getPoint(), unit("SVNT-Team-2"):getPoint()) <= 1.5)
        assert.is_true(logged("INFO", "rebuilt"))
    end)

    it("stopped 60 s without moving: rebuilt where it stands, and no new route", function()
        local g = mortarTeam("Team")
        order("Team")
        runUntil(2)
        moveAll(g, 300, 0)                                   -- walked 300 m, then stops (a fight)
        runUntil(40)
        assert.is_nil(unit("Team-1"), "still carried before 60 s")
        runUntil(80)
        local mortar = unit("Team-1")
        assert.is_not_nil(mortar)
        assert.is_true(dist(mortar:getPoint(), { x = 301, z = 0 }) <= 1.5)
        assert.equals(1, #orders, "no new route after the rebuild")
    end)

    it("a group still moving is not rebuilt", function()
        local g = mortarTeam("Team")
        order("Team")
        runUntil(2)
        for t = 7, 120, 5 do moveAll(g, 6, 0); runUntil(t) end
        assert.is_nil(unit("Team-1"))
        assert.equals(0, #spawns)
    end)

    it("a rebuild is not taken for deaths: the group stays dropped, the rifleman stays", function()
        local g = mortarTeam("Team")
        order("Team")
        runUntil(2)
        moveAll(g, 990, 0)
        runUntil(8)
        assert.is_not_nil(unit("Team-3"))
        local found = false
        for _, n in ipairs(tm._droppedGroups[BLUE]) do if n == "Team" then found = true end end
        assert.is_true(found)
    end)

    it("the servant killed on the way: the mortar comes back beside a surviving unit", function()
        local g = mortarTeam("Team")
        order("Team")
        runUntil(2)
        unit("SVNT-Team-2"):destroy()                       -- killed (DCS reports it)
        moveAll(g, 990, 0)
        runUntil(8)
        local mortar = unit("Team-1")
        assert.is_not_nil(mortar)
        assert.is_true(dist(mortar:getPoint(), unit("Team-3"):getPoint()) <= 1.5)
    end)

    it("the whole group killed on the way: nothing is rebuilt", function()
        mortarTeam("Team")
        order("Team")
        runUntil(2)
        unit("SVNT-Team-2"):destroy()
        unit("Team-3"):destroy()
        runUntil(100)
        assert.equals(0, #spawns)
        assert.is_nil(unit("Team-1"))
    end)

    -- ── ticket 02: the stand-in ───────────────────────────────────

    local function spotters(name)
        return dropped(name, {
            { name = "JTAC-" .. name .. "-1", type = "JTAC",           x = 0, z = 0 },
            { name = name .. "-2",           type = "Soldier M4 GRG", x = 2, z = 0 },
        })
    end

    it("at departure an immobile unit with no servant walks as its coalition's rifleman, under the same name", function()
        spotters("Spot")
        order("Spot")
        runUntil(2)
        local jtac = unit("JTAC-Spot-1")
        assert.is_not_nil(jtac, "the unit keeps its name")
        assert.equals("Soldier M4 GRG", jtac:getTypeName())
        assert.equals(1, #spawns)
        assert.equals(1, #orders)
        assert.equals(groups["Spot"], orders[1].group, "the route is given to the recreated group")
    end)

    it("at the end of the march it gets its own type back", function()
        local g = spotters("Spot")
        order("Spot")
        runUntil(2)
        moveAll(groups["Spot"], 990, 0)
        runUntil(8)
        assert.equals("JTAC", unit("JTAC-Spot-1"):getTypeName())
        assert.is_not_nil(g)
    end)

    it("the JTAC stays registered for the laser through both recreations", function()
        spotters("Spot")
        local jm = CTLDJTACManager.getInstance()
        jm.jtacs["JTAC-Spot-1"] = { unitName = "JTAC-Spot-1", stopLase = function() end, laserCode = 1688, codeImposed = true }
        order("Spot")
        runUntil(2)
        assert.is_not_nil(jm:getJTACByName("JTAC-Spot-1"), "still registered after the departure")
        moveAll(groups["Spot"], 990, 0)
        runUntil(8)
        assert.is_not_nil(jm:getJTACByName("JTAC-Spot-1"), "still registered after the arrival")
    end)

    -- #407: the laser spots belong to the replaced unit, so a lasing JTAC stops after each recreation.
    it("stops a lasing JTAC once its unit is recreated", function()
        spotters("Spot")
        local jm = CTLDJTACManager.getInstance()
        local jtac = { unitName = "JTAC-Spot-1", currentTarget = { unitName = "x" } }
        jm.jtacs["JTAC-Spot-1"] = jtac
        local stopped = {}
        jm._stopLaseAndPublish = function(_, j)
            stopped[#stopped + 1] = { alive = unit("JTAC-Spot-1") ~= nil, spawns = #spawns }
            j.currentTarget = nil
        end
        order("Spot")
        runUntil(2)
        assert.same({ { alive = true, spawns = 1 } }, stopped)
        jtac.currentTarget = { unitName = "x" }
        moveAll(groups["Spot"], 990, 0)
        runUntil(8)
        assert.same({ alive = true, spawns = 2 }, stopped[2])
    end)

    -- #406: DCS refusing the recreation must not lose what the group carries.
    it("keeps the carried mortar and tries again when the end of march recreation is refused", function()
        mortarTeam("Team")
        order("Team")
        runUntil(2)
        local addGroup = coalition.addGroup
        coalition.addGroup = function() return nil end
        moveAll(groups["Team"], 990, 0)
        runUntil(8)
        assert.is_nil(unit("Team-1"))
        assert.is_false(logged("INFO", "rebuilt with its immobile units"))
        assert.is_true(logged("WARN", "could not be rebuilt"))
        coalition.addGroup = addGroup
        runUntil(20)
        assert.is_not_nil(unit("Team-1"), "the mortar is back")
        assert.is_true(logged("INFO", "rebuilt with its immobile units"))
    end)

    it("leaves the lase alone while DCS refuses the recreation", function()
        spotters("Spot")
        local jm = CTLDJTACManager.getInstance()
        jm.jtacs["JTAC-Spot-1"] = { unitName = "JTAC-Spot-1", currentTarget = { unitName = "x" } }
        local stopped = 0
        jm._stopLaseAndPublish = function() stopped = stopped + 1 end
        coalition.addGroup = function() return nil end
        order("Spot")
        runUntil(2)
        assert.equals(0, stopped)
    end)

    it("a group with a mortar and an immobile JTAC gets both treatments in one march", function()
        dropped("Mix", {
            { name = "Mix-1", type = "2B11 mortar", x = 0, z = 0 },
            { name = "SVNT-Mix-2", type = "Soldier M4 GRG", x = 1, z = 0 },
            { name = "JTAC-Mix-3", type = "JTAC", x = 3, z = 0 },
        })
        order("Mix")
        runUntil(2)
        assert.is_nil(unit("Mix-1"))
        assert.equals("Soldier M4 GRG", unit("JTAC-Mix-3"):getTypeName())
        moveAll(groups["Mix"], 990, 0)
        runUntil(8)
        assert.equals("2B11 mortar", unit("Mix-1"):getTypeName())
        assert.equals("JTAC", unit("JTAC-Mix-3"):getTypeName())
        assert.is_true(dist(unit("Mix-1"):getPoint(), unit("SVNT-Mix-2"):getPoint()) <= 1.5)
    end)

    it("a destroyed mortar DCS still lists in the same instant is not put back by the departure rebuild", function()
        -- Seen in game (ticket 04): the mortar removed at departure was still among the group's units when the stand-in
        -- rebuild ran in the same instant, and came back on the field.
        dropped("Mix", {
            { name = "Mix-1", type = "2B11 mortar", x = 0, z = 0 },
            { name = "SVNT-Mix-2", type = "Soldier M4 GRG", x = 1, z = 0 },
            { name = "JTAC-Mix-3", type = "JTAC", x = 3, z = 0 },
        })
        local mortar = unit("Mix-1")
        mortar.destroy = function(self) report(self) end    -- still listed until the next frame
        order("Mix")
        runUntil(2)
        assert.is_nil(unit("Mix-1"), "the mortar is off the field")
        assert.equals("Soldier M4 GRG", unit("JTAC-Mix-3"):getTypeName())
    end)

    it("a recreated group keeps each unit's heading; the mortar takes its servant's", function()
        dropped("Team", {
            { name = "Team-1", type = "2B11 mortar",    x = 0, z = 0, heading = 0.2 },
            { name = "SVNT-Team-2", type = "Soldier M4 GRG", x = 1, z = 0, heading = 1.1 },
            { name = "Team-3", type = "Soldier M4 GRG", x = 3, z = 0, heading = 2.5 },
        })
        order("Team")
        runUntil(2)
        moveAll(groups["Team"], 990, 0)
        runUntil(8)
        local function hdg(n) local x = unit(n):getPosition().x; return math.atan2(x.z, x.x) end
        assert.is_true(math.abs(hdg("SVNT-Team-2") - 1.1) < 1e-6)
        assert.is_true(math.abs(hdg("Team-3") - 2.5) < 1e-6)
        assert.is_true(math.abs(hdg("Team-1") - 1.1) < 1e-6, "the mortar faces its servant's way")
    end)

    it("a recreated group's units get the skill the group was given when it appeared (FEAT-TROOP-SKILL)", function()
        mortarTeam("Team")
        tm:setTroopSkill("Average")                   -- a later change concerns the groups to come, not this one
        order("Team")
        runUntil(2)
        moveAll(groups["Team"], 990, 0)
        runUntil(8)
        assert.equals(1, #spawns)
        for _, u in ipairs(spawns[1].data.units) do assert.equals("Good", u.skill, u.name) end
    end)

    it("works for every route CTLD gives: a template's drop order too", function()
        mortarTeam("Team")
        CTLDZoneManager.getInstance().getNearestWaypointZone = function()
            return { zoneName = "WPZ_test", getCenter = function() return DEST end }
        end
        tm:_orderDropped("Team", { x = 0, y = 0, z = 0 }, BLUE, "zoneOnly")
        runUntil(2)
        assert.is_nil(unit("Team-1"))
        assert.equals(1, #orders)
    end)

end)

---@diagnostic disable
-- tests/ci/functional/parachute_animated_spec.lua
-- FEAT-PARASIM-PARADROP ticket 01 (ADR 0030): a pilot's troop parachute is handed to the ParaSimNative mod when it is
-- usable (present, version 0.3 or more, ready), and CTLD acts on its signal; otherwise the virtual troops parachute
-- runs as before. ParaSimNative is replaced by a double of its 0.3.0 contract (its docs/INTEGRATION.md): the double
-- records what CTLD hands over and lets the test play the signal.
-- ============================================================

local function resetAll()
    CTLDPlayerManager._instance  = nil
    ctld.MenuManager._instance   = nil
    EventDispatcher._instance    = nil
    CTLDDCSEventBridge._instance = nil
    CTLDZoneManager._instance    = nil
    CTLDTroopManager._instance   = nil
    CTLDVehicleSpawner._instance = nil
    CTLDCrateManager._instance   = nil
    CTLDBeaconManager._instance  = nil
    CTLDReconManager._instance   = nil
    CTLDJTACManager._instance    = nil
    CTLDParaSim.reset()   -- REFACTOR-PARASIM-MODULE: the readiness cache lives in the module, not on the troop manager
end

describe("animated troop parachute (ParaSimNative)", function()

    local tm, paraSim
    local saved
    local spawned, messages, logs, deployed, landed, lased, ordered
    local units      -- [unit name] = true for the units of a rebuilt group (what Unit.getByName finds)
    local AIRCRAFT = "Hercules-1"
    local PLAYER   = { unitName = "UH-1H-1", groupId = 9901, groupName = "G", coalition = 2 }
    local mockTransport = {
        getPoint    = function() return { x = 0, y = 200, z = 0 } end,
        getVelocity = function() return { x = 60, y = 0, z = 0 } end,
        getName     = function() return AIRCRAFT end,
    }

    -- A double of ParaSimNative 0.3.0: dropGroup records each call, or refuses when `refuse` is set.
    local function newParaSim(version)
        local d = { version = version or "0.3.0", DESCENT_RATE = 4.3, calls = {}, readyAnswer = { true } }
        d.ready = function() return unpack(d.readyAnswer) end
        d.dropGroup = function(aircraftUnitName, group, opts)
            if d.refuse then return nil, d.refuse end
            table.insert(d.calls, { aircraft = aircraftUnitName, group = group, opts = opts })
            return { id = #d.calls }
        end
        return d
    end

    -- The signal of the last drop: every unit that had to jump landed, unless `lostNames` says otherwise.
    local function signal(call, lostNames)
        lostNames = lostNames or {}
        local result = { groupName = call.group.name, units = {}, points = {}, landed = 0, lost = 0, refused = 0,
                         aircraftUnitName = call.aircraft, dropId = 1, duration = 60 }
        for i, u in ipairs(call.group.units) do
            if lostNames[u.name] then
                result.lost = result.lost + 1
            else
                table.insert(result.units, u.name)
                result.points[u.name] = { x = 100 + i, y = 10, z = 200 + i }
                units[u.name] = true
                if not u.besidePrevious then result.landed = result.landed + 1 end
            end
        end
        if #result.units > 0 then
            result.group = { getName = function() return call.group.name end, isExist = function() return true end }
        end
        call.opts.onGroupLanded(result)
        return result
    end

    local function template(tmpl)
        tm:_registerOneTemplate(tmpl)
        return tmpl
    end

    -- `skill`: the level an extracted group carries aboard (nil for a group boarded from a pickup zone).
    local function load(tmpl, jtacSlots, skill)
        tm._inTransit[PLAYER.unitName] = tm._inTransit[PLAYER.unitName] or {}
        table.insert(tm._inTransit[PLAYER.unitName], CTLDTroopGroup:new({
            templateName = tmpl.name, templateKey = tmpl._dbKey, unitTotal = tmpl.total, weight = 100 * tmpl.total,
            coalitionId = 2, countryId = 2, _jtacUnits = jtacSlots or {}, skill = skill,
        }))
    end

    local function drop() tm:parachuteTroops(mockTransport, PLAYER) end

    local function infoLines(needle)
        local n = 0
        for _, l in ipairs(logs) do
            if l.level == "INFO" and l.text:find(needle, 1, true) then n = n + 1 end
        end
        return n
    end

    before_each(function()
        resetAll()
        saved = {
            gs = ctld.gs, height = land.getHeight, schedule = timer.scheduleFunction, addGroup = coalition.addGroup,
            groupGet = Group.getByName, unitGet = Unit.getByName, out = trigger.action.outTextForGroup,
            log = ctld.utils.log, paraSim = rawget(_G, "ParaSimNative"),
        }
        spawned, messages, logs, deployed, landed, lased, ordered, units = {}, {}, {}, {}, {}, {}, {}, {}
        ctld.gs = function(k)
            if k == "parachuteMinAltitudeTroops" then return 50 end
            if k == "parachuteDescentRateTroops" then return 100 end
            if k == "parachuteInertiaFactor" then return 0.0 end
            if k == "parachuteLateralDriftMin" then return 5 end
            if k == "parachuteLateralDriftMax" then return 10 end
            if k == "maximumSearchDistance" or k == "maximumMoveDistance" then return 0 end
            return saved.gs(k)
        end
        land.getHeight = function() return 10 end                            -- AGL = 190 m
        CTLDZoneManager.getInstance()
        timer.scheduleFunction = function(fn, arg, t) fn(arg, t) return 0 end
        coalition.addGroup = function(_, _, data)
            spawned[data.name] = data
            return { getName = function() return data.name end }
        end
        Group.getByName = function(name)
            if spawned[name] then
                return { getName = function() return name end, isExist = function() return true end,
                         getUnits = function() return {} end }
            end
            return saved.groupGet(name)
        end
        Unit.getByName = function(name)
            if units[name] then return { getName = function() return name end, isExist = function() return true end } end
            return saved.unitGet(name)
        end
        trigger.action.outTextForGroup = function(_, text) table.insert(messages, text) end
        ctld.utils.log = function(level, fmt, ...)
            local ok, text = pcall(string.format, fmt, ...)
            table.insert(logs, { level = level, text = ok and text or fmt })
        end
        tm = CTLDTroopManager.getInstance()
        tm._droppedGroups[2] = {}
        local jm = CTLDJTACManager.getInstance()
        saved.lase = jm.startLaseTroopUnit
        jm.startLaseTroopUnit = function(_, unitName) table.insert(lased, unitName) end
        saved.orderDropped = tm._orderDropped
        tm._orderDropped = function(_, grpName, pt, _coalition, dropOrder)
            table.insert(ordered, { group = grpName, point = pt, dropOrder = dropOrder })
        end
        local ed = EventDispatcher.getInstance()
        ed:subscribe("OnTroopsDeployed", function(p) table.insert(deployed, p) end)
        ed:subscribe("OnTroopsParachuteLanded", function(p) table.insert(landed, p) end)
        paraSim = newParaSim()
        _G.ParaSimNative = paraSim
    end)

    after_each(function()
        ctld.gs, land.getHeight, timer.scheduleFunction = saved.gs, saved.height, saved.schedule
        coalition.addGroup, Group.getByName, Unit.getByName = saved.addGroup, saved.groupGet, saved.unitGet
        trigger.action.outTextForGroup, ctld.utils.log = saved.out, saved.log
        CTLDJTACManager.getInstance().startLaseTroopUnit = saved.lase
        _G.ParaSimNative = saved.paraSim
        resetAll()
    end)

    describe("with ParaSimNative usable", function()

        it("hands the group over as it was boarded, and spawns nothing itself", function()
            local tmpl = template({ name = "PSN Mix", inf = 2, mortar = 1, jtac = 1 })
            load(tmpl)
            drop()
            assert.equals(1, #paraSim.calls)
            local call = paraSim.calls[1]
            assert.equals(AIRCRAFT, call.aircraft)
            assert.is_not_nil(call.group.name:match("^TroopGrp_PSN_Mix%-%d+$"), call.group.name)  -- as landed (#363)
            assert.equals(2, call.group.countryId)
            local u = call.group.units                                         -- inf, inf, mortar, servant, JTAC
            assert.equals(5, #u)
            for _, unit in ipairs(u) do
                assert.is_string(unit.type)
                assert.is_string(unit.name)
            end
            assert.equals("2B11 mortar", u[3].type)
            for i, role in ipairs({ "INF", "INF", "MORTAR", "SVNT", "JTAC" }) do               -- as landed (#363)
                assert.is_not_nil(u[i].name:match("^" .. role .. "%-%d+$"), u[i].name)
            end
            assert.is_not_nil(u[4].name:match("^SVNT%-"))
            assert.is_true(u[4].besidePrevious)
            assert.is_not_nil(u[5].name:match("^JTAC%-"))
            assert.is_falsy(u[1].besidePrevious or u[2].besidePrevious or u[3].besidePrevious or u[5].besidePrevious)
            assert.is_nil(next(spawned))                                      -- ParaSim creates the group, not CTLD
        end)

        it("reports that the group left the hold (#385)", function()
            load(template({ name = "PSN Ret", inf = 2 }))
            assert.is_true(tm:parachuteTroops(mockTransport, PLAYER))
        end)

        it("hands over the same unit types as the virtual troops parachute lands", function()
            local tmpl = template({ name = "PSN Types", inf = 2, mg = 1, at = 1 })
            _G.ParaSimNative = nil
            load(tmpl)
            drop()                                                              -- virtual: spawned by CTLD
            local virtualTypes = {}
            for _, g in pairs(spawned) do for _, unit in ipairs(g.units) do table.insert(virtualTypes, unit.type) end end
            _G.ParaSimNative = paraSim
            load(tmpl)
            drop()
            local handedTypes = {}
            for _, unit in ipairs(paraSim.calls[1].group.units) do table.insert(handedTypes, unit.type) end
            assert.same(virtualTypes, handedTypes)
        end)

        it("takes the group out of the hold and publishes the deployment", function()
            load(template({ name = "PSN Hold", inf = 2 }))
            drop()
            assert.is_nil(tm._inTransit[PLAYER.unitName])
            assert.equals(1, #deployed)
            assert.equals("parachute", deployed[1].trigger)
        end)

        it("announces the descent time with ParaSim's descent rate", function()
            load(template({ name = "PSN Time", inf = 2 }))
            drop()
            local found = false
            for _, m in ipairs(messages) do
                if m:find("~44s", 1, true) then found = true end                 -- 190 m / 4.3 m/s
            end
            assert.is_true(found)
        end)

        it("does on the ground, at the signal, what the virtual parachute does", function()
            local tmpl = template({ name = "PSN Ground", inf = 1, jtac = 1 })
            load(tmpl, { [tmpl.name .. "_u2"] = true })
            drop()
            local call = paraSim.calls[1]
            assert.equals(0, #landed)                                          -- nothing before the signal
            local result = signal(call)
            local groupName = call.group.name
            local registered = false
            for _, n in ipairs(tm._droppedGroups[2]) do if n == groupName then registered = true end end
            assert.is_true(registered)
            assert.equals("PSN Ground", tm._droppedTemplates[groupName].name)
            assert.same({ call.group.units[2].name }, lased)                    -- the JTAC, found by its name
            assert.equals(1, #ordered)
            assert.equals(groupName, ordered[1].group)
            assert.same(result.points[call.group.units[1].name], ordered[1].point)
            assert.equals(1, #landed)
            assert.equals(result.group, landed[1].spawnedGroup)
            assert.equals(2, #landed[1].positions)
        end)

        it("orders the landed group by its template's drop order (FEAT-TROOP-DROP-ORDER)", function()
            local tmpl = template({ name = "PSN Order", inf = 2 })
            load(tmpl)
            tm._inTransit[PLAYER.unitName][1].dropOrder = "enemyOnly"
            drop()
            signal(paraSim.calls[1])
            assert.equals(1, #ordered)
            assert.equals("enemyOnly", ordered[1].dropOrder)
        end)

        it("lases only with a JTAC the boarded group still has, as the virtual parachute does", function()
            local tmpl = template({ name = "PSN Dead JTAC", inf = 1, jtac = 1 })
            load(tmpl, {})                                                     -- its JTAC was lost before boarding
            drop()
            signal(paraSim.calls[1])
            assert.same({}, lased)
        end)

        -- #410: a group picked up in the field names its JTAC as DCS did, not by logical slot.
        it("lases with the JTAC of a group picked up in the field", function()
            local tmpl = template({ name = "PSN Field JTAC", inf = 1, jtac = 1 })
            load(tmpl, { ["JTAC-42"] = true })
            drop()
            signal(paraSim.calls[1])
            assert.equals(1, #lased)
            assert.is_not_nil(lased[1]:match("^JTAC%-%d+$"), lased[1])
        end)

        -- #405: a soldier killed on the way down is "lost", not "refused": the pilot is told all the same.
        it("tells the pilot the troops were lost when they died on the way down", function()
            load(template({ name = "PSN Killed", inf = 2 }))
            drop()
            local call = paraSim.calls[1]
            call.opts.onGroupLanded({ groupName = call.group.name, units = {}, points = {}, landed = 0, lost = 2,
                                      refused = 0, aircraftUnitName = AIRCRAFT, dropId = 1, duration = 1 })
            local told = false
            for _, m in ipairs(messages) do
                if m == ctld.tr("Parachute drop failed: troops lost.") then told = true end
            end
            assert.is_true(told)
        end)

        it("tells the pilot the troops were lost when nothing reached the ground", function()
            load(template({ name = "PSN Lost", inf = 2 }))
            drop()
            local call = paraSim.calls[1]
            call.opts.onGroupLanded({ groupName = call.group.name, units = {}, points = {}, landed = 0, lost = 0,
                                      refused = 2, aircraftUnitName = AIRCRAFT, dropId = 1, duration = 1 })
            local told, warned = false, false
            for _, m in ipairs(messages) do
                if m == ctld.tr("Parachute drop failed: troops lost.") then told = true end
            end
            for _, l in ipairs(logs) do if l.level == "WARN" and l.text:find(call.group.name, 1, true) then warned = true end end
            assert.is_true(told)
            assert.is_true(warned)
            assert.equals(0, #tm._droppedGroups[2])
            assert.equals(0, #landed)
        end)

        it("keeps a positive answer for the rest of the mission", function()
            load(template({ name = "PSN Cache", inf = 2 }))
            load(template({ name = "PSN Cache 2", inf = 2 }))
            drop()
            paraSim.readyAnswer = { false, "native module gone" }
            drop()
            assert.equals(2, #paraSim.calls)
        end)
    end)

    describe("falls back to the virtual troops parachute", function()

        local function droppedVirtually()
            local n = 0
            for _ in pairs(spawned) do n = n + 1 end
            return n == 1 and #paraSim.calls == 0
        end

        it("when ParaSimNative is absent", function()
            _G.ParaSimNative = nil
            load(template({ name = "PSN Absent", inf = 2 }))
            drop()
            assert.is_true(droppedVirtually())
            assert.equals(1, infoLines("not installed"))
        end)

        it("when its version is older than 0.3", function()
            _G.ParaSimNative = newParaSim("0.2.0")
            paraSim = _G.ParaSimNative
            load(template({ name = "PSN Old", inf = 2 }))
            drop()
            assert.is_true(droppedVirtually())
            assert.equals(1, infoLines("0.2.0"))
        end)

        it("when it is not ready", function()
            paraSim.readyAnswer = { false, "engine function not found" }
            load(template({ name = "PSN Not Ready", inf = 2 }))
            drop()
            assert.is_true(droppedVirtually())
            assert.equals(1, infoLines("engine function not found"))
        end)

        it("when it refuses the call, without losing the group", function()
            paraSim.refuse = "a group named PSN Refused-1 already exists"
            load(template({ name = "PSN Refused", inf = 2 }))
            drop()
            assert.is_true(droppedVirtually())
            assert.equals(1, infoLines("already exists"))
            assert.is_nil(tm._inTransit[PLAYER.unitName])                       -- dropped virtually, not kept nor lost
        end)

        it("reports that the group left the hold when it refuses the call (#385)", function()
            paraSim.refuse = "a group named PSN Refused Ret-1 already exists"
            load(template({ name = "PSN Refused Ret", inf = 2 }))
            assert.is_true(tm:parachuteTroops(mockTransport, PLAYER))
        end)

        it("when its drop call raises an error, without losing the group", function()
            paraSim.dropGroup = function() error("engine module crashed") end
            load(template({ name = "PSN Raises", inf = 2 }))
            drop()
            local n = 0
            for _ in pairs(spawned) do n = n + 1 end
            assert.equals(1, n)
            assert.equals(1, infoLines("engine module crashed"))
        end)

        it("and says why once per mission, not once per drop", function()
            _G.ParaSimNative = nil
            load(template({ name = "PSN Once", inf = 2 }))
            load(template({ name = "PSN Once 2", inf = 2 }))
            drop()
            drop()
            assert.equals(1, infoLines("not installed"))
        end)

        it("and checks again at the next drop: a mod that appears later is used", function()
            _G.ParaSimNative = nil
            load(template({ name = "PSN Later", inf = 2 }))
            load(template({ name = "PSN Later 2", inf = 2 }))
            drop()
            _G.ParaSimNative = paraSim
            drop()
            assert.equals(1, #paraSim.calls)
        end)
    end)

    -- FEAT-TROOP-SKILL: parachuted troops get the troopSkill level, instead of a level DCS draws for each soldier.
    describe("the skill of the parachuted troops", function()

        local function withTroopSkill(skill)
            local gs = ctld.gs
            ctld.gs = function(k)
                if k == "troopSkill" then return skill end
                return gs(k)
            end
        end

        it("is handed to ParaSimNative for every unit, servant included", function()
            withTroopSkill("Good")
            load(template({ name = "PSN Skill", inf = 2, mortar = 1 }))
            drop()
            for _, unit in ipairs(paraSim.calls[1].group.units) do assert.equals("Good", unit.skill, unit.name) end
        end)

        it("Random is handed to ParaSimNative as is", function()
            withTroopSkill("Random")
            load(template({ name = "PSN Skill Random", inf = 2 }))
            drop()
            for _, unit in ipairs(paraSim.calls[1].group.units) do assert.equals("Random", unit.skill, unit.name) end
        end)

        it("is given to every unit the virtual troops parachute spawns", function()
            withTroopSkill("Average")
            _G.ParaSimNative = nil
            load(template({ name = "PSN Skill Virtual", inf = 2, mortar = 1 }))
            drop()
            local n = 0
            for _, g in pairs(spawned) do
                for _, unit in ipairs(g.units) do
                    n = n + 1
                    assert.equals("Average", unit.skill, unit.name)
                end
            end
            assert.equals(4, n)
        end)

        it("is the level an extracted group carries aboard, handed to ParaSimNative (ticket 02)", function()
            withTroopSkill("Good")
            load(template({ name = "PSN Skill Extracted", inf = 2 }), nil, "High")
            drop()
            for _, unit in ipairs(paraSim.calls[1].group.units) do assert.equals("High", unit.skill, unit.name) end
        end)

        it("is the level an extracted group carries aboard, for the virtual troops parachute (ticket 02)", function()
            withTroopSkill("Good")
            _G.ParaSimNative = nil
            load(template({ name = "PSN Skill Extracted V", inf = 2 }), nil, "High")
            drop()
            for _, g in pairs(spawned) do
                for _, unit in ipairs(g.units) do assert.equals("High", unit.skill, unit.name) end
            end
        end)

        it("is recorded for the group ParaSimNative rebuilds, as given at the drop (ticket 02)", function()
            withTroopSkill("Good")
            load(template({ name = "PSN Skill Kept", inf = 2 }))
            drop()
            tm:setTroopSkill("Average")                                       -- while the soldiers are under canopy
            local call = paraSim.calls[1]
            signal(call)
            assert.equals("Good", tm._groupSkills[call.group.name])
        end)

        it("is recorded for the group the virtual troops parachute lands (ticket 02)", function()
            withTroopSkill("Good")
            _G.ParaSimNative = nil
            load(template({ name = "PSN Skill Kept V", inf = 2 }))
            drop()
            local name = next(spawned)
            assert.equals("Good", tm._groupSkills[name])
        end)

        it("is Excellent with the catalogue's default", function()
            _G.ParaSimNative = nil
            load(template({ name = "PSN Skill Default", inf = 2 }))
            drop()
            for _, g in pairs(spawned) do
                for _, unit in ipairs(g.units) do assert.equals("Excellent", unit.skill, unit.name) end
            end
        end)
    end)
end)

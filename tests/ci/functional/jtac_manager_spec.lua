---@diagnostic disable
-- tests/functional/jtac_manager_spec.lua
-- busted specs for CTLDJTACManager
-- Reference: live_tests/functional/F-037, F-038, F-039, F-040
-- ============================================================

-- Ensure notifyCoalition stub exists
ctld.notifyCoalition = ctld.notifyCoalition or function() end

-- Helper: build a mock ground infantry group
local function makeMockGroup(name, unitName)
    local mockUnit = {
        _desc = { attributes = { Infantry = true } },
        getName      = function(self) return unitName end,
        getID        = function(self) return 9901 end,
        getTypeName  = function(self) return "Soldier M4 GRG" end,
        getPoint     = function(self) return { x=0, y=0, z=0 } end,
        getDesc      = function(self) return self._desc end,
    }
    return {
        _name  = name,
        _coa   = coalition.side.BLUE,
        getName       = function(self) return self._name end,
        getID         = function(self) return 9900 end,
        getCoalition  = function(self) return self._coa end,
        getUnits      = function(self) return { mockUnit } end,
        getUnit       = function(self, _) return mockUnit end,
        getController = function(self) return nil end,
        isExist       = function(self) return true end,
    }
end

describe("CTLDJTACManager", function()

    local mgr
    local _origGetByName

    before_each(function()
        CTLDJTACManager._instance = nil
        EventDispatcher._instance = nil
        _origGetByName = Group.getByName
        mgr = CTLDJTACManager.get()
    end)

    after_each(function()
        Group.getByName = _origGetByName
    end)

    -- ── F-037 : spawnJTAC ─────────────────────────────────────────
    describe("F-037 — spawnJTAC + OnJTACSpawned", function()

        it("spawnJTAC on unknown group → nil", function()
            assert.is_nil(mgr:spawnJTAC("NonExistentGroup", nil, nil))
        end)

        it("spawnJTAC with mock group → non-nil JTAC", function()
            local grp = makeMockGroup("JTAC_Grp_037", "JTAC_Unit_037")
            Group.getByName = function(n)
                if n == "JTAC_Grp_037" then return grp end
                return _origGetByName(n)
            end
            local jtac = mgr:spawnJTAC("JTAC_Grp_037", { laserCode=1200, smokeEnabled=false, lockMode="vehicle" }, nil)
            assert.is_not_nil(jtac)
        end)

        it("spawnJTAC → laserCode set correctly", function()
            local grp = makeMockGroup("JTAC_Grp_037b", "JTAC_Unit_037b")
            Group.getByName = function(n)
                if n == "JTAC_Grp_037b" then return grp end
                return _origGetByName(n)
            end
            local jtac = mgr:spawnJTAC("JTAC_Grp_037b", { laserCode=1200, smokeEnabled=false, lockMode="vehicle" }, nil)
            assert.equals(1200, jtac.laserCode)
        end)

        it("spawnJTAC → initial state IDLE", function()
            local grp = makeMockGroup("JTAC_Grp_037c", "JTAC_Unit_037c")
            Group.getByName = function(n)
                if n == "JTAC_Grp_037c" then return grp end
                return _origGetByName(n)
            end
            local jtac = mgr:spawnJTAC("JTAC_Grp_037c", { laserCode=1201, smokeEnabled=false, lockMode="all" }, nil)
            assert.equals(CTLDJTAC.STATE.IDLE, jtac.state)
        end)

        it("spawnJTAC publishes OnJTACSpawned with correct laserCode", function()
            local grp = makeMockGroup("JTAC_Grp_037d", "JTAC_Unit_037d")
            Group.getByName = function(n)
                if n == "JTAC_Grp_037d" then return grp end
                return _origGetByName(n)
            end
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACSpawned", function(p) received = p end)
            mgr:spawnJTAC("JTAC_Grp_037d", { laserCode=1202, smokeEnabled=false, lockMode="all" }, nil)
            assert.is_not_nil(received)
            assert.equals(1202, received.laserCode)
        end)

        it("getJTACByName returns the spawned JTAC", function()
            local grp = makeMockGroup("JTAC_Grp_037e", "JTAC_Unit_037e")
            Group.getByName = function(n)
                if n == "JTAC_Grp_037e" then return grp end
                return _origGetByName(n)
            end
            local jtac = mgr:spawnJTAC("JTAC_Grp_037e", { laserCode=1203, smokeEnabled=false, lockMode="all" }, nil)
            assert.equals(jtac, mgr:getJTACByName("JTAC_Grp_037e"))
        end)

        it("markPendingJTAC / _isPendingJTAC / _clearPendingJTAC lifecycle", function()
            mgr:markPendingJTAC("PendingGroup")
            assert.is_true(mgr:_isPendingJTAC("PendingGroup"))
            mgr:_clearPendingJTAC("PendingGroup")
            assert.is_false(mgr:_isPendingJTAC("PendingGroup"))
        end)

    end)

    -- ── F-038 : setJTACInTransit ──────────────────────────────────
    describe("F-038 — setJTACInTransit", function()

        local jtac
        local mockSpot = { setPoint=function()end, destroy=function()end }
        local transport = { unitName="uh1-1", playerName="Pilot" }

        before_each(function()
            jtac = CTLDJTAC:new({
                groupName    = "JTAC_Transit_038",
                laserCode    = 1300,
                isFlying     = false,
                isInfantry   = true,
                coalitionId  = coalition.side.BLUE,
                smokeEnabled = false,
                lockMode     = "all",
            })
            jtac:startLase({ unitName="T-72", unitType="T-72B", unitId=1, position={x=0,y=0,z=0} }, mockSpot, mockSpot)
            mgr.jtacs["JTAC_Transit_038"] = jtac
        end)

        it("JTAC is LASING before transit", function()
            assert.equals(CTLDJTAC.STATE.LASING, jtac.state)
        end)

        it("setJTACInTransit → state IN_TRANSIT", function()
            mgr:setJTACInTransit("JTAC_Transit_038", transport)
            assert.equals(CTLDJTAC.STATE.IN_TRANSIT, jtac.state)
        end)

        it("setJTACInTransit → currentTarget nil", function()
            mgr:setJTACInTransit("JTAC_Transit_038", transport)
            assert.is_nil(jtac.currentTarget)
        end)

        it("setJTACInTransit publishes OnJTACInTransit with correct payload", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACInTransit", function(p) received = p end)
            mgr:setJTACInTransit("JTAC_Transit_038", transport)
            assert.is_not_nil(received)
            assert.equals("JTAC_Transit_038", received.jtac.groupName)
            assert.equals("uh1-1", received.transport.unitName)
        end)

        it("guard: DEAD JTAC → no OnJTACInTransit event", function()
            local jtac2 = CTLDJTAC:new({ groupName="JTAC_Dead_038", laserCode=1400,
                isFlying=false, isInfantry=true, coalitionId=coalition.side.BLUE,
                smokeEnabled=false, lockMode="all" })
            jtac2.state = CTLDJTAC.STATE.DEAD
            mgr.jtacs["JTAC_Dead_038"] = jtac2
            local fired = false
            EventDispatcher.getInstance():subscribe("OnJTACInTransit", function() fired = true end)
            mgr:setJTACInTransit("JTAC_Dead_038", transport)
            assert.is_false(fired)
        end)

        it("guard: unknown group → no OnJTACInTransit event", function()
            local fired = false
            EventDispatcher.getInstance():subscribe("OnJTACInTransit", function() fired = true end)
            mgr:setJTACInTransit("JTAC_Unknown_038", transport)
            assert.is_false(fired)
        end)

    end)

    -- ── F-039 : requestSmoke ──────────────────────────────────────
    describe("F-039 — requestSmoke", function()

        local jtac
        local targetPos = { x=500, y=10, z=800 }
        local mockSpot  = { setPoint=function()end, destroy=function()end }

        before_each(function()
            CTLDConfig.get().settings["JTAC_smokeMarginOfError"] = 0
            CTLDConfig.get().settings["JTAC_smokeOffset_y"]      = 2
            jtac = CTLDJTAC:new({
                groupName    = "JTAC_Smoke_039",
                laserCode    = 1111,
                isFlying     = false,
                isInfantry   = true,
                coalitionId  = coalition.side.BLUE,
                smokeEnabled = true,
                smokeColor   = trigger.smokeColor.Red,
                lockMode     = "all",
            })
            jtac:startLase({ unitName="T-55", unitType="T-55", unitId=42, position=targetPos }, mockSpot, mockSpot)
            mgr.jtacs["JTAC_Smoke_039"] = jtac
        end)

        it("requestSmoke publishes OnJTACSmokeTarget", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function(p) received = p end)
            mgr:requestSmoke("JTAC_Smoke_039")
            assert.is_not_nil(received)
        end)

        it("payload.jtac.groupName correct", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function(p) received = p end)
            mgr:requestSmoke("JTAC_Smoke_039")
            assert.equals("JTAC_Smoke_039", received.jtac.groupName)
        end)

        it("payload.smokeColor == Red", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function(p) received = p end)
            mgr:requestSmoke("JTAC_Smoke_039")
            assert.equals(trigger.smokeColor.Red, received.smokeColor)
        end)

        it("smokePos.x == targetPos.x (margin=0)", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function(p) received = p end)
            mgr:requestSmoke("JTAC_Smoke_039")
            assert.equals(targetPos.x, received.smokePosition.x)
        end)

        it("smokePos.y == targetPos.y + offset (2m)", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function(p) received = p end)
            mgr:requestSmoke("JTAC_Smoke_039")
            assert.equals(targetPos.y + 2, received.smokePosition.y)
        end)

        it("guard: no active target → no event", function()
            local jtac2 = CTLDJTAC:new({ groupName="JTAC_NoTarget_039", laserCode=1222,
                isFlying=false, isInfantry=true, coalitionId=coalition.side.BLUE,
                smokeEnabled=true, lockMode="all" })
            mgr.jtacs["JTAC_NoTarget_039"] = jtac2
            local fired = false
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function() fired = true end)
            mgr:requestSmoke("JTAC_NoTarget_039")
            assert.is_false(fired)
        end)

        it("guard: unknown JTAC → no event", function()
            local fired = false
            EventDispatcher.getInstance():subscribe("OnJTACSmokeTarget", function() fired = true end)
            mgr:requestSmoke("JTAC_Unknown_039")
            assert.is_false(fired)
        end)

    end)

    -- ── F-040 : killJTAC ─────────────────────────────────────────
    describe("F-040 — killJTAC", function()

        local jtac
        local assignedCode = 1500
        local poolBefore
        local mockSpot = { setPoint=function()end, destroy=function()end }

        before_each(function()
            -- Remove 1500 from pool to simulate it being assigned
            for i, c in ipairs(mgr._laserPool) do
                if c == assignedCode then table.remove(mgr._laserPool, i) break end
            end
            poolBefore = #mgr._laserPool

            jtac = CTLDJTAC:new({
                groupName    = "JTAC_Kill_040",
                laserCode    = assignedCode,
                isFlying     = false,
                isInfantry   = true,
                coalitionId  = coalition.side.BLUE,
                smokeEnabled = false,
                lockMode     = "all",
            })
            jtac:startLase({ unitName="BMP-2", unitType="BMP-2", unitId=77, position={x=0,y=0,z=0} },
                mockSpot, mockSpot)
            mgr.jtacs["JTAC_Kill_040"] = jtac
        end)

        it("killJTAC → state DEAD", function()
            mgr:killJTAC("JTAC_Kill_040", { unitName="F-16C", playerName="Viper" })
            assert.equals(CTLDJTAC.STATE.DEAD, jtac.state)
        end)

        it("killJTAC → currentTarget nil", function()
            mgr:killJTAC("JTAC_Kill_040", { unitName="F-16C", playerName="Viper" })
            assert.is_nil(jtac.currentTarget)
        end)

        it("killJTAC publishes OnJTACDead with correct groupName", function()
            local received = nil
            EventDispatcher.getInstance():subscribe("OnJTACDead", function(p) received = p end)
            mgr:killJTAC("JTAC_Kill_040", { unitName="F-16C", playerName="Viper" })
            assert.is_not_nil(received)
            assert.equals("JTAC_Kill_040", received.jtac.groupName)
        end)

        it("killJTAC → JTAC removed from registry", function()
            mgr:killJTAC("JTAC_Kill_040", { unitName="F-16C", playerName="Viper" })
            assert.is_nil(mgr:getJTACByName("JTAC_Kill_040"))
        end)

        it("killJTAC → laser code freed (pool +1)", function()
            mgr:killJTAC("JTAC_Kill_040", { unitName="F-16C", playerName="Viper" })
            assert.equals(poolBefore + 1, #mgr._laserPool)
        end)

        it("guard: killJTAC on unknown group → no OnJTACDead event", function()
            local fired = false
            EventDispatcher.getInstance():subscribe("OnJTACDead", function() fired = true end)
            mgr:killJTAC("JTAC_Unknown_040", nil)
            assert.is_false(fired)
        end)

    end)

    -- ── FIX-JTAC-IMPOSED-CODE-AND-RADIO ──────────────────────────
    describe("imposed laser code and supplied radio", function()

        local _origNotify, _origLog
        local notified, warned

        local function stubGroups(...)
            local groups = {}
            for _, n in ipairs({ ... }) do groups[n] = makeMockGroup(n, n .. "_Unit") end
            Group.getByName = function(n) return groups[n] or _origGetByName(n) end
        end

        local function inPool(code)
            for _, c in ipairs(mgr._laserPool) do
                if c == code then return true end
            end
            return false
        end

        before_each(function()
            _origNotify = ctld.utils.notifyCoalition
            _origLog    = ctld.utils.log
            notified, warned = {}, {}
            ctld.utils.notifyCoalition = function(full, displayFor, side, radio, short)
                notified[#notified + 1] = { full = full, side = side, radio = radio, short = short }
            end
            ctld.utils.log = function(level, fmt, ...)
                if level == "WARN" then warned[#warned + 1] = fmt end
                return _origLog(level, fmt, ...)
            end
        end)

        after_each(function()
            ctld.utils.notifyCoalition = _origNotify
            ctld.utils.log             = _origLog
        end)

        it("imposed 1688 then automatic → distinct codes, 1688 out of the pool", function()
            stubGroups("Reaper 1", "Catalogue JTAC")
            local a = mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")
            assert.equals(1688, a.laserCode)
            assert.not_equal(1688, b.laserCode)
            assert.is_false(inPool(1688))
        end)

        it("automatic first (takes 1688) then imposed 1688 → the automatic JTAC is re-coded", function()
            stubGroups("Catalogue JTAC", "Reaper 1")
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")
            assert.equals(1688, b.laserCode)
            local a = mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            assert.equals(1688, a.laserCode)
            assert.not_equal(1688, b.laserCode)
            assert.is_false(inPool(1688))
            assert.is_false(inPool(b.laserCode))
        end)

        it("a re-coded JTAC gets the radio of its new code and announces it on the old one", function()
            stubGroups("Catalogue JTAC", "Reaper 1")
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")
            local oldFreq = b.radio.freq                          -- 40.4 (1688)
            mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            assert.equals(CTLDJTACDetector.calculateFMRadio("Catalogue JTAC", b.laserCode).freq, b.radio.freq)
            assert.equals(1, #notified)
            assert.equals(oldFreq, notified[1].radio.freq)
            assert.is_not_nil(notified[1].short:find(tostring(b.laserCode), 1, true))
            assert.is_not_nil(notified[1].short:find(b.radio.freq, 1, true))
        end)

        it("a re-coded JTAC with a supplied radio keeps that radio", function()
            stubGroups("Catalogue JTAC", "Reaper 1")
            local b = mgr:autoLase("Catalogue JTAC", nil, false, "all", 0, { freq = "35.0", mod = "FM" })
            assert.equals(1688, b.laserCode)
            mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            assert.equals("35.0", b.radio.freq)
        end)

        it("a re-coded JTAC that was lasing stops, to lase again with its new code", function()
            stubGroups("Catalogue JTAC", "Reaper 1")
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")
            local spot = { setPoint = function() end, destroy = function(s) s.destroyed = true end }
            b:startLase({ unitName = "BMP-2", unitType = "BMP-2", unitId = 77, position = { x=0, y=0, z=0 } },
                spot, spot)
            mgr._claimedTargets["BMP-2"] = "Catalogue JTAC"
            mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            assert.is_nil(b.currentTarget)
            assert.is_true(spot.destroyed)
            assert.is_nil(mgr._claimedTargets["BMP-2"])
        end)

        it("a dead JTAC still in the registry is not re-coded and announces nothing", function()
            stubGroups("Catalogue JTAC", "Reaper 1")
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")
            b:kill()
            mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            assert.equals(1688, b.laserCode)
            assert.equals(0, #notified)
        end)

        it("an imposed code is never returned to the pool (death or deregistration)", function()
            stubGroups("Reaper 1", "Reaper 2")
            mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            mgr:autoLase("Reaper 2", 1687, false, "all", 0)
            mgr:killJTAC("Reaper 1", nil)
            mgr:deregisterJTAC("Reaper 2")
            assert.is_false(inPool(1688))
            assert.is_false(inPool(1687))
        end)

        it("an automatic code still goes back to the pool on death", function()
            stubGroups("Catalogue JTAC")
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")
            local code = b.laserCode
            mgr:killJTAC("Catalogue JTAC", nil)
            assert.is_true(inPool(code))
        end)

        it("two imposed JTACs on the same code are tolerated, with a WARN", function()
            stubGroups("Reaper 1", "Reaper 2")
            local a = mgr:autoLase("Reaper 1", 1688, false, "all", 0)
            local b = mgr:autoLase("Reaper 2", 1688, false, "all", 0)
            assert.equals(1688, a.laserCode)
            assert.equals(1688, b.laserCode)
            assert.equals(1, #warned)
            assert.equals(0, #notified)
        end)

        it("autoLase passes a supplied radio on to the JTAC", function()
            stubGroups("Reaper 1")
            local asset = { name = "Reaper 1", jtac = 1688, freq = "36.0", mod = "FM" }
            local a = mgr:autoLase("Reaper 1", 1688, false, "all", 0, asset)
            assert.equals("36.0", a.radio.freq)
            assert.equals("FM", a.radio.mod)
        end)

        it("OnJTACSpawned carries the supplied radio", function()
            stubGroups("Reaper 1")
            local received
            EventDispatcher.getInstance():subscribe("OnJTACSpawned", function(p) received = p end)
            mgr:autoLase("Reaper 1", 1688, false, "all", 0, { freq = "36.0", mod = "FM" })
            assert.equals("36.0", received.radio.freq)
        end)

        it("startLaseTroopUnit reserves an imposed code too", function()
            stubGroups("Catalogue JTAC")
            local b = mgr:spawnJTAC("Catalogue JTAC", nil, "mission_maker")   -- 1688
            local unit = makeMockGroup("Troop", "Troop_JTAC_1"):getUnits()[1]
            unit.getCoalition = function() return coalition.side.BLUE end
            unit.isExist      = function() return true end
            local _origUnitGet = Unit.getByName
            Unit.getByName = function(n) if n == "Troop_JTAC_1" then return unit end return _origUnitGet(n) end
            local t = mgr:startLaseTroopUnit("Troop_JTAC_1", { laserCode = 1688 })
            Unit.getByName = _origUnitGet
            assert.equals(1688, t.laserCode)
            assert.not_equal(1688, b.laserCode)
            assert.is_false(inPool(1688))
        end)

    end)

    -- ── FEAT-JTAC-LOG-REAL-LASER-CODE ────────────────────────────
    -- Reaper 1 (jtac: 1511) claimed nine targets on the Sinai OT (2026-10-12) and an A-10C's LSS on
    -- 1511 found no spot: the log must say which code the spot carried, and whether there was one.
    describe("the log says the code and the spot (FEAT-JTAC-LOG-REAL-LASER-CODE)", function()

        local _origLog, _origNotify, _origFind, _origLaser, _origPosStr
        local infos

        -- A drone 3000 m up over the origin, and a BMP-2 4000 m north of it on the ground.
        local function stubDrone(name)
            local unit = {
                _desc        = { attributes = { Planes = true } },
                getName      = function() return name .. "_Unit" end,
                getID        = function() return 9901 end,
                getTypeName  = function() return "MQ-9 Reaper" end,
                getPoint     = function() return { x = 0, y = 3000, z = 0 } end,
                getDesc      = function(self) return self._desc end,
                isExist      = function() return true end,
                getCoalition = function() return coalition.side.BLUE end,
            }
            local group = makeMockGroup(name, name .. "_Unit")
            group.getUnits = function() return { unit } end
            Group.getByName = function(n) return n == name and group or _origGetByName(n) end
        end

        local function target()
            local u = {
                getPoint     = function() return { x = 4000, y = 0, z = 0 } end,
                getCoalition = function() return coalition.side.RED end,
                getName      = function() return "BMP-2 #1" end,
                getTypeName  = function() return "BMP-2" end,
            }
            return { dcsUnit = u, unitName = "BMP-2 #1", unitType = "BMP-2", unitId = 77,
                     position = { x = 4000, y = 0, z = 0 }, priority = 4, distance = 4000 }
        end

        local function infoWith(text)
            for _, line in ipairs(infos) do
                if line:find(text, 1, true) then return line end
            end
        end

        before_each(function()
            _origLog, _origNotify = ctld.utils.log, ctld.utils.notifyCoalition
            _origFind, _origLaser = CTLDJTACDetector.findAllVisibleEnemies, Spot.createLaser
            _origPosStr = ctld.utils.getPositionString
            ctld.utils.getPositionString = function() return "" end
            infos = {}
            ctld.utils.log = function(level, fmt, ...)
                if level == "INFO" then
                    infos[#infos + 1] = select("#", ...) > 0 and string.format(fmt, ...) or fmt
                end
            end
            ctld.utils.notifyCoalition = function() end
            CTLDJTACDetector.findAllVisibleEnemies = function() return { target() } end
        end)

        after_each(function()
            ctld.utils.log, ctld.utils.notifyCoalition = _origLog, _origNotify
            CTLDJTACDetector.findAllVisibleEnemies, Spot.createLaser = _origFind, _origLaser
            ctld.utils.getPositionString = _origPosStr
        end)

        it("logs the imposed code and the radio when the JTAC registers", function()
            stubDrone("Reaper 1")
            mgr:autoLase("Reaper 1", 1511, false, "all", 0, { freq = "36.0", mod = "FM" })
            assert.is_not_nil(infoWith("[JTAC] register: 'Reaper 1', code 1511 (imposed), radio 36.0 FM"))
        end)

        it("logs a code drawn from the pool as such", function()
            stubDrone("Reaper 1")
            local j = mgr:spawnJTAC("Reaper 1", nil, "mission_maker")
            assert.is_not_nil(infoWith(string.format("[JTAC] register: 'Reaper 1', code %d (pool), radio %s FM",
                j.laserCode, j.radio.freq)))
        end)

        it("logs the code, the target, the range and the spot each time it starts lasing", function()
            stubDrone("Reaper 1")
            mgr:autoLase("Reaper 1", 1511, false, "all", 0)
            mgr:_autoLaseLoop("Reaper 1", 0)
            assert.is_not_nil(infoWith(
                "[JTAC] lase: 'Reaper 1', code 1511 on 'BMP-2 #1' (BMP-2), range 5000 m, JTAC at 3000 m, spot created"))
        end)

        -- VEAF/CTLD#461 and #462: the lased target is dropped once it is out of range or flying.
        for case, change in pairs({
            ["drove out of range"] = function(u) u.getPoint = function() return { x = 40000, y = 0, z = 0 } end end,
            ["took off"]           = function(u)
                u.inAir = function() return true end
                u.getVelocity = function() return { x = 30, y = 0, z = 0 } end
            end,
        }) do
            it("drops a lased target that " .. case, function()
                stubDrone("Reaper 1")
                local lased = target().dcsUnit
                lased.isExist = function() return true end
                lased.getLife = function() return 10 end
                lased.getVelocity = function() return { x = 0, y = 0, z = 0 } end
                local origGet, origLos, origIR = Unit.getByName, CTLDJTACDetector.checkLOS, Spot.createInfraRed
                Unit.getByName = function(n) if n == "BMP-2 #1" then return lased end return origGet(n) end
                CTLDJTACDetector.checkLOS = function() return true end
                Spot.createLaser = function()
                    return { destroy = function() end, setPoint = function() end, setCode = function() end }
                end
                Spot.createInfraRed = Spot.createLaser
                mgr:autoLase("Reaper 1", 1511, false, "all", 0)
                mgr:_autoLaseLoop("Reaper 1", 0)
                local jtac = mgr:getJTACByName("Reaper 1")
                assert.is_not_nil(jtac.currentTarget)

                change(lased)
                CTLDJTACDetector.findAllVisibleEnemies = function() return {} end
                mgr:_autoLaseLoop("Reaper 1", 1)
                Unit.getByName, CTLDJTACDetector.checkLOS, Spot.createInfraRed = origGet, origLos, origIR

                assert.is_nil(jtac.currentTarget)
            end)
        end

        it("lases from the next vehicle when the one the spot came from left the group", function()
            stubDrone("Reaper 1")
            local origIR = Spot.createInfraRed
            Spot.createLaser = function() return { destroy = function() end, setPoint = function() end } end
            Spot.createInfraRed = Spot.createLaser
            mgr:autoLase("Reaper 1", 1511, false, "all", 0)
            mgr:_autoLaseLoop("Reaper 1", 0)
            local jtac = mgr:getJTACByName("Reaper 1")
            assert.equals("Reaper 1_Unit", jtac.laseSourceName)

            local group = Group.getByName("Reaper 1")
            local first = group:getUnits()[1]
            local second = {}
            for k, v in pairs(first) do second[k] = v end
            second.getName = function() return "Reaper 1_second" end
            first.isExist = function() return false end
            group.getUnits = function() return { first, second } end
            local origGet = Unit.getByName
            local found = target().dcsUnit
            found.isExist = function() return true end
            found.getLife = function() return 10 end
            Unit.getByName = function(n) if n == "BMP-2 #1" then return found end return origGet(n) end
            mgr:_autoLaseLoop("Reaper 1", 1)
            Unit.getByName, Spot.createInfraRed = origGet, origIR

            assert.equals("Reaper 1_second", jtac.laseSourceName)
        end)

        it("says so when DCS returns no laser spot", function()
            stubDrone("Reaper 1")
            Spot.createLaser = function() return nil end
            mgr:autoLase("Reaper 1", 1511, false, "all", 0)
            mgr:_autoLaseLoop("Reaper 1", 0)
            assert.is_not_nil(infoWith("[JTAC] lase: 'Reaper 1', code 1511 on 'BMP-2 #1' (BMP-2), range 5000 m, JTAC at 3000 m, NO spot"))
        end)

    end)

    -- ── FIX-JTAC-STOP-AUTOLASE (#333) ────────────────────────────
    -- VMCT spawns a JTAC from a map marker with stopAutoLase(name) then autoLase(name, ...), the group named after
    -- its code ('JTAC 1 6 8 8'). The stop left the JTAC registered in standby, so the start returned it unchanged
    -- and it never lased again (about two hours on the VMCT server, 2026-11-23).
    describe("a JTAC stopped by script then started again (FIX-JTAC-STOP-AUTOLASE, #333)", function()

        local NAME = "JTAC 1 6 8 8"
        local _origSchedule, _origFind, _origLaser, _origLog, _origNotify, _origPosStr, _origRefresh, _origStopMoving
        local queue, warned, refreshes, targets

        local function inPool(code)
            for _, c in ipairs(mgr._laserPool) do
                if c == code then return true end
            end
            return false
        end

        -- A ground JTAC: one infantry unit at the origin.
        local function stubJTACGroup(name)
            local unit = {
                _desc        = { attributes = { Infantry = true } },
                getName      = function() return name .. "_Unit" end,
                getID        = function() return 9901 end,
                getTypeName  = function() return "Soldier M4 GRG" end,
                getPoint     = function() return { x = 0, y = 0, z = 0 } end,
                getDesc      = function(self) return self._desc end,
                isExist      = function() return true end,
                getCoalition = function() return coalition.side.BLUE end,
            }
            local group = makeMockGroup(name, name .. "_Unit")
            group.getUnits = function() return { unit } end
            unit.getGroup  = function() return group end
            Group.getByName = function(n) return n == name and group or _origGetByName(n) end
        end

        local function target()
            local u = {
                getPoint     = function() return { x = 2000, y = 0, z = 0 } end,
                getCoalition = function() return coalition.side.RED end,
                getName      = function() return "BMP-2 #1" end,
                getTypeName  = function() return "BMP-2" end,
            }
            return { dcsUnit = u, unitName = "BMP-2 #1", unitType = "BMP-2", unitId = 77,
                     position = { x = 2000, y = 0, z = 0 }, priority = 4, distance = 2000 }
        end

        -- Runs every scheduled function once, as DCS would at time t, and keeps those that ask to run again.
        local function runPass(t)
            local current = queue
            queue = {}
            for _, q in ipairs(current) do
                local nextTime = q.fn(q.arg, t)
                if type(nextTime) == "number" then queue[#queue + 1] = q end
            end
        end

        local function loopsAfter(passes)
            for i = 1, passes do runPass(10 * i) end
            return #queue
        end

        before_each(function()
            _origSchedule = timer.scheduleFunction
            _origFind, _origLaser = CTLDJTACDetector.findAllVisibleEnemies, Spot.createLaser
            _origLog, _origNotify = ctld.utils.log, ctld.utils.notifyCoalition
            _origPosStr = ctld.utils.getPositionString
            _origRefresh = CTLDPlayerManager.getInstance().refreshAll
            queue, warned, refreshes, targets = {}, {}, 0, {}
            timer.scheduleFunction = function(fn, arg)
                queue[#queue + 1] = { fn = fn, arg = arg }
                return #queue
            end
            CTLDJTACDetector.findAllVisibleEnemies = function() return targets end
            ctld.utils.getPositionString = function() return "" end
            ctld.utils.notifyCoalition = function() end
            ctld.utils.log = function(level, fmt, ...)
                if level == "WARN" then warned[#warned + 1] = fmt end
            end
            CTLDPlayerManager.getInstance().refreshAll = function() refreshes = refreshes + 1 end
            _origStopMoving = trigger.action.groupStopMoving
            trigger.action.groupStopMoving = function() end
            stubJTACGroup(NAME)
        end)

        after_each(function()
            trigger.action.groupStopMoving = _origStopMoving
            timer.scheduleFunction = _origSchedule
            CTLDJTACDetector.findAllVisibleEnemies, Spot.createLaser = _origFind, _origLaser
            ctld.utils.log, ctld.utils.notifyCoalition = _origLog, _origNotify
            ctld.utils.getPositionString = _origPosStr
            CTLDPlayerManager.getInstance().refreshAll = _origRefresh
        end)

        it("the stop deregisters the JTAC: laser off, claim released, code back in the pool, menus rebuilt", function()
            local j = mgr:autoLase(NAME, nil, false, "all", 0)
            local code = j.laserCode
            local spot = { setPoint = function() end, destroy = function(s) s.destroyed = true end }
            j:startLase({ unitName = "BMP-2 #1", unitType = "BMP-2", unitId = 77, position = { x = 0, y = 0, z = 0 } },
                spot, spot)
            mgr._claimedTargets["BMP-2 #1"] = NAME
            refreshes = 0
            mgr:stopAutoLase(NAME)
            assert.is_nil(mgr:getJTACByName(NAME))
            assert.is_true(spot.destroyed)
            assert.is_nil(mgr._claimedTargets["BMP-2 #1"])
            assert.is_true(inPool(code))
            assert.is_true(refreshes >= 1)
        end)

        it("the stop sends no JTAC death event", function()
            mgr:autoLase(NAME, nil, false, "all", 0)
            local died = false
            EventDispatcher.getInstance():subscribe("OnJTACDead", function() died = true end)
            mgr:stopAutoLase(NAME)
            assert.is_false(died)
        end)

        it("the stop does not put an imposed code in the pool", function()
            mgr:autoLase(NAME, 1688, false, "all", 0)
            mgr:stopAutoLase(NAME)
            assert.is_nil(mgr:getJTACByName(NAME))
            assert.is_false(inPool(1688))
        end)

        it("stop then start under the same name: a new JTAC, out of standby, with the new code and radio", function()
            local first = mgr:autoLase(NAME, 1688, false, "all", 0)
            mgr:stopAutoLase(NAME)
            local second = mgr:autoLase(NAME, 1687, false, "all", 0, { freq = "36.0", mod = "FM" })
            assert.is_not_nil(second)
            assert.not_equal(first, second)
            assert.is_falsy(second.standbyMode)
            assert.equals(1687, second.laserCode)
            assert.equals("36.0", second.radio.freq)
            assert.equals(0, #warned)
        end)

        it("stop then start: the new JTAC lases on the loop's next pass", function()
            local lased
            Spot.createLaser = function(_, _, _, code)
                lased = code
                return { setPoint = function() end, destroy = function() end }
            end
            mgr:autoLase(NAME, 1688, false, "all", 0)
            mgr:stopAutoLase(NAME)
            mgr:autoLase(NAME, 1688, false, "all", 0)
            targets = { target() }
            runPass(10)
            assert.equals(1688, lased)
            assert.is_not_nil(mgr:getJTACByName(NAME).currentTarget)
        end)

        it("stops and starts in the same millisecond leave a single loop", function()
            mgr:autoLase(NAME, 1688, false, "all", 0)
            runPass(1)
            for _ = 1, 3 do
                mgr:stopAutoLase(NAME)
                mgr:autoLase(NAME, 1688, false, "all", 0)
            end
            assert.equals(1, loopsAfter(3))
        end)

        it("a troop JTAC deregistered then lasing again under the same unit name runs a single loop", function()
            local unit = Group.getByName(NAME):getUnits()[1]
            local _origUnitGet = Unit.getByName
            Unit.getByName = function(n) if n == "JTAC-Troop-1" then return unit end return _origUnitGet(n) end
            mgr:startLaseTroopUnit("JTAC-Troop-1")
            runPass(1)
            mgr:deregisterJTAC("JTAC-Troop-1")
            mgr:startLaseTroopUnit("JTAC-Troop-1")
            local loops = loopsAfter(3)
            Unit.getByName = _origUnitGet
            assert.equals(1, loops)
        end)

        it("the v1 stop gives the same result", function()
            mgr:autoLase(NAME, 1688, false, "all", 0)
            ctld.JTACAutoLaseStop(NAME)
            assert.is_nil(mgr:getJTACByName(NAME))
        end)

        it("stopping a JTAC that is not registered warns and does nothing else", function()
            mgr:stopAutoLase("No such JTAC")
            assert.equals(1, #warned)
            assert.equals(0, refreshes)
        end)

    end)

    describe("target selection from the F10 menu (FIX-JTAC-TARGET-SELECTION)", function()

        local NAME = "Enfield 9 1"
        local _origSchedule, _origFind, _origLaser, _origNotify, _origPosStr, _origRefresh, _origStopMoving
        local _origLog, _origUnitGet, _origIR
        local queue, targets, alive, notes

        local function stubDrone(name)
            local unit = {
                _desc        = { attributes = { Planes = true } },
                getName      = function() return name .. "_Unit" end,
                getID        = function() return 9901 end,
                getTypeName  = function() return "MQ-9 Reaper" end,
                getPoint     = function() return { x = 0, y = 3000, z = 0 } end,
                getDesc      = function(self) return self._desc end,
                isExist      = function() return true end,
                getCoalition = function() return coalition.side.BLUE end,
            }
            local group = makeMockGroup(name, name .. "_Unit")
            group.getUnits = function() return { unit } end
            unit.getGroup  = function() return group end
            local controller = { setTask = function() end, pushTask = function() end, popTask = function() end }
            group.getController = function() return controller end
            unit.getController  = function() return controller end
            Group.getByName = function(n) return n == name and group or _origGetByName(n) end
        end

        local function tgt(name, typeName, priority, distance)
            local u = {
                getPoint     = function() return { x = distance, y = 0, z = 0 } end,
                getCoalition = function() return coalition.side.RED end,
                getName      = function() return name end,
                getTypeName  = function() return typeName end,
                getLife      = function() return 10 end,
                getVelocity  = function() return { x = 0, y = 0, z = 0 } end,
                isExist      = function() return true end,
            }
            alive[name] = u
            return { dcsUnit = u, unitName = name, unitType = typeName, unitId = 70, priority = priority,
                     position = { x = distance, y = 0, z = 0 }, distance = distance }
        end

        local function runPass(t)
            local current = queue
            queue = {}
            for _, q in ipairs(current) do
                local nextTime = q.fn(q.arg, t)
                if type(nextTime) == "number" then queue[#queue + 1] = q end
            end
        end

        -- A menu that records what the JTAC puts in it.
        local function recordingMenu()
            local m = { subs = {}, cmds = {} }
            function m:addSubMenu(path, name) self.subs[#self.subs + 1] = { path = path, name = name } end
            function m:addCommand(path, name, fn, args)
                self.cmds[#self.cmds + 1] = { path = path, name = name, fn = fn, args = args }
            end
            function m:cmd(name)
                for _, c in ipairs(self.cmds) do if c.name == name then return c end end
            end
            return m
        end

        before_each(function()
            _origSchedule, _origFind, _origLaser = timer.scheduleFunction, CTLDJTACDetector.findAllVisibleEnemies, Spot.createLaser
            _origNotify, _origPosStr, _origLog = ctld.utils.notifyCoalition, ctld.utils.getPositionString, ctld.utils.log
            _origRefresh = CTLDPlayerManager.getInstance().refreshAll
            _origStopMoving, _origUnitGet, _origIR = trigger.action.groupStopMoving, Unit.getByName, Spot.createInfraRed
            Spot.createInfraRed = function() return { setPoint = function() end, destroy = function() end } end
            queue, alive, notes = {}, {}, {}
            targets = {}
            timer.scheduleFunction = function(fn, arg) queue[#queue + 1] = { fn = fn, arg = arg }; return #queue end
            CTLDJTACDetector.findAllVisibleEnemies = function() return targets end
            Spot.createLaser = function()
                return { setPoint = function() end, destroy = function() end }
            end
            ctld.utils.getPositionString = function() return "" end
            ctld.utils.notifyCoalition = function(msg) notes[#notes + 1] = msg end
            ctld.utils.log = function() end
            CTLDPlayerManager.getInstance().refreshAll = function() end
            trigger.action.groupStopMoving = function() end
            Unit.getByName = function(n) return alive[n] or _origUnitGet(n) end
            stubDrone(NAME)
        end)

        after_each(function()
            timer.scheduleFunction, CTLDJTACDetector.findAllVisibleEnemies, Spot.createLaser = _origSchedule, _origFind, _origLaser
            ctld.utils.notifyCoalition, ctld.utils.getPositionString, ctld.utils.log = _origNotify, _origPosStr, _origLog
            CTLDPlayerManager.getInstance().refreshAll = _origRefresh
            trigger.action.groupStopMoving, Unit.getByName, Spot.createInfraRed = _origStopMoving, _origUnitGet, _origIR
        end)

        -- What veafSpawn.JTACAutoLase does for the shop's drone: an imposed code and a supplied radio.
        local function registerShopDrone()
            return mgr:autoLase(NAME, 1688, false, "all", nil, { freq = "40.4", mod = "FM", name = NAME })
        end

        it("the per-JTAC submenu offers the target selection: reset, refresh, and the visible types", function()
            registerShopDrone()
            targets = { tgt("SA-18 #1", "SA-18 Igla-S manpad", 3, 3000),
                        tgt("BMP-2 #1", "BMP-2", 4, 2000), tgt("BMP-2 #2", "BMP-2", 4, 2500) }
            local m = recordingMenu()
            mgr:_buildJTACCommandsForGroup(NAME, mgr:getJTACByName(NAME), m, 5)
            assert.equals(ctld.tr("Target Selection"), m.subs[#m.subs].name)
            assert.same({ ctld.tr("CTLD"), ctld.tr("JTAC"), NAME }, m.subs[#m.subs].path)
            assert.is_not_nil(m:cmd(ctld.tr("Reset TGT Selection")))
            assert.is_not_nil(m:cmd(ctld.tr("Refresh Target List")))
            assert.is_not_nil(m:cmd("SA-18 Igla-S manpad"))
            assert.is_not_nil(m:cmd("BMP-2"))
        end)

        it("clicking a type selects the first visible unit of that type", function()
            registerShopDrone()
            targets = { tgt("BMP-2 #1", "BMP-2", 4, 2000), tgt("BMP-2 #2", "BMP-2", 4, 2500) }
            local m = recordingMenu()
            mgr:_buildJTACCommandsForGroup(NAME, mgr:getJTACByName(NAME), m, 5)
            local c = m:cmd("BMP-2")
            c.fn(c.args)
            assert.equals("BMP-2 #1", mgr:getJTACByName(NAME).selectedTarget)
        end)

        -- #409: an F10 entry is keyed by its label and order (ADR 0027): neither follows the count or the distance.
        it("keeps the labels and their order when distances and counts change", function()
            registerShopDrone()
            local j = mgr:getJTACByName(NAME)
            local function labels()
                local m = recordingMenu()
                j._targetTypes = nil
                mgr:_buildJTACCommandsForGroup(NAME, j, m, 5)
                local out = {}
                for _, c in ipairs(m.cmds) do
                    if c.args.targetName then out[#out + 1] = c.name end
                end
                return out
            end
            targets = { tgt("SA-18 #1", "SA-18", 3, 3000), tgt("BMP-2 #1", "BMP-2", 4, 2000) }
            local before = labels()
            targets = { tgt("BMP-2 #1", "BMP-2", 4, 100), tgt("BMP-2 #2", "BMP-2", 4, 200),
                        tgt("SA-18 #1", "SA-18", 3, 3000), tgt("T-72 #1", "T-72B", 2, 50) }
            assert.same({ before[1], before[2], "T-72B" }, labels())
        end)

        it("the selected target is lased in preference to the automatic choice", function()
            local j = registerShopDrone()
            targets = { tgt("SA-18 #1", "SA-18 Igla-S manpad", 3, 3000), tgt("BMP-2 #2", "BMP-2", 4, 2500) }
            runPass(10)
            assert.equals("SA-18 #1", j.currentTarget.unitName)
            mgr:setSelectedTarget(NAME, "BMP-2 #2", 5)
            runPass(20)
            assert.equals("BMP-2 #2", j.currentTarget.unitName)
        end)

        it("the selection is honoured even when another JTAC claims the target", function()
            local j = registerShopDrone()
            targets = { tgt("SA-18 #1", "SA-18 Igla-S manpad", 3, 3000), tgt("BMP-2 #2", "BMP-2", 4, 2500) }
            mgr._claimedTargets["BMP-2 #2"] = "Another JTAC"
            mgr:setSelectedTarget(NAME, "BMP-2 #2", 5)
            runPass(10)
            assert.equals("BMP-2 #2", j.currentTarget.unitName)
            assert.equals("Another JTAC", mgr._claimedTargets["BMP-2 #2"])
        end)

        it("a claim is released by its holder only, then taken over by a JTAC still lasing", function()
            mgr._claimedTargets = { T = "A" }
            mgr.jtacs = { B = { currentTarget = { unitName = "T" } } }
            mgr:_releaseTarget("T", "B")
            assert.equals("A", mgr._claimedTargets.T)
            mgr:_releaseTarget("T", "A")
            assert.equals("B", mgr._claimedTargets.T)
            mgr.jtacs = {}
            mgr:_releaseAllTargetsFor("B")
            assert.is_nil(mgr._claimedTargets.T)
        end)

        it("a selected target out of sight is picked again as soon as it is seen", function()
            local j = registerShopDrone()
            local sam = tgt("SA-18 #1", "SA-18 Igla-S manpad", 3, 3000)
            local bmp = tgt("BMP-2 #2", "BMP-2", 4, 2500)
            mgr:setSelectedTarget(NAME, "BMP-2 #2", 5)
            targets = { sam }
            runPass(10)
            assert.equals("SA-18 #1", j.currentTarget.unitName)
            assert.equals("BMP-2 #2", j.selectedTarget)
            targets = { sam, bmp }
            runPass(20)
            assert.equals("BMP-2 #2", j.currentTarget.unitName)
        end)

        it("reset goes back to the automatic choice", function()
            local j = registerShopDrone()
            targets = { tgt("SA-18 #1", "SA-18 Igla-S manpad", 3, 3000), tgt("BMP-2 #2", "BMP-2", 4, 2500) }
            mgr:setSelectedTarget(NAME, "BMP-2 #2", 5)
            runPass(10)
            mgr:setSelectedTarget(NAME, nil, 5)
            assert.equals(1, j.selectedTarget)
            runPass(20)
            assert.equals("SA-18 #1", j.currentTarget.unitName)
        end)

        it("a destroyed selected target puts the JTAC back in automatic mode", function()
            local j = registerShopDrone()
            targets = { tgt("SA-18 #1", "SA-18 Igla-S manpad", 3, 3000), tgt("BMP-2 #2", "BMP-2", 4, 2500) }
            mgr:setSelectedTarget(NAME, "BMP-2 #2", 5)
            runPass(10)
            alive["BMP-2 #2"] = nil
            targets = { targets[1] }
            runPass(20)
            assert.equals(1, j.selectedTarget)
            assert.equals("SA-18 #1", j.currentTarget.unitName)
        end)

        it("selecting on an unknown JTAC does nothing and does not fail", function()
            assert.has_no_error(function() mgr:setSelectedTarget("No such JTAC", "BMP-2 #2", 5) end)
        end)

    end)

    describe("9-line sheet and radio frequency (FEAT-JTAC-9LINE)", function()

        local NAME = "JTAC Kobuleti"
        local _origOut, _origNotify, _origSTTS, _origPos, _origUnitGet
        local screen, spoken, ttsCalls

        local function jtacWith(fields)
            local j = {
                groupName = NAME, coalitionId = coalition.side.BLUE, state = CTLDJTAC.STATE.IDLE,
                laserCode = 1688, radio = { name = NAME, freq = "40.4", mod = "fm" },
                standbyMode = false, selectedTarget = 1,
            }
            for k, v in pairs(fields or {}) do j[k] = v end
            mgr.jtacs[NAME] = j
            return j
        end

        local function lasing(selected)
            return { unitName = "BTR-80 #1", unitType = "BTR-80", unitId = 5, position = { x = 0, y = 0, z = 0 } }
        end

        before_each(function()
            _origOut, _origNotify = trigger.action.outTextForGroup, ctld.utils.notifyCoalition
            _origSTTS, _origPos, _origUnitGet = _G.STTS, ctld.utils.getPositionString, Unit.getByName
            screen, ttsCalls = {}, {}
            trigger.action.outTextForGroup = function(id, text) screen[#screen + 1] = { id = id, text = text } end
            ctld.utils.getPositionString = function() return "38T LN 12345 67890" end
            Unit.getByName = function(n)
                if n == "BTR-80 #1" then
                    return { isExist = function() return true end, getTypeName = function() return "BTR-80" end }
                end
                return _origUnitGet(n)
            end
            _G.STTS = { TextToSpeech = function(...) ttsCalls[#ttsCalls + 1] = { ... } end }
        end)

        after_each(function()
            trigger.action.outTextForGroup, ctld.utils.notifyCoalition = _origOut, _origNotify
            _G.STTS, ctld.utils.getPositionString, Unit.getByName = _origSTTS, _origPos, _origUnitGet
        end)

        it("the sheet goes to the requesting group only, with type, code, frequency and position", function()
            local sent = {}
            local origTrigCoal = trigger.action.outTextForCoalition
            trigger.action.outTextForCoalition = function(...) sent[#sent + 1] = { ... } end
            jtacWith({ currentTarget = lasing(), state = CTLDJTAC.STATE.LASING })
            mgr:request9Line(NAME, 42)
            trigger.action.outTextForCoalition = origTrigCoal
            assert.equals(0, #sent)
            assert.equals(1, #screen)
            assert.equals(42, screen[1].id)
            local t = screen[1].text
            assert.is_truthy(t:find("BTR-80", 1, true))
            assert.is_truthy(t:find("1688", 1, true))
            assert.is_truthy(t:find("40.4", 1, true))
            assert.is_truthy(t:find("FM", 1, true))
            assert.is_truthy(t:find("38T LN 12345 67890", 1, true))
        end)

        it("a selected target is flagged as selected", function()
            jtacWith({ currentTarget = lasing(), selectedTarget = "BTR-80 #1" })
            mgr:request9Line(NAME, 42)
            assert.is_truthy(screen[1].text:find("selected", 1, true))
        end)

        it("an automatic target is not flagged as selected", function()
            jtacWith({ currentTarget = lasing() })
            mgr:request9Line(NAME, 42)
            assert.is_nil(screen[1].text:find("selected", 1, true))
        end)

        it("no target: says it is searching and still gives code and frequency", function()
            jtacWith({})
            mgr:request9Line(NAME, 42)
            local t = screen[1].text
            assert.is_truthy(t:lower():find("searching", 1, true))
            assert.is_truthy(t:find("1688", 1, true))
            assert.is_truthy(t:find("40.4", 1, true))
        end)

        it("standby: says the laser is off", function()
            jtacWith({ standbyMode = true })
            mgr:request9Line(NAME, 42)
            assert.is_truthy(screen[1].text:lower():find("standby", 1, true))
        end)

        it("a dead JTAC gets a short message and no voice", function()
            jtacWith({ state = CTLDJTAC.STATE.DEAD })
            mgr:request9Line(NAME, 42)
            assert.equals(1, #screen)
            assert.equals(0, #ttsCalls)
        end)

        it("an unknown JTAC does nothing and does not fail", function()
            assert.has_no_error(function() mgr:request9Line("No such JTAC", 42) end)
            assert.equals(1, #screen)
            assert.equals(0, #ttsCalls)
        end)

        it("the sheet is read on the JTAC frequency, without coordinates", function()
            jtacWith({ currentTarget = lasing() })
            mgr:request9Line(NAME, 42)
            assert.equals(1, #ttsCalls)
            local c = ttsCalls[1]
            assert.is_truthy(c[1]:find("BTR-80", 1, true))
            assert.is_nil(c[1]:find("38T", 1, true))
            assert.equals("40.4", c[2])
            assert.equals("fm", c[3])
        end)

        it("a JTAC without radio: sheet on screen, nothing spoken", function()
            jtacWith({ currentTarget = lasing(), radio = false })
            mgr:request9Line(NAME, 42)
            assert.equals(1, #screen)
            assert.equals(0, #ttsCalls)
        end)

        it("a failing STTS does not break the request", function()
            _G.STTS.TextToSpeech = function() error("SRS down") end
            local origLog = ctld.utils.log
            ctld.utils.log = function() end
            jtacWith({ currentTarget = lasing() })
            assert.has_no_error(function() mgr:request9Line(NAME, 42) end)
            ctld.utils.log = origLog
            assert.equals(1, #screen)
        end)

        it("notifyCoalition: a failing STTS no longer raises", function()
            local origLog = ctld.utils.log
            ctld.utils.log = function() end
            _G.STTS.TextToSpeech = function() error("SRS down") end
            assert.has_no_error(function()
                ctld.utils.notifyCoalition("hello", 5, coalition.side.BLUE, { freq = "40.4" }, "hi")
            end)
            ctld.utils.log = origLog
        end)

        it("JTAC Status shows each JTAC's frequency", function()
            jtacWith({ currentTarget = lasing() })
            local cmds = {}
            local menu = {
                addSubMenu = function() end,
                addCommand = function(_, path, name, fn, args) end,
            }
            menu.addCommand = function(_, _, name, fn, args) cmds[name] = { fn = fn, args = args } end
            mgr:buildMenuSection({ groupId = 42, coalition = coalition.side.BLUE, isTransport = false }, menu)
            local status = cmds[ctld.tr("JTAC Status")]
            assert.is_not_nil(status)
            status.fn(status.args)
            local t = screen[#screen].text
            assert.is_truthy(t:find("40.4", 1, true))
            assert.is_truthy(t:find("1688", 1, true))
        end)

    end)

end)

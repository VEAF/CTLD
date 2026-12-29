---@diagnostic disable
-- tests/unit/zone_manager_spec.lua
-- busted specs for CTLDZoneManager.parseTRZ/_parseLGZ and CTLDTroopZone/CTLDLogisticZone
-- Reference: live_tests/unit/U-008 through U-013
-- ============================================================

-- ─────────────────────────────────────────────────────────────
describe("CTLDZoneManager.parseTRZ", function()

    local zm

    before_each(function()
        zm = setmetatable({}, CTLDZoneManager)
    end)

    -- ── Valid formats ─────────────────────────────────────────
    describe("valid formats", function()

        it("parses limited-pickup zone TRZ_alpha_B_10_nil_0", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B_10_nil_0")
            assert.is_not_nil(r)
            assert.is_nil(e)
            assert.equals("alpha", r.zoneName)
            assert.equals(coalition.side.BLUE, r.coalition)
            assert.equals(10, r.pickMaxStock)
            assert.is_nil(r.objectiveFlag)
            assert.is_nil(r.objectiveTarget)
        end)

        it("parses unlimited-pickup zone TRZ_bravo_A_999_nil_0", function()
            local r, e = zm:parseTRZ("TRZ_bravo_A_999_nil_0")
            assert.is_not_nil(r)
            assert.is_nil(e)
            assert.equals("bravo", r.zoneName)
            assert.equals(0, r.coalition)        -- A = all
            assert.equals(0, r.pickMaxStock)     -- unlimited stored as 0 internally
            assert.is_nil(r.objectiveFlag)
            assert.is_nil(r.objectiveTarget)
        end)

        it("parses extract-only zone TRZ_charlie_R_0_obj1_0", function()
            local r, e = zm:parseTRZ("TRZ_charlie_R_0_obj1_0")
            assert.is_not_nil(r)
            assert.is_nil(e)
            assert.equals("charlie", r.zoneName)
            assert.equals(coalition.side.RED, r.coalition)
            assert.is_nil(r.pickMaxStock)        -- stock=0 → no pickup
            assert.equals("obj1", r.objectiveFlag)
            assert.is_nil(r.objectiveTarget)     -- target=0 → no win condition
        end)

        it("parses zone with objective target TRZ_delta_B_0_win_50", function()
            local r, e = zm:parseTRZ("TRZ_delta_B_0_win_50")
            assert.is_not_nil(r)
            assert.is_nil(e)
            assert.equals("delta", r.zoneName)
            assert.equals(coalition.side.BLUE, r.coalition)
            assert.is_nil(r.pickMaxStock)
            assert.equals("win", r.objectiveFlag)
            assert.equals(50, r.objectiveTarget)
        end)

        it("parses mixed pickup+extract zone TRZ_echo_N_20_rescue_100", function()
            local r, e = zm:parseTRZ("TRZ_echo_N_20_rescue_100")
            assert.is_not_nil(r)
            assert.is_nil(e)
            assert.equals("echo", r.zoneName)
            assert.equals(coalition.side.NEUTRAL, r.coalition)
            assert.equals(20, r.pickMaxStock)
            assert.equals("rescue", r.objectiveFlag)
            assert.equals(100, r.objectiveTarget)
        end)

        it("parses coalition-all zone TRZ_foxtrot_A_5_nil_0", function()
            local r, e = zm:parseTRZ("TRZ_foxtrot_A_5_nil_0")
            assert.is_not_nil(r)
            assert.is_nil(e)
            assert.equals(0, r.coalition)
            assert.equals(5, r.pickMaxStock)
            assert.is_nil(r.objectiveFlag)
        end)

    end)

    -- ── Invalid formats ───────────────────────────────────────
    describe("invalid formats", function()

        it("rejects wrong prefix LGZ_...", function()
            local r, e = zm:parseTRZ("LGZ_alpha_B_10_nil_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("not a TRZ"))
        end)

        it("rejects empty string", function()
            local r, _ = zm:parseTRZ("")
            assert.is_nil(r)
        end)

        it("rejects string without TRZ prefix", function()
            local r, _ = zm:parseTRZ("alpha_B_10_nil_0")
            assert.is_nil(r)
        end)

        it("rejects bare 'TRZ' (missing zoneName)", function()
            local r, e = zm:parseTRZ("TRZ")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("zoneName"))
        end)

        it("rejects 'TRZ_' (empty zoneName)", function()
            local r, _ = zm:parseTRZ("TRZ_")
            assert.is_nil(r)
        end)

        it("rejects reserved zoneName 'nil'", function()
            local r, e = zm:parseTRZ("TRZ_nil_B_10_nil_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("reserved"))
        end)

        it("rejects reserved zoneName 'A'", function()
            local r, e = zm:parseTRZ("TRZ_A_B_10_nil_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
        end)

        it("rejects missing coalition (TRZ_alpha)", function()
            local r, e = zm:parseTRZ("TRZ_alpha")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("coalition"))
        end)

        it("rejects invalid coalition 'X'", function()
            local r, e = zm:parseTRZ("TRZ_alpha_X_10_nil_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("coalition"))
        end)

        it("rejects missing stock (TRZ_alpha_B)", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("stock"))
        end)

        it("rejects out-of-range stock 1000", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B_1000_nil_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("stock"))
        end)

        it("rejects negative stock -5", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B_-5_nil_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
        end)

        it("rejects numeric flag", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B_10_42_0")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("string"))
        end)

        it("rejects missing target (4 fields)", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B_10_nil")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("target"))
        end)

        it("rejects negative target -1", function()
            local r, e = zm:parseTRZ("TRZ_alpha_B_10_nil_-1")
            assert.is_nil(r)
            assert.is_not_nil(e)
            assert.is_not_nil(e:find("target"))
        end)

    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDZoneManager._parseLGZ", function()

    local zm

    before_each(function()
        zm = setmetatable({}, CTLDZoneManager)
    end)

    -- ── Valid formats ─────────────────────────────────────────
    describe("valid formats", function()

        it("parses minimal LGZ_base (no coalition)", function()
            local r = zm:_parseLGZ("LGZ_base")
            assert.is_not_nil(r)
            assert.equals("base", r.name)
            assert.equals(0, r.coalition)
        end)

        it("parses LGZ_farp_B (BLUE)", function()
            local r = zm:_parseLGZ("LGZ_farp_B")
            assert.is_not_nil(r)
            assert.equals("farp", r.name)
            assert.equals(coalition.side.BLUE, r.coalition)
        end)

        it("parses LGZ_depot_R (RED)", function()
            local r = zm:_parseLGZ("LGZ_depot_R")
            assert.is_not_nil(r)
            assert.equals(coalition.side.RED, r.coalition)
        end)

        it("parses LGZ_supply_N (NEUTRAL)", function()
            local r = zm:_parseLGZ("LGZ_supply_N")
            assert.is_not_nil(r)
            assert.equals(coalition.side.NEUTRAL, r.coalition)
        end)

    end)

    -- ── Invalid formats ───────────────────────────────────────
    describe("invalid formats", function()

        it("rejects TRZ_... prefix", function()
            assert.is_nil(zm:_parseLGZ("TRZ_alpha_B"))
        end)

        it("rejects WPZ_... prefix", function()
            assert.is_nil(zm:_parseLGZ("WPZ_x"))
        end)

        it("rejects empty string", function()
            assert.is_nil(zm:_parseLGZ(""))
        end)

        it("does not raise for LGZ_ (empty name)", function()
            assert.has_no_error(function() zm:_parseLGZ("LGZ_") end)
        end)

    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDTroopZone", function()

    local center = {x=1000, y=0, z=2000}

    -- ── isInZone (circular) ───────────────────────────────────
    describe("isInZone (circular)", function()

        local zone

        before_each(function()
            zone = CTLDTroopZone:new({
                dcsName="TRZ_test_B", zoneName="test",
                coalition=2, center=center, radius=500,
            })
        end)

        it("center point is inside", function()
            assert.is_true(zone:isInZone({x=1000,y=0,z=2000}))
        end)

        it("point at 400 m is inside", function()
            assert.is_true(zone:isInZone({x=1400,y=0,z=2000}))
        end)

        it("point exactly on edge (500 m) is inside", function()
            assert.is_true(zone:isInZone({x=1500,y=0,z=2000}))
        end)

        it("point at 501 m is outside", function()
            assert.is_false(zone:isInZone({x=1501,y=0,z=2000}))
        end)

        it("point at 1000 m is outside", function()
            assert.is_false(zone:isInZone({x=2000,y=0,z=2000}))
        end)

        it("diagonal point at ~424 m is inside", function()
            -- sqrt(300^2+300^2) ≈ 424 m < 500 m
            assert.is_true(zone:isInZone({x=1300,y=0,z=2300}))
        end)

        it("diagonal point at ~566 m is outside", function()
            -- sqrt(400^2+400^2) ≈ 566 m > 500 m
            assert.is_false(zone:isInZone({x=1400,y=0,z=2400}))
        end)

    end)

    -- ── Stock management ──────────────────────────────────────
    describe("consumeStock / restoreStock", function()

        it("a group costs its soldiers, or one in a zone that counts groups", function()
            local data = { dcsName="z", zoneName="z", coalition=2, center=center, radius=300, pickMaxStock=2 }
            assert.equals(10, CTLDTroopZone:new(data):stockCost(10))
            data.countsGroups = true
            assert.equals(1, CTLDTroopZone:new(data):stockCost(10))
        end)

        it("a zone that counts groups takes back every group, above its initial limit", function()
            local z = CTLDTroopZone:new({ dcsName="z", zoneName="z", coalition=2, center=center, radius=300,
                pickMaxStock=2, countsGroups=true })
            z:restoreStock(1)
            assert.equals(3, z.pickCurrentStock)
        end)

        it("changeRemainingGroups raises the cap and reports the count on the zone's flag", function()
            local flags, setFlag = {}, trigger.action.setUserFlag
            trigger.action.setUserFlag = function(name, value) flags[name] = value end
            local zone = CTLDTroopZone:new({ dcsName="z", zoneName="z", coalition=2, center=center, radius=300,
                pickMaxStock=20, stockFlagName="z_count" })
            local mgr = setmetatable({ _troopZones = { z = zone } }, { __index = CTLDZoneManager })
            zone:consumeStock(6)
            local ok = mgr:changeRemainingGroups("z", 10)
            local reported = flags.z_count
            zone:restoreStock(6)
            trigger.action.setUserFlag = setFlag
            assert.is_true(ok)
            assert.equals(24, reported)
            assert.equals(30, zone.pickCurrentStock)
        end)

        it("a v1 pickup zone of limit 0 starts empty and fills with returned groups", function()
            local gs, getZone = ctld.gs, trigger.misc.getZone
            ctld.gs = function(key)
                if key == "troopZones" then return { { "pickzone1", "none", 0, "yes", 0 } } end
                if key == "wpZones" or key == "logisticUnits" then return {} end
                return gs(key)
            end
            trigger.misc.getZone = function() return { point = center, radius = 300 } end
            local mgr = setmetatable({ _troopZones = {}, _logisticZones = {} }, { __index = CTLDZoneManager })
            local ok, err = pcall(mgr._loadLegacyZones, mgr)
            ctld.gs, trigger.misc.getZone = gs, getZone
            assert.is_true(ok, tostring(err))
            local zone = mgr._troopZones.pickzone1
            local setFlag = trigger.action.setUserFlag
            trigger.action.setUserFlag = function() end
            local empty, atStart = zone.pickCurrentStock, zone:consumeStock(1)
            zone:restoreStock(1)
            local afterReturn = zone:consumeStock(1)
            trigger.action.setUserFlag = setFlag
            assert.equals(0, empty)
            assert.is_false(atStart)
            assert.is_true(afterReturn)
        end)

        for _, case in ipairs({
            { "the flag declared as sixth field holds the limit from the start, and follows a load", 3, 7, 7, 3, 2 },
            { "without a sixth field the <zone>_count flag holds the limit from the start", 3, nil, "pickzone1_count", 3, 2 },
            { "an unlimited zone counts down from 10000 on its declared flag, as v1 did", -1, 7, 7, 10000, 9999 },
        }) do
            local name, limit, declared, flag, atStart, afterLoad = unpack(case)
            it(name, function()
                local gs, getZone, setFlag = ctld.gs, trigger.misc.getZone, trigger.action.setUserFlag
                local flags = {}
                ctld.gs = function(key)
                    if key == "troopZones" then return { { "pickzone1", "none", limit, "yes", 0, declared } } end
                    if key == "wpZones" or key == "logisticUnits" then return {} end
                    return gs(key)
                end
                trigger.misc.getZone = function() return { point = center, radius = 300 } end
                trigger.action.setUserFlag = function(n, v) flags[n] = v end
                local mgr = setmetatable({ _troopZones = {}, _logisticZones = {} }, { __index = CTLDZoneManager })
                local ok, err = pcall(mgr._loadLegacyZones, mgr)
                local started = flags[flag]
                if ok then mgr._troopZones.pickzone1:consumeStock(1) end
                ctld.gs, trigger.misc.getZone, trigger.action.setUserFlag = gs, getZone, setFlag
                assert.is_true(ok, tostring(err))
                assert.equals(atStart, started)
                assert.equals(afterLoad, flags[flag])
            end)
        end

        it("a zone of the v1 troopZones list counts groups", function()
            local gs, getZone = ctld.gs, trigger.misc.getZone
            ctld.gs = function(key)
                if key == "troopZones" then return { { "pickzone1", "none", 2, "yes", 0 } } end
                if key == "wpZones" or key == "logisticUnits" then return {} end
                return gs(key)
            end
            trigger.misc.getZone = function() return { point = center, radius = 300 } end
            local mgr = { _troopZones = {}, _logisticZones = {} }
            setmetatable(mgr, { __index = CTLDZoneManager })
            local ok, err = pcall(mgr._loadLegacyZones, mgr)
            ctld.gs, trigger.misc.getZone = gs, getZone
            assert.is_true(ok, tostring(err))
            assert.is_true(mgr._troopZones.pickzone1.countsGroups)
        end)

        it("limited zone starts at pickMaxStock", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_limited_B", zoneName="limited",
                coalition=2, center=center, radius=300, pickMaxStock=10,
            })
            assert.equals(10, z.pickCurrentStock)
        end)

        it("consumeStock(3) reduces stock and returns true", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_limited_B", zoneName="limited",
                coalition=2, center=center, radius=300, pickMaxStock=10,
            })
            assert.is_true(z:consumeStock(3))
            assert.equals(7, z.pickCurrentStock)
        end)

        it("consumeStock exact remainder empties stock", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_limited_B", zoneName="limited",
                coalition=2, center=center, radius=300, pickMaxStock=10,
            })
            z:consumeStock(10)
            assert.equals(0, z.pickCurrentStock)
        end)

        it("consumeStock on empty stock returns false", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_limited_B", zoneName="limited",
                coalition=2, center=center, radius=300, pickMaxStock=10,
            })
            z:consumeStock(10)
            assert.is_false(z:consumeStock(1))
            assert.equals(0, z.pickCurrentStock)
        end)

        it("restoreStock adds back stock", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_limited_B", zoneName="limited",
                coalition=2, center=center, radius=300, pickMaxStock=10,
            })
            z:consumeStock(10)
            z:restoreStock(5)
            assert.equals(5, z.pickCurrentStock)
        end)

        it("restoreStock is capped at pickMaxStock", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_limited_B", zoneName="limited",
                coalition=2, center=center, radius=300, pickMaxStock=10,
            })
            z:consumeStock(10)
            z:restoreStock(20)
            assert.equals(10, z.pickCurrentStock)
        end)

        it("unlimited zone (pickMaxStock=0) always returns true on consume", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_unlimited_B", zoneName="unlimited",
                coalition=2, center=center, radius=300, pickMaxStock=0,
            })
            assert.is_true(z:consumeStock(100))
            assert.is_true(z:consumeStock(1))
            assert.equals(0, z.pickCurrentStock)
        end)

        it("unlimited zone restoreStock does not raise", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_unlimited_B", zoneName="unlimited",
                coalition=2, center=center, radius=300, pickMaxStock=0,
            })
            assert.has_no_error(function() z:restoreStock(5) end)
        end)

        it("zone without pickup returns false on consume", function()
            local z = CTLDTroopZone:new({
                dcsName="TRZ_nopickup", zoneName="nopickup",
                coalition=0, center=center, radius=300,
            })
            assert.is_false(z:hasPickup())
            assert.is_false(z:consumeStock(1))
        end)

    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDLogisticZone (static)", function()

    local center = {x=5000, y=0, z=3000}
    local lgz

    before_each(function()
        lgz = CTLDLogisticZone:new({
            name="testLGZ", coalition=2,
            center=center, radius=200, active=true,
        })
    end)

    it("getCenter returns the provided center", function()
        local c = lgz:getCenter()
        assert.is_not_nil(c)
        assert.equals(5000, c.x)
        assert.equals(3000, c.z)
    end)

    it("isAlive returns true for static zone (no linkedUnit)", function()
        assert.is_true(lgz:isAlive())
    end)

    it("isDynamic returns false for static zone", function()
        assert.is_false(lgz:isDynamic())
    end)

    it("point at 100 m is inside", function()
        assert.is_true(lgz:isInZone({x=5100,y=0,z=3000}))
    end)

    it("point exactly on edge (200 m) is inside", function()
        assert.is_true(lgz:isInZone({x=5200,y=0,z=3000}))
    end)

    it("point at 201 m is outside", function()
        assert.is_false(lgz:isInZone({x=5201,y=0,z=3000}))
    end)

    it("default cratesPickup service is true", function()
        assert.is_true(lgz.services.cratesPickup)
    end)

    it("default vehicleSpawn service is true", function()
        assert.is_true(lgz.services.vehicleSpawn)
    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDZoneManager dynamic zone methods", function()

    -- DCS stub overrides (save/restore per test block)
    local _origGetZone, _origSmoke, _origGetHeight, _origUnitByName
    local _zoneData, _smokeLog, _unitByName

    before_each(function()
        -- Reset singleton
        CTLDZoneManager._instance = nil

        -- Save originals
        _origGetZone   = trigger.misc.getZone
        _origSmoke     = trigger.action.smoke
        _origGetHeight = land.getHeight
        _origUnitByName = Unit.getByName

        -- Stub state
        _zoneData   = {}
        _smokeLog   = {}
        _unitByName = {}

        trigger.misc.getZone   = function(name) return _zoneData[name] end
        trigger.action.smoke   = function(pt, color) table.insert(_smokeLog, { pt=pt, color=color }) end
        land.getHeight         = function(p) return 10 end
        Unit.getByName         = function(name) return _unitByName[name] end
    end)

    after_each(function()
        trigger.misc.getZone   = _origGetZone
        trigger.action.smoke   = _origSmoke
        land.getHeight         = _origGetHeight
        Unit.getByName         = _origUnitByName
        CTLDZoneManager._instance = nil
    end)

    local function registerZone(name, x, z, r)
        _zoneData[name] = { point = { x=x, z=z }, radius = r or 100 }
    end

    -- ── createExtractZone (U-082) ─────────────────────────────
    describe("createExtractZone (U-082)", function()

        it("valid zone: returns true", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            assert.is_true(zm:createExtractZone("EXZ1", 42, -1))
        end)

        it("valid zone: zone stored in _troopZones", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.is_not_nil(zm._troopZones["EXZ1"])
        end)

        it("objectiveFlag stored as string", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.equals("42", zm._troopZones["EXZ1"].objectiveFlag)
        end)

        it("radius taken from DCS zone data", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.equals(150, zm._troopZones["EXZ1"].radius)
        end)

        it("zone is active=true after create", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.is_true(zm._troopZones["EXZ1"].active)
        end)

        it("hasExtract()==true, hasPickup()==false", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            local z = zm._troopZones["EXZ1"]
            assert.is_true(z:hasExtract())
            assert.is_false(z:hasPickup())
        end)

        it("smoke=-1: no smoke fired", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.equals(0, #_smokeLog)
        end)

        it("smoke>=0: smoke action fired", function()
            registerZone("EXZ2", 3000, 4000, 100)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ2", "objFlag", 1)
            assert.equals(1, #_smokeLog)
        end)

        it("duplicate zone name: returns false", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.is_false(zm:createExtractZone("EXZ1", 99))
        end)

        it("invalid (non-existent) zone: returns false", function()
            local zm = CTLDZoneManager.getInstance()
            assert.is_false(zm:createExtractZone("NO_SUCH_ZONE", 1))
        end)

    end)

    -- ── removeExtractZone (U-082) ─────────────────────────────
    describe("removeExtractZone (U-082)", function()

        it("remove existing zone: returns true", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            assert.is_true(zm:removeExtractZone("EXZ1", 42))
        end)

        it("remove existing zone: zone no longer in _troopZones", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            zm:removeExtractZone("EXZ1", 42)
            assert.is_nil(zm._troopZones["EXZ1"])
        end)

        it("remove non-existent zone: returns false", function()
            local zm = CTLDZoneManager.getInstance()
            assert.is_false(zm:removeExtractZone("NO_ZONE"))
        end)

    end)

    -- ── createExtractZone / removeExtractZone publish OnTroopZoneUpdated ─────
    describe("createExtractZone / removeExtractZone publish OnTroopZoneUpdated", function()

        local function capture(eventName, fn)
            local ed    = EventDispatcher.getInstance()
            local fired = {}
            local cb    = function(p) fired[#fired + 1] = p end
            ed:subscribe(eventName, cb)
            local ok, err = pcall(fn)
            ed:unsubscribe(eventName, cb)
            assert(ok, err)
            return fired
        end

        it("createExtractZone publishes on success", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            local fired = capture("OnTroopZoneUpdated", function()
                zm:createExtractZone("EXZ1", 42, -1)
            end)
            assert.equals(1, #fired)
        end)

        it("createExtractZone does not publish on failure (unresolvable zone)", function()
            local zm = CTLDZoneManager.getInstance()
            local fired = capture("OnTroopZoneUpdated", function()
                zm:createExtractZone("NO_SUCH_ZONE", 1)
            end)
            assert.equals(0, #fired)
        end)

        it("removeExtractZone publishes on success", function()
            registerZone("EXZ1", 1000, 2000, 150)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("EXZ1", 42, -1)
            local fired = capture("OnTroopZoneUpdated", function()
                zm:removeExtractZone("EXZ1", 42)
            end)
            assert.equals(1, #fired)
        end)

        it("removeExtractZone does not publish when the zone is not found", function()
            local zm = CTLDZoneManager.getInstance()
            local fired = capture("OnTroopZoneUpdated", function()
                zm:removeExtractZone("NO_ZONE")
            end)
            assert.equals(0, #fired)
        end)

    end)

    -- ── changeRemainingGroups (U-082) ─────────────────────────
    describe("changeRemainingGroups (U-082)", function()

        it("extract-only zone (no pickup stock): returns false", function()
            registerZone("PKZ1", 500, 500, 80)
            local zm = CTLDZoneManager.getInstance()
            zm:createExtractZone("PKZ1", "f1", -1)
            assert.is_false(zm:changeRemainingGroups("PKZ1", 3))
        end)

        it("pickup zone: +3 increases stock", function()
            local zm = CTLDZoneManager.getInstance()
            local pzone = CTLDTroopZone:new({
                dcsName="PKZ2", zoneName="PKZ2", coalition=2,
                center={x=100,y=10,z=100}, radius=50, pickMaxStock=5, active=true,
            })
            zm._troopZones["PKZ2"] = pzone
            zm:changeRemainingGroups("PKZ2", 3)
            assert.equals(8, pzone.pickCurrentStock)
        end)

        it("pickup zone: -4 decreases stock", function()
            local zm = CTLDZoneManager.getInstance()
            local pzone = CTLDTroopZone:new({
                dcsName="PKZ2", zoneName="PKZ2", coalition=2,
                center={x=100,y=10,z=100}, radius=50, pickMaxStock=5, active=true,
            })
            zm._troopZones["PKZ2"] = pzone
            zm:changeRemainingGroups("PKZ2", 3)
            zm:changeRemainingGroups("PKZ2", -4)
            assert.equals(4, pzone.pickCurrentStock)
        end)

        it("pickup zone: clamped to 0 when amount exceeds stock", function()
            local zm = CTLDZoneManager.getInstance()
            local pzone = CTLDTroopZone:new({
                dcsName="PKZ2", zoneName="PKZ2", coalition=2,
                center={x=100,y=10,z=100}, radius=50, pickMaxStock=5, active=true,
            })
            zm._troopZones["PKZ2"] = pzone
            zm:changeRemainingGroups("PKZ2", -10)
            assert.equals(0, pzone.pickCurrentStock)
        end)

        it("unknown zone name: returns false", function()
            local zm = CTLDZoneManager.getInstance()
            assert.is_false(zm:changeRemainingGroups("NOPE", 1))
        end)

    end)

    -- ── isUnitInZone (U-082) ──────────────────────────────────
    describe("isUnitInZone (U-082)", function()

        it("unit inside extract zone: returns the zone", function()
            local zm = CTLDZoneManager.getInstance()
            local exz = CTLDTroopZone:new({
                dcsName="EXZ3", zoneName="EXZ3", coalition=0,
                center={x=0,y=0,z=0}, radius=200,
                objectiveFlag="myFlag", active=true,
            })
            zm._troopZones["EXZ3"] = exz
            _unitByName["unitInside"] = {
                isExist  = function() return true end,
                getPoint = function() return { x=50, y=0, z=50 } end,
            }
            local found = zm:isUnitInZone("unitInside", "extract")
            assert.is_not_nil(found)
        end)

        it("unit inside extract zone: returns correct zone name", function()
            local zm = CTLDZoneManager.getInstance()
            local exz = CTLDTroopZone:new({
                dcsName="EXZ3", zoneName="EXZ3", coalition=0,
                center={x=0,y=0,z=0}, radius=200,
                objectiveFlag="myFlag", active=true,
            })
            zm._troopZones["EXZ3"] = exz
            _unitByName["unitInside"] = {
                isExist  = function() return true end,
                getPoint = function() return { x=50, y=0, z=50 } end,
            }
            local found = zm:isUnitInZone("unitInside", "extract")
            assert.equals("EXZ3", found.zoneName)
        end)

        it("unit outside all zones: returns nil", function()
            local zm = CTLDZoneManager.getInstance()
            local exz = CTLDTroopZone:new({
                dcsName="EXZ3", zoneName="EXZ3", coalition=0,
                center={x=0,y=0,z=0}, radius=200,
                objectiveFlag="myFlag", active=true,
            })
            zm._troopZones["EXZ3"] = exz
            _unitByName["unitOutside"] = {
                isExist  = function() return true end,
                getPoint = function() return { x=5000, y=0, z=5000 } end,
            }
            assert.is_nil(zm:isUnitInZone("unitOutside", "extract"))
        end)

        it("unit inside extract zone, lookup pickup type: returns nil", function()
            local zm = CTLDZoneManager.getInstance()
            local exz = CTLDTroopZone:new({
                dcsName="EXZ3", zoneName="EXZ3", coalition=0,
                center={x=0,y=0,z=0}, radius=200,
                objectiveFlag="myFlag", active=true,
            })
            zm._troopZones["EXZ3"] = exz
            _unitByName["unitInside"] = {
                isExist  = function() return true end,
                getPoint = function() return { x=50, y=0, z=50 } end,
            }
            assert.is_nil(zm:isUnitInZone("unitInside", "pickup"))
        end)

        it("unknown unit name: returns nil", function()
            local zm = CTLDZoneManager.getInstance()
            assert.is_nil(zm:isUnitInZone("UNKNOWN", "extract"))
        end)

    end)

end)

-- ─────────────────────────────────────────────────────────────
describe("CTLDZoneManager _validateZoneNames startup report (STARTUP-REPORT-UNIFIED)", function()

    local savedMission

    before_each(function()
        ctld.startupReport._entries = {}
        CTLDZoneManager._instance = nil
        savedMission = env.mission
        -- Inject a mission stub with a malformed TRZ zone name
        env.mission = {
            triggers = {
                zones = {
                    { name = "TRZ_" },  -- invalid: missing fields → parse error
                }
            }
        }
    end)

    after_each(function()
        ctld.startupReport._entries = {}
        CTLDZoneManager._instance = nil
        env.mission = savedMission
    end)

    it("malformed TRZ zone adds ERROR to startupReport, no direct outText", function()
        local outTextCalled = false
        local origOT = trigger.action.outText
        trigger.action.outText = function() outTextCalled = true end

        CTLDZoneManager.getInstance()

        trigger.action.outText = origOT

        local found = false
        for _, e in ipairs(ctld.startupReport._entries) do
            if e.severity == "ERROR" and e.source == "ZoneManager" then found = true end
        end
        assert.is_true(found)
        assert.is_false(outTextCalled)
    end)

end)

-- ─────────────────────────────────────────────────────────────
-- Issue #323: `(data.active ~= nil) and data.active or true` never let `false` through.
describe("zone active flag at load (#323)", function()

    local _origGs, _origGetZone

    local function loadLegacy(troopZones, wpZones)
        local zm = setmetatable({ _troopZones = {}, _logisticZones = {} }, CTLDZoneManager)
        ctld.gs = function(k)
            if k == "troopZones"    then return troopZones end
            if k == "wpZones"       then return wpZones end
            if k == "logisticUnits" then return {} end
            return _origGs(k)
        end
        zm:_loadLegacyZones()
        return zm
    end

    before_each(function()
        _origGs      = ctld.gs
        _origGetZone = trigger.misc.getZone
        trigger.misc.getZone = function(_)
            return { point = { x = 0, y = 0, z = 0 }, radius = 100 }
        end
    end)

    after_each(function()
        ctld.gs              = _origGs
        trigger.misc.getZone = _origGetZone
    end)

    it("a troopZones entry marked \"no\" loads inactive, and activate() opens it", function()
        local zm = loadLegacy({ { "pickzone1", "blue", -1, "no", 2 } }, {})
        local z = zm._troopZones["pickzone1"]
        assert.is_false(z.active)
        z:activate()
        assert.is_true(z.active)
    end)

    it("a wpZones entry marked \"no\" loads inactive, and activate() opens it", function()
        local zm = loadLegacy({}, { { "wpzone1", "none", "no", 2 } })
        local z = zm._troopZones["wpzone1"]
        assert.is_false(z.active)
        z:activate()
        assert.is_true(z.active)
    end)

    it("entries marked \"yes\" still load active", function()
        local zm = loadLegacy({ { "pickzone2", "blue", -1, "yes", 2 } }, { { "wpzone2", "none", "yes", 2 } })
        assert.is_true(zm._troopZones["pickzone2"].active)
        assert.is_true(zm._troopZones["wpzone2"].active)
    end)

    it("a troop zone built without an active field is active", function()
        local z = CTLDTroopZone:new({ dcsName = "Z", zoneName = "Z", coalition = 2,
            center = { x = 0, y = 0, z = 0 }, radius = 10 })
        assert.is_true(z.active)
    end)

    it("a logistic zone keeps active = false, and stays active when absent or true", function()
        local base = { name = "L", coalition = 2, center = { x = 0, y = 0, z = 0 }, radius = 10 }
        local off = CTLDLogisticZone:new({ name = "L0", coalition = 2, center = base.center, radius = 10, active = false })
        local on  = CTLDLogisticZone:new({ name = "L1", coalition = 2, center = base.center, radius = 10, active = true })
        local def = CTLDLogisticZone:new(base)
        assert.is_false(off.active)
        assert.is_true(on.active)
        assert.is_true(def.active)
    end)

end)

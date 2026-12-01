---@diagnostic disable
-- tests/ci/unit/beacon_no_map_layer_spec.lua
-- REFACTOR-REMOVE-BEACON-LAYER: the beacon map layer is gone. No menu ever reached it, CTLD v1 had none, "List
-- Beacons" gives the same information, and it drew for every coalition (the enemy would have seen the beacons).
-- A beacon dropped or removed draws and removes nothing on the F10 map, whatever the old layer settings say.
-- ============================================================

describe("CTLDBeaconManager has no beacon map layer", function()

    local mgr, drawn, removedMarks, published
    local saved

    local function newManager()
        local m = setmetatable({}, CTLDBeaconManager)
        m._beacons     = {}
        m._beaconCount = 0
        m._freeVHF, m._usedVHF = {}, {}
        m._freeUHF, m._usedUHF = {}, {}
        m._freeFM,  m._usedFM  = {}, {}
        m:_buildFreqPools()
        local n = 0
        function m:_spawnBeaconUnit()
            n = n + 1
            local gname = "CTLDBeacon-nolayer-" .. n
            return { getName = function() return gname end }
        end
        function m:_destroyBeaconUnits() end
        return m
    end

    before_each(function()
        drawn, removedMarks, published = {}, {}, {}
        saved = {
            loopId = ctld.scheduler._ids["beacon_refresh"],
            circle = trigger.action.circleToAll, text = trigger.action.textToAll,
            removeMark = trigger.action.removeMark, gs = ctld.gs,
            publish = EventDispatcher.getInstance().publish,
        }
        ctld.scheduler._ids["beacon_refresh"] = saved.loopId or -1   -- no real refresh loop in a unit test
        trigger.action.circleToAll = function(...) drawn[#drawn + 1] = { ... } end
        trigger.action.textToAll   = function(...) drawn[#drawn + 1] = { ... } end
        trigger.action.removeMark  = function(id) removedMarks[#removedMarks + 1] = id end
        ctld.gs = function(key)
            -- The removed layer settings, as an older mission configuration may still carry them.
            if key == "beaconLayerEnabled" or key == "beaconAutoRefreshLayer" then return true end
            if key == "deployedBeaconBattery" then return 30 end
            return saved.gs(key)
        end
        local dispatcher = EventDispatcher.getInstance()
        dispatcher.publish = function(self, eventName, payload)
            published[#published + 1] = eventName
            return saved.publish(self, eventName, payload)
        end
        mgr = newManager()
    end)

    after_each(function()
        ctld.scheduler._ids["beacon_refresh"] = saved.loopId
        trigger.action.circleToAll, trigger.action.textToAll = saved.circle, saved.text
        trigger.action.removeMark, ctld.gs = saved.removeMark, saved.gs
        EventDispatcher.getInstance().publish = saved.publish
    end)

    it("offers no layer to toggle, nor any of its drawing helpers", function()
        assert.is_nil(CTLDBeaconManager.toggleLayer)
        assert.is_nil(CTLDBeaconManager._drawBeaconIcon)
        assert.is_nil(CTLDBeaconManager._addBeaconToLayers)
        assert.is_nil(CTLDBeaconManager._removeBeaconFromLayers)
    end)

    it("draws nothing on the F10 map when a beacon is placed, and removes no mark when it goes", function()
        local b = mgr:createAtPoint({ x = 0, y = 0, z = 0 }, coalition.side.BLUE, country.id.USA)
        assert.is_not_nil(b)
        assert.is_true(mgr:removeBeacon(b.name))
        assert.same({}, drawn)
        assert.same({}, removedMarks)
        for _, name in ipairs(published) do assert.is_true(name ~= "OnBeaconLayerToggled", name) end
    end)
end)

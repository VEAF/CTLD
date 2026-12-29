---@diagnostic disable
-- tests/ci/unit/troop_zone_updated_event_spec.lua
-- FIX-TROOP-ZONE-UPDATED-EVENT -- a troop zone that appears, goes, goes dark or lights up again publishes
-- OnTroopZoneUpdated, which CTLDPlayerManager turns into a troop menu refresh for every grounded player.
-- Before the fix, registerFOBAsTroopZone, unregisterTroopZone and setTroopZoneActive published nothing:
-- the pilot who built a FOB and stayed in it got no « Load from » entry, and when a mission moved a
-- zone to the other coalition, a helicopter already on the ground kept the old menu until it took off
-- (reported by VEAF, VMCT CHORE-CAMPAIGN-FOLLOWUPS-2026-12-14 tickets 03 and 04).
-- ============================================================

describe("CTLDZoneManager -- OnTroopZoneUpdated on every troop zone change", function()

    local zm
    local P = { x = 10, y = 0, z = 10 }

    before_each(function()
        ctld.startupReport._entries = {}
        CTLDZoneManager._instance = nil
        EventDispatcher._instance = nil
        zm = CTLDZoneManager.getInstance()
    end)

    after_each(function()
        CTLDZoneManager._instance = nil
        EventDispatcher._instance = nil
        ctld.startupReport._entries = {}
    end)

    local function capture(fn)
        local ed    = EventDispatcher.getInstance()
        local fired = {}
        local cb    = function(p) fired[#fired + 1] = p end
        ed:subscribe("OnTroopZoneUpdated", cb)
        local ok, err = pcall(fn)
        ed:unsubscribe("OnTroopZoneUpdated", cb)
        assert(ok, err)
        return fired
    end

    it("registerFOBAsTroopZone publishes the zone as added", function()
        local fired = capture(function()
            zm:registerFOBAsTroopZone("Deployed FOB #1", P, 150, coalition.side.BLUE)
        end)
        assert.equals(1, #fired)
        assert.same({ { name = "Deployed FOB #1", coalition = coalition.side.BLUE } }, fired[1].unitsAdded)
        assert.same({}, fired[1].unitsRemoved)
    end)

    it("registerFOBAsTroopZone publishes nothing when the zone already exists", function()
        zm:registerFOBAsTroopZone("Deployed FOB #1", P, 150, coalition.side.BLUE)
        local fired = capture(function()
            zm:registerFOBAsTroopZone("Deployed FOB #1", P, 150, coalition.side.BLUE)
        end)
        assert.equals(0, #fired)
    end)

    it("unregisterTroopZone publishes the zone as removed, and nothing for an unknown zone", function()
        zm:registerFOBAsTroopZone("Senaki", P, 3000, coalition.side.RED)
        local fired = capture(function()
            zm:unregisterTroopZone("Senaki")
            zm:unregisterTroopZone("nowhere")
        end)
        assert.equals(1, #fired)
        assert.same({}, fired[1].unitsAdded)
        assert.same({ { name = "Senaki", coalition = coalition.side.RED, reason = "removed" } }, fired[1].unitsRemoved)
    end)

    it("setTroopZoneActive publishes a deactivation as removed and an activation as added", function()
        zm:registerFOBAsTroopZone("Senaki", P, 3000, coalition.side.BLUE)
        local fired = capture(function()
            zm:setTroopZoneActive("Senaki", false)
            zm:setTroopZoneActive("Senaki", true)
            zm:setTroopZoneActive("nowhere", true)
        end)
        assert.equals(2, #fired)
        -- #411: a deactivated zone stays in the list, marked inactive.
        assert.equals(false, fired[1].zones[1].active)
        assert.equals(true, fired[2].zones[1].active)
        assert.same({ { name = "Senaki", coalition = coalition.side.BLUE, reason = "deactivated" } }, fired[1].unitsRemoved)
        assert.same({ { name = "Senaki", coalition = coalition.side.BLUE } }, fired[2].unitsAdded)
    end)

    it("a change of hands (unregister, register under the other side) publishes both", function()
        zm:registerFOBAsTroopZone("Senaki", P, 3000, coalition.side.RED)
        local fired = capture(function()
            zm:unregisterTroopZone("Senaki")
            zm:registerFOBAsTroopZone("Senaki", P, 3000, coalition.side.BLUE)
        end)
        assert.equals(2, #fired)
        assert.equals(coalition.side.BLUE, fired[2].unitsAdded[1].coalition)
    end)

end)

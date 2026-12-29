---@diagnostic disable
-- tests/ci/functional/fob_sites_spec.lua
-- VEAF/CTLD#449, #450, #451: FOBs under construction, announcements, beacon.

describe("a FOB under construction (#449)", function()
    local fm, gs, getTime, now

    before_each(function()
        CTLDFOBManager._instance = nil
        fm = CTLDFOBManager.getInstance()
        gs, getTime, now = ctld.gs, timer.getTime, 1000
        ctld.gs = function(k) if k == "fobMinDistanceFromZones" then return 500 end return gs(k) end
        timer.getTime = function() return now end
    end)

    after_each(function()
        ctld.gs, timer.getTime = gs, getTime
        CTLDFOBManager._instance = nil
    end)

    local here, near, far = { x = 0, y = 0, z = 0 }, { x = 100, y = 0, z = 0 }, { x = 900, y = 0, z = 0 }

    it("blocks another one of its side nearby, not the other side nor farther away", function()
        fm:reserveSite(here, 2)
        assert.is_false((fm:checkSpatialGuards(near, 2)))
        assert.is_true((fm:checkSpatialGuards(near, 1)))
        assert.is_true((fm:checkSpatialGuards(far, 2)))
    end)

    it("frees the place once released, or after a construction that never ended", function()
        local site = fm:reserveSite(here, 2)
        fm:releaseSite(site)
        assert.is_true((fm:checkSpatialGuards(near, 2)))
        fm:reserveSite(here, 2)
        now = now + 181
        assert.is_true((fm:checkSpatialGuards(near, 2)))
    end)

    it("keeps its beacon when the aircraft that started it is gone (#451)", function()
        local beacons, getByName, said = 0, Unit.getByName, {}
        local bm = CTLDBeaconManager.getInstance()
        local createAtPoint, out = bm.createAtPoint, trigger.action.outTextForCoalition
        local zm = CTLDZoneManager.getInstance()
        local register = zm.registerFOBAsLogistic
        zm.registerFOBAsLogistic = function() end
        Unit.getByName = function() return nil end
        bm.createAtPoint = function()
            beacons = beacons + 1
            return { freqText = function() return "freq" end }
        end
        trigger.action.outTextForCoalition = function(_, m) said[#said + 1] = m end
        local site = fm:reserveSite(here, 2)
        local ok, err = pcall(fm._registerDeployedFOB, fm, { _params = { centroid = here, coalitionId = 2,
            countryId = 2, transportName = "gone", site = site } })
        Unit.getByName, bm.createAtPoint, trigger.action.outTextForCoalition = getByName, createAtPoint, out
        zm.registerFOBAsLogistic = register
        assert.is_true(ok, tostring(err))
        assert.equals(1, beacons)
        assert.equals(1, #said)
        assert.equals(0, #fm._sites)
    end)
end)

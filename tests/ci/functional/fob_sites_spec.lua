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

    it("reserves its site and hands the player's name to the scene when started from the menu (#449, #450)", function()
        local saved = { cm = CTLDCrateManager.getInstance, sm = CTLDSceneManager.getInstance,
                        zm = CTLDZoneManager.getInstance, inAir = ctld.utils.inAir,
                        name = ctld.utils.getPlayerNameOrType }
        local params
        CTLDCrateManager.getInstance = function()
            return { getCratesInRange = function()
                         return { { crateName = "c", coalition = 2, descriptor = { unit = "FOB" } } }
                     end,
                     destroyCrate = function() end }
        end
        CTLDSceneManager.getInstance = function()
            return { getModel = function() return { crate = { fobCompatible = true, cratesRequired = 1 } } end,
                     playScene = function(_, _, _, p) params = p return {} end }
        end
        CTLDZoneManager.getInstance = function()
            return { getLogisticZoneAtPoint = function() return nil end,
                     getLogisticZonesForCoalition = function() return {} end }
        end
        ctld.utils.inAir = function() return false end
        ctld.utils.getPlayerNameOrType = function() return "Alice" end
        local transport = { getPoint = function() return here end, getCoalition = function() return 2 end,
                            getCountry = function() return 2 end, getName = function() return "slot" end,
                            getPosition = function() return { p = here, x = { x = 1, y = 0, z = 0 } } end,
                            isExist = function() return true end,
                            getGroup = function() return { getID = function() return 1 end } end }
        local ok, err = pcall(fm.unpackFOBCrates, fm, transport, "slot", "FOB")
        CTLDCrateManager.getInstance, CTLDSceneManager.getInstance = saved.cm, saved.sm
        CTLDZoneManager.getInstance, ctld.utils.inAir = saved.zm, saved.inAir
        ctld.utils.getPlayerNameOrType = saved.name
        assert.is_true(ok, tostring(err))
        assert.equals("Alice", params.playerName)
        assert.equals(params.site, fm._sites[1])
    end)

    it("is announced by the scene only when nobody started it, and never by slot name (#450)", function()
        -- The test loader does not load the scenes: read the model without registering it for the other specs.
        local manager, model = CTLDSceneManager.getInstance(), nil
        local register = manager.registerSceneModel
        manager.registerSceneModel = function(_, m) model = m end
        local i18n = ctld.i18n   -- its own strings must not reach the dictionaries the other specs audit
        ctld.i18n = { en = {}, fr = {}, es = {}, ko = {} }
        dofile("src/scenes/CTLD_fobScene.lua")
        manager.registerSceneModel, ctld.i18n = register, i18n
        local out, said = trigger.action.outTextForCoalition, {}
        trigger.action.outTextForCoalition = function(_, m) said[#said + 1] = m end
        -- The end announcement is the step before the registration, the last one.
        local established = model.steps[#model.steps - 1].func
        local function ctx(params) return { scene = { _coalitionId = 2, _params = params },
                                            unit = { getName = function() return "slot" end } } end
        established(ctx({ player = "slot", playerName = "Alice" }))
        established(ctx({ player = "auto-unpack" }))
        trigger.action.outTextForCoalition = out
        assert.equals(ctld.tr("FOB established by %1 - logistics hub now active.", "Alice"), said[1])
        assert.equals(ctld.tr("FOB established - logistics hub now active."), said[2])
    end)
end)

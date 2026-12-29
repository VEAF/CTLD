---@diagnostic disable
-- tests/ci/functional/issues_batch6_spec.lua
-- VEAF/CTLD#453, #455, #456, #460, #461, #462, #463.

local function swap(tbl, key, value, restores)
    local orig = tbl[key]
    tbl[key] = value
    restores[#restores + 1] = function() tbl[key] = orig end
end

describe("FIX-ISSUES-BATCH-6", function()
    setup(function()
        if not CTLDSceneManager.getInstance():getModel("mineField") then
            local root = debug.getinfo(1, "S").source:sub(2):gsub("tests[/\\]ci[/\\]functional[/\\].*$", "")
            local dictionaries = ctldTestSettings.borrowDictionaries()
            for _, lang in ipairs({ "en", "fr", "es", "ko" }) do ctld.i18n[lang] = ctld.i18n[lang] or {} end
            dofile(root .. "src/scenes/CTLD_mineFieldScene.lua")
            dictionaries.restore()
        end
    end)

    local restores, toAll, toGroup, toCoalition

    before_each(function()
        restores, toAll, toGroup, toCoalition = {}, {}, {}, {}
        swap(trigger.action, "outText", function(m) toAll[#toAll + 1] = m end, restores)
        swap(trigger.action, "outTextForGroup", function(_, m) toGroup[#toGroup + 1] = m end, restores)
        swap(trigger.action, "outTextForCoalition", function(c, m)
            toCoalition[#toCoalition + 1] = { side = c, text = m }
        end, restores)
    end)

    after_each(function()
        for i = #restores, 1, -1 do restores[i]() end
    end)

    describe("#453 the side given to the spawn script functions", function()
        it("accepts a name in any case and the DCS constants", function()
            for _, red in ipairs({ "red", "RED", coalition.side.RED }) do
                assert.equals(coalition.side.RED, ctld.utils.sideOf(red))
            end
            for _, blue in ipairs({ "blue", "Blue", coalition.side.BLUE }) do
                assert.equals(coalition.side.BLUE, ctld.utils.sideOf(blue))
            end
        end)

        it("keeps blue for anything else", function()
            assert.equals(coalition.side.BLUE, ctld.utils.sideOf(nil))
            assert.equals(coalition.side.BLUE, ctld.utils.sideOf("green"))
        end)
    end)

    describe("#456 AA assembly failure messages", function()
        local function assemble(allCrates)
            CTLDCrateAssemblyManager._instance = nil
            local heli = {
                getCoalition = function() return coalition.side.BLUE end,
                getGroup = function() return { getID = function() return 1 end } end,
            }
            swap(ctld.utils, "getGroupId", function() return 1 end, restores)
            local template = { name = "HAWK AA System", parts = {
                { DCSTypename = "Hawk ln",  desc = "HAWK Launcher" },
                { DCSTypename = "Hawk sr",  desc = "HAWK Search Radar" },
            } }
            heli.getPoint = function() return { x = 0, y = 0, z = 0 } end
            heli.getPosition = function()
                return { x = { x = 1, y = 0, z = 0 }, p = { x = 0, y = 0, z = 0 } }
            end
            CTLDCrateAssemblyManager.getInstance():_assemble(heli, { descriptor = {} }, allCrates, template, 500)
        end

        it("names each missing part once and leaves no placeholder", function()
            assemble({})
            assert.equals(1, #toGroup)
            local msg = toGroup[1]
            assert.is_nil(msg:find("%%%d"), msg)
            local _, launchers = msg:gsub("HAWK Launcher", "")
            local _, names = msg:gsub("HAWK AA System", "")
            assert.equals(1, launchers)
            assert.equals(1, names)
            assert.is_truthy(msg:find("HAWK Search Radar", 1, true))
        end)
    end)

    describe("#460 no beacon to remove", function()
        it("tells the asking group only, with the configured radius", function()
            CTLDBeaconManager._instance = nil
            local m = CTLDBeaconManager.getInstance()
            swap(ctld.utils, "getGroupId", function() return 1 end, restores)
            swap(ctld, "gs", (function(orig) return function(k)
                if k == "beaconRemovalRadius" then return 250 end
                return orig(k)
            end end)(ctld.gs), restores)
            m:removeClosestBeacon({
                getPoint = function() return { x = 0, y = 0, z = 0 } end,
                getCoalition = function() return coalition.side.BLUE end,
            }, "Alice")
            assert.equals(0, #toAll)
            assert.equals(1, #toGroup)
            assert.is_truthy(toGroup[1]:find("250", 1, true), toGroup[1])
        end)
    end)

    describe("#461 / #462 what a JTAC may lase", function()
        local function unit(active, airborne)
            return { isActive = function() return active end, inAir = function() return airborne end,
                     getPoint = function() return { x = 0, y = 100, z = 0 } end,
                     getVelocity = function() return { x = 30, y = 0, z = 0 } end }
        end

        it("refuses an aircraft in flight and an inactive unit", function()
            assert.is_true(CTLDJTACDetector.isGroundTarget(unit(true, false)))
            assert.is_false(CTLDJTACDetector.isGroundTarget(unit(true, true)))
            assert.is_false(CTLDJTACDetector.isGroundTarget(unit(false, false)))
        end)

        it("measures the range in a straight line", function()
            local here = { x = 0, y = 0, z = 0 }
            assert.is_true(CTLDJTACDetector.inRange(here, { x = 600, y = 0, z = 800 }, 1000))
            assert.is_false(CTLDJTACDetector.inRange(here, { x = 600, y = 100, z = 800 }, 1000))
        end)
    end)

    describe("#463 scene messages stay in the deploying coalition", function()
        local function lastStepWithMessage(scene, key)
            for i = #scene.steps, 1, -1 do
                local before = #toCoalition + #toAll
                pcall(scene.steps[i].func, {
                    unit  = { getName = function() return "Alice" end },
                    scene = { _coalitionId = coalition.side.RED },
                })
                if #toCoalition + #toAll > before then return end
            end
        end

        it("mine field deployment", function()
            local mineFieldScene = CTLDSceneManager.getInstance():getModel("mineField")
            swap(mineFieldScene, "setLandMine", function() return true end, restores)
            lastStepWithMessage(mineFieldScene)
            assert.equals(0, #toAll)
            assert.equals(1, #toCoalition)
            assert.equals(coalition.side.RED, toCoalition[1].side)
        end)
    end)

    describe("#455 a slingload lost by flying too fast", function()
        it("leaves no weight on the helicopter", function()
            CTLDCrateManager._instance = nil
            local m = CTLDCrateManager.getInstance()
            local transport = {
                getName = function() return "heli" end,
                isExist = function() return true end,
                getVelocity = function() return { x = 80, y = 0, z = 0 } end,
                getTypeName = function() return "UH-1H" end,
                getCoalition = function() return coalition.side.BLUE end,
            }
            local settings = { enableHoverSlingload = true, maxSlingloadSpeed = 26,
                               capabilitiesByType = { ["UH-1H"] = { canSlingload = true } } }
            swap(ctld, "gs", (function(orig) return function(k)
                if settings[k] ~= nil then return settings[k] end
                return orig(k)
            end end)(ctld.gs), restores)
            swap(Unit, "getByName", function() return transport end, restores)
            swap(ctld.utils, "inAir", function() return true end, restores)
            swap(ctld.scheduler, "schedule", function() end, restores)
            swap(CTLDPlayerManager.getInstance(), "_players",
                { heli = { typeName = "UH-1H", groupId = 1 } }, restores)
            m.crates.lost = { crateName = "lost", inTransitOnSlingload = true, loadedBy = transport,
                              descriptor = { desc = "Humvee" }, destroy = function() end,
                              isLoaded = function() return true end, isOnGround = function() return false end }
            local carriedAtUpdate
            swap(ctld.utils, "updateTransportWeight", function()
                carriedAtUpdate = m.crates.lost ~= nil
            end, restores)

            m:checkHoverStatus()

            assert.is_false(carriedAtUpdate)
            CTLDCrateManager._instance = nil
        end)
    end)

    describe("review follow-ups", function()
        it("keeps a parked aircraft that reads 'in the air' as a ground target", function()
            swap(land, "getHeight", function() return 0 end, restores)
            assert.is_true(CTLDJTACDetector.isGroundTarget({
                inAir = function() return true end,
                getPoint = function() return { x = 0, y = 1, z = 0 } end,
                getVelocity = function() return { x = 0, y = 0, z = 0 } end,
            }))
        end)

        it("leaves a flying aircraft out of the target search", function()
            local function enemy(name, airborne)
                return {
                    getCoalition = function() return coalition.side.RED end,
                    getID = function() return 1 end,
                    isExist = function() return true end,
                    getLife = function() return 10 end,
                    inAir = function() return airborne end,
                    getDesc = function() return { attributes = {} } end,
                    getPoint = function() return { x = 100, y = airborne and 200 or 0, z = 0 } end,
                    getVelocity = function() return { x = airborne and 30 or 0, y = 0, z = 0 } end,
                    getName = function() return name end,
                    getTypeName = function() return name end,
                }
            end
            swap(world, "searchObjects", function(_, _, found)
                found(enemy("Mi-8MT", true))
                found(enemy("Ural-375", false))
            end, restores)
            swap(world, "VolumeType", world.VolumeType or { SPHERE = 1 }, restores)
            swap(land, "isVisible", function() return true end, restores)
            swap(land, "getHeight", function() return 0 end, restores)
            local jtac = {
                isExist = function() return true end,
                getPoint = function() return { x = 0, y = 0, z = 0 } end,
                getCoalition = function() return coalition.side.BLUE end,
            }
            local found = CTLDJTACDetector.findAllVisibleEnemies(jtac, "all", 10000)
            assert.equals(1, #found)
            assert.equals("Ural-375", found[1].unitName)
        end)

        it("passes a DCS constant through the troop, crate and beacon script functions", function()
            local troopSide, crateSide, beaconSide
            local tm = CTLDTroopManager.getInstance()
            swap(ctld.utils, "resolveCountryId", function(side) troopSide = side return 1 end, restores)
            swap(tm, "_resolveTemplateForLegacy", function() return nil end, restores)
            tm:spawnGroupAtPoint(coalition.side.RED, 2, { x = 0, y = 0, z = 0 }, 0)

            local cm = CTLDCrateManager.getInstance()
            swap(cm, "findDescriptorByWeight", function() return {} end, restores)
            swap(cm, "spawnCrate", function(_, _, _, side) crateSide = side end, restores)
            cm:spawnCrateAtPoint(coalition.side.RED, 1, { x = 0, y = 0, z = 0 })

            local bm = CTLDBeaconManager.getInstance()
            swap(trigger.misc, "getZone", function() return { point = { x = 0, y = 0, z = 0 } } end, restores)
            swap(bm, "createAtPoint", function(_, _, side) beaconSide = side end, restores)
            bm:createAtZone("zone", coalition.side.RED, 60)

            assert.equals(coalition.side.RED, troopSide)
            assert.equals(coalition.side.RED, crateSide)
            assert.equals(coalition.side.RED, beaconSide)
        end)

        it("sends a neutral scene's message to everyone", function()
            ctld.utils.outTextForSide(coalition.side.NEUTRAL, "done", 10)
            ctld.utils.outTextForSide(coalition.side.RED, "done", 10)
            assert.equals(1, #toAll)
            assert.equals(1, #toCoalition)
        end)
    end)
end)

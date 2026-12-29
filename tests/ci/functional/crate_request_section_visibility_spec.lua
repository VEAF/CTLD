---@diagnostic disable
-- tests/ci/functional/crate_request_section_visibility_spec.lua
-- FEAT-CRATE-SECTION-VISIBILITY ticket 01 -- the Request Equipment menu leaves out a crate section listed in
-- hiddenCrateSections, and any section with nothing the player can request (empty, the other coalition's crates
-- only, JTAC crates only while JTAC drops are off). A hidden section's crates stay found by weight. An unknown
-- hidden name is ignored and logged once. The menu is built by the real builder over a real zone manager.
-- ============================================================

describe("Request Equipment -- crate section visibility", function()

    local tr = ctld.tr
    local ROOT = tr("CTLD")
    local PLAYER_UNIT = "UH1_vis"
    local ZONE = "LGZ_log1_B"
    local CX, CZ = 100, 200

    local CRATES = {
        ["Alpha"]    = { { unit = "M1043 HMMWV Armament", desc = "Alpha crate", weight = 9001.01, cratesRequired = 1, side = 2 } },
        ["Bravo"]    = { { unit = "M1045 HMMWV TOW", desc = "Bravo crate", weight = 9001.02, cratesRequired = 1, side = 2 } },
        ["RedOnly"]  = { { unit = "BTR-80", desc = "Red crate", weight = 9001.03, cratesRequired = 1, side = 1 } },
        ["Empty"]    = {},
        ["JtacOnly"] = { { unit = "Hummer", desc = "JTAC crate", weight = 9001.04, cratesRequired = 1, side = 2, isJTAC = true } },
    }

    local hidden, jtacDrops
    local savedMission, savedGetZone, origGetByName, origInAir, origOutText, origGs, origLog
    local logLines

    local function resetSingletons()
        ctld.MenuManager._instance   = nil
        CTLDPlayerManager._instance  = nil
        CTLDTroopManager._instance   = nil
        CTLDCrateManager._instance   = nil
        CTLDVehicleSpawner._instance = nil
        CTLDFOBManager._instance     = nil
        CTLDBeaconManager._instance  = nil
        CTLDReconManager._instance   = nil
        CTLDJTACManager._instance    = nil
        CTLDZoneManager._instance    = nil
        EventDispatcher._instance    = nil
        CTLDDCSEventBridge._instance = nil
    end

    -- Create the managers after the settings are chosen: the crate catalogue is processed at creation.
    local function start()
        EventDispatcher.getInstance()
        CTLDDCSEventBridge.getInstance()
        CTLDZoneManager.getInstance()
        CTLDPlayerManager.getInstance()
        CTLDTroopManager.getInstance()
        CTLDVehicleSpawner.getInstance()
        CTLDCrateManager.getInstance()
        CTLDFOBManager.getInstance()
        CTLDBeaconManager.getInstance()
        CTLDReconManager.getInstance()
        CTLDJTACManager.getInstance()
    end

    -- The section submenus the player sees under the logistics zone.
    local function sectionsShown()
        start()
        local playerObj = {
            unitName = PLAYER_UNIT, groupId = 9911, groupName = "Grp_vis", coalition = coalition.side.BLUE,
            typeName = "UH-1H", isTransport = true, canCarryVehicles = false,
        }
        CTLDPlayerManager.getInstance():buildMenu(playerObj)
        local menu = ctld.MenuManager:getInstance():getMenuByGroupId(playerObj.groupId)
        local zoneNode = menu:_getNode({ ROOT, tr("Request Equipment"), ZONE })
        assert.is_not_nil(zoneNode, "no logistics zone submenu")
        local names = {}
        for _, child in ipairs(zoneNode.children or {}) do names[child.name] = true end
        return names
    end

    local function warningsAbout(name)
        local n = 0
        for _, l in ipairs(logLines) do
            if l:find(name, 1, true) then n = n + 1 end
        end
        return n
    end

    before_each(function()
        ctld.startupReport._entries = {}
        resetSingletons()
        hidden, jtacDrops = nil, false
        logLines = {}
        savedMission = env.mission
        savedGetZone = trigger.misc.getZone
        trigger.misc.getZone = function(_) return { point = { x = CX, y = 0, z = CZ }, radius = 300 } end
        env.mission = { triggers = { zones = { { name = ZONE } } } }

        origGs = ctld.gs
        ctld.gs = function(k)
            if k == "spawnableCrates" then return CRATES end
            if k == "hiddenCrateSections" then return hidden end
            if k == "JTAC_dropEnabled" then return jtacDrops end
            return origGs(k)
        end
        origLog = ctld.utils.log
        ctld.utils.log = function(level, fmt, ...)
            local ok, msg = pcall(string.format, fmt, ...)
            logLines[#logLines + 1] = level .. " " .. (ok and msg or tostring(fmt))
        end

        origGetByName = Unit.getByName
        Unit.getByName = function(n)
            if n == PLAYER_UNIT then
                return {
                    getName       = function() return PLAYER_UNIT end,
                    getTypeName   = function() return "UH-1H" end,
                    getCoalition  = function() return coalition.side.BLUE end,
                    getPoint      = function() return { x = CX, y = 0, z = CZ } end,
                    getPosition   = function()
                        return { p = { x = CX, y = 0, z = CZ }, x = { x = 1, y = 0, z = 0 },
                                 y = { x = 0, y = 1, z = 0 }, z = { x = 0, y = 0, z = 1 } }
                    end,
                    getPlayerName = function() return "tester" end,
                    isExist       = function() return true end,
                    inAir         = function() return false end,
                    getGroup      = function() return { getID = function() return 9911 end } end,
                }
            end
            return origGetByName and origGetByName(n) or nil
        end
        origInAir = ctld.utils.inAir
        ctld.utils.inAir = function() return false end
        origOutText = trigger.action.outTextForGroup
        trigger.action.outTextForGroup = function() end
    end)

    after_each(function()
        Unit.getByName                 = origGetByName
        ctld.utils.inAir               = origInAir
        ctld.gs                        = origGs
        ctld.utils.log                 = origLog
        trigger.action.outTextForGroup = origOutText
        env.mission                    = savedMission
        trigger.misc.getZone           = savedGetZone
        resetSingletons()
        ctld.startupReport._entries = {}
    end)

    it("without the setting, shows every section that has something to request", function()
        local shown = sectionsShown()
        assert.is_true(shown["Alpha"])
        assert.is_true(shown["Bravo"])
    end)

    it("leaves out an empty section", function()
        assert.is_nil(sectionsShown()["Empty"])
    end)

    it("leaves out a section holding only the other coalition's crates", function()
        assert.is_nil(sectionsShown()["RedOnly"])
    end)

    it("leaves out a JTAC-only section while JTAC drops are off, and shows it when they are on", function()
        assert.is_nil(sectionsShown()["JtacOnly"])
        resetSingletons()
        jtacDrops = true
        assert.is_true(sectionsShown()["JtacOnly"])
    end)

    it("leaves out a hidden section and keeps the others", function()
        hidden = { "Alpha" }
        local shown = sectionsShown()
        assert.is_nil(shown["Alpha"])
        assert.is_true(shown["Bravo"])
    end)

    it("hides the section a scene crate creates at run time, without calling it unknown", function()
        hidden = { "Both" }
        start()
        CTLDCrateManager.getInstance():_injectSceneCrate("Hidden Scene",
            { crate = { weight = 9099.09, i18nKey = "Hidden Scene Crate", cratesRequired = 1 } })
        assert.is_nil(sectionsShown()["Both"])
        assert.equals(0, warningsAbout("'Both'"))
    end)

    it("still finds a hidden section's crate by its weight", function()
        hidden = { "Alpha" }
        start()
        local d = CTLDCrateManager.getInstance():findDescriptorByWeight(9001.01)
        assert.is_not_nil(d, "the hidden section's crate is no longer found by weight")
        assert.equals("M1043 HMMWV Armament", d.unit)
    end)

    it("ignores an unknown hidden name and logs it once", function()
        hidden = { "No Such Section" }
        local shown = sectionsShown()
        assert.is_true(shown["Alpha"])
        assert.is_true(shown["Bravo"])
        -- A second menu build must not log it again.
        CTLDPlayerManager.getInstance():buildMenu({
            unitName = PLAYER_UNIT, groupId = 9911, groupName = "Grp_vis", coalition = coalition.side.BLUE,
            typeName = "UH-1H", isTransport = true, canCarryVehicles = false,
        })
        assert.equals(1, warningsAbout("No Such Section"))
    end)
end)

---@diagnostic disable
-- FIX-UNPACK-FALSE-SUCCESS: the Unpack Crate click announces "<equipment> unpacked successfully!" only when the group was created.
-- _spawnUnpacked answers true (created), false (DCS refused: the pilot is told) or nil (nothing attempted: JTAC limit reached,
-- missing data); nil used to be announced as a success. The menu is built by the real builder and the callback is the real one read
-- back from the menu node; the object creation is a double that can be made to succeed or to fail.
-- ============================================================

describe("Unpack Crate announces only what was created", function()

    local tr = ctld.tr
    local ROOT = tr("CTLD")
    local PLAYER_UNIT = "UH2_up1"
    local CX, CZ = 100, 200
    local SUCCESS = "Test Jeep unpacked successfully!"
    local FAILURE = "Unpack failed: the equipment could not be created."
    local LIMIT   = "JTAC limit reached for your coalition."

    local origGetByName, origInAir, origOutText, origGs, origLog, origSpawn, origPositions, origPostSpawn
    local messages, logs, spawnResult, jtacLimit, noPosition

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

    local function said(text)
        for _, m in ipairs(messages) do if m == text then return true end end
        return false
    end

    local function logged(level, pattern)
        for _, l in ipairs(logs) do
            if l.level == level and l.text:find(pattern, 1, true) then return true end
        end
        return false
    end

    -- Put one unpackable crate next to the pilot, build the menu, and click the Unpack Crate entry.
    local function unpack(isJTAC)
        local desc = { desc = "Test Jeep", unit = "Hummer", weight = 100, cratesRequired = 1, isJTAC = isJTAC }
        local cm = CTLDCrateManager.getInstance()
        local crate = CTLDCrate:new({
            crateName = "unp1", descriptor = desc, spawnMethod = CTLDCrate.SPAWN_METHOD.CRATE_SPAWN,
            position = { x = CX + 5, y = 0, z = CZ }, coalition = coalition.side.BLUE,
        })
        crate.dcsStatic = { isExist = function() return true end, getPoint = function() return { x = CX + 5, y = 0, z = CZ } end,
                            destroy = function() end }
        cm.crates["unp1"] = crate

        local playerObj = {
            unitName = PLAYER_UNIT, groupId = 9904, groupName = "Grp_up1", coalition = coalition.side.BLUE,
            typeName = "UH-1H", isTransport = true, canCarryVehicles = false,
        }
        CTLDPlayerManager.getInstance()._players[PLAYER_UNIT] = playerObj
        CTLDPlayerManager.getInstance():buildMenu(playerObj)
        local menu = ctld.MenuManager:getInstance():getMenuByGroupId(playerObj.groupId)
        local node = menu:_getNode({ ROOT, tr("Crate Commands"), tr("Unpack Crate") })
        local cmd
        for _, child in ipairs(node.children or {}) do
            if child.type == "command" and child.anyArgument and child.anyArgument.unitType == "Hummer" then cmd = child end
        end
        assert.is_not_nil(cmd, "Unpack Crate lists no entry for the crate next to the pilot")
        cmd.functionToCall(cmd.anyArgument)
    end

    before_each(function()
        ctld.startupReport._entries = {}
        resetSingletons()
        messages, logs, spawnResult, jtacLimit, noPosition = {}, {}, true, nil, false
        origGs, origLog = ctld.gs, ctld.utils.log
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

        origGetByName = Unit.getByName
        Unit.getByName = function(n)
            if n == PLAYER_UNIT then
                return {
                    getName       = function() return PLAYER_UNIT end,
                    getTypeName   = function() return "UH-1H" end,
                    getCoalition  = function() return coalition.side.BLUE end,
                    getCountry    = function() return country.id.USA end,
                    getPoint      = function() return { x = CX, y = 0, z = CZ } end,
                    getPosition   = function()
                        return { p = { x = CX, y = 0, z = CZ }, x = { x = 1, y = 0, z = 0 },
                                 y = { x = 0, y = 1, z = 0 }, z = { x = 0, y = 0, z = 1 } }
                    end,
                    getDesc       = function() return { box = { min = { x = -8, y = -1.6, z = -1.6 }, max = { x = 4, y = 1.6, z = 1.6 } } } end,
                    getPlayerName = function() return "tester" end,
                    isExist       = function() return true end,
                    inAir         = function() return false end,
                    getGroup      = function() return { getID = function() return 9904 end } end,
                }
            end
            return origGetByName and origGetByName(n) or nil
        end
        origInAir = ctld.utils.inAir
        ctld.utils.inAir = function() return false end
        origOutText = trigger.action.outTextForGroup
        trigger.action.outTextForGroup = function(_, text) messages[#messages + 1] = text end
        ctld.utils.log = function(level, fmt, ...)
            logs[#logs + 1] = { level = level, text = select("#", ...) > 0 and string.format(fmt, ...) or fmt }
        end
        ctld.gs = function(k)
            if k == "JTAC_LIMIT_BLUE" and jtacLimit ~= nil then return jtacLimit end
            return origGs(k)
        end
        origSpawn = ctld.utils.spawnFromDescriptor
        ctld.utils.spawnFromDescriptor = function() return spawnResult, spawnResult and nil or "refused" end
        origPositions = ctld.utils.getSpawnObjectPositions
        ctld.utils.getSpawnObjectPositions = function(...)
            if noPosition then return { positions = {} } end
            return origPositions(...)
        end
        origPostSpawn = CTLDCrateManager._dispatchPostSpawn
        CTLDCrateManager._dispatchPostSpawn = function() end
    end)

    after_each(function()
        Unit.getByName                 = origGetByName
        ctld.utils.inAir               = origInAir
        ctld.utils.log                 = origLog
        ctld.gs                        = origGs
        ctld.utils.spawnFromDescriptor = origSpawn
        ctld.utils.getSpawnObjectPositions = origPositions
        CTLDCrateManager._dispatchPostSpawn = origPostSpawn
        trigger.action.outTextForGroup = origOutText
        resetSingletons()
        ctld.startupReport._entries = {}
    end)

    it("announces the success when the equipment was created (control)", function()
        unpack(false)
        assert.is_true(said(SUCCESS))
        assert.is_false(said(FAILURE))
    end)

    it("announces only the refusal when the JTAC limit of the coalition is reached", function()
        jtacLimit = 0
        unpack(true)
        assert.is_true(said(LIMIT))
        assert.is_false(said(SUCCESS))
    end)

    it("announces only the failure when DCS refuses the group", function()
        spawnResult = false
        unpack(false)
        assert.is_true(said(FAILURE))
        assert.is_false(said(SUCCESS))
    end)

    it("announces no success and logs the click when no spawn position was found", function()
        noPosition = true
        unpack(false)
        assert.is_false(said(SUCCESS))
        assert.is_true(logged("WARNING", "Unpack Crate — nothing attempted"))
    end)

    -- FIX-CREATE-BEFORE-DESTROY (ADR 0028): the crates are consumed only once the equipment exists.
    describe("keeps the crates on the ground until the equipment exists", function()

        local function crateStillThere()
            local c = CTLDCrateManager.getInstance().crates["unp1"]
            return c ~= nil and c:isOnGround()
        end

        it("consumes the crate when the equipment was created (control)", function()
            unpack(false)
            assert.is_nil(CTLDCrateManager.getInstance().crates["unp1"])
        end)

        it("keeps the crate, publishing no unpack event, when DCS refuses the group", function()
            spawnResult = false
            local fired = 0
            local ed = EventDispatcher.getInstance()
            local cb = function() fired = fired + 1 end
            ed:subscribe("OnCrateUnpacked", cb)
            unpack(false)
            ed:unsubscribe("OnCrateUnpacked", cb)
            assert.is_true(crateStillThere())
            assert.equals(0, fired)
        end)

        it("keeps the crate when the JTAC limit of the coalition is reached", function()
            jtacLimit = 0
            unpack(true)
            assert.is_true(crateStillThere())
        end)

        -- FEAT-VMCT-V1-PARITY (issue #328): the unpack event names the group the crate became.
        local function unpackedPayloads(gesture)
            local created
            ctld.utils.spawnFromDescriptor = function(_, _, unitDef) created = unitDef.name; return true end
            local fired = {}
            local ed = EventDispatcher.getInstance()
            local cb = function(p) fired[#fired + 1] = p end
            ed:subscribe("OnCrateUnpacked", cb)
            gesture()
            ed:unsubscribe("OnCrateUnpacked", cb)
            return fired, created
        end

        it("names the created group in OnCrateUnpacked", function()
            local fired, created = unpackedPayloads(function() unpack(false) end)
            assert.equals(1, #fired)
            assert.is_not_nil(created)
            assert.equals(created, fired[1].groupName)
            assert.equals("unp1", fired[1].crateName)
        end)

        it("keeps the crate when no spawn position was found", function()
            noPosition = true
            unpack(false)
            assert.is_true(crateStillThere())
        end)

        describe("and the same for a parachuted crate that lands by itself", function()

            -- dropper: the unit name recorded on the crate at the drop (nil: a DCS-native release).
            local function landParachutedCrate(dropper, isJTAC)
                local desc = { desc = "Test Jeep", unit = "Hummer", weight = 100, cratesRequired = 1, isJTAC = isJTAC }
                local cm = CTLDCrateManager.getInstance()
                local crate = CTLDCrate:new({
                    crateName = "para1", descriptor = desc, spawnMethod = CTLDCrate.SPAWN_METHOD.CRATE_SPAWN,
                    position = { x = CX + 500, y = 0, z = CZ }, coalition = coalition.side.BLUE,
                })
                crate.fromParachute = true
                crate.droppedBy = dropper
                crate.dcsStatic = { isExist = function() return true end, destroy = function() end,
                                    getPoint = function() return crate.position end }
                cm.crates["para1"] = crate
                cm:_checkAutoUnpack(crate)
                return cm.crates["para1"]
            end

            it("consumes the crate when the equipment was created (control)", function()
                assert.is_nil(landParachutedCrate())
            end)

            it("names the created group in OnCrateUnpacked (issue #328)", function()
                local fired, created = unpackedPayloads(function() landParachutedCrate() end)
                assert.equals(1, #fired)
                assert.is_not_nil(created)
                assert.equals(created, fired[1].groupName)
                assert.equals("para1", fired[1].crateName)
            end)

            it("keeps the crate when DCS refuses the group", function()
                spawnResult = false
                local c = landParachutedCrate()
                assert.is_not_nil(c)
                assert.is_true(c:isOnGround())
            end)

            -- FIX-AUTO-UNPACK-SILENT-FAILURE (issue #294): the dropper is told, and the log tells the truth.
            local function registerDropper()
                CTLDPlayerManager.getInstance()._players[PLAYER_UNIT] = {
                    unitName = PLAYER_UNIT, groupId = 9904, groupName = "Grp_up1", coalition = coalition.side.BLUE,
                    typeName = "UH-1H", isTransport = true, canCarryVehicles = false,
                }
            end

            it("tells the dropper when DCS refuses the group", function()
                registerDropper()
                spawnResult = false
                landParachutedCrate(PLAYER_UNIT)
                assert.is_true(said(FAILURE))
            end)

            it("tells the dropper the reason when the JTAC limit is reached", function()
                registerDropper()
                jtacLimit = 0
                landParachutedCrate(PLAYER_UNIT, true)
                assert.is_true(said(LIMIT))
            end)

            -- #404 / #400: a refusal by a location guard reaches the dropper, as it does from the menu.
            it("tells the dropper when the drop is in a logistic zone", function()
                registerDropper()
                CTLDCrateManager.getInstance()._isUnpackForbiddenAt = function() return true end
                assert.is_not_nil(landParachutedCrate(PLAYER_UNIT))
                assert.is_true(said(tr("You can't unpack that here! Take it to where it's needed!")))
            end)

            -- The scene manager outlives a test: the stubbed getModel is removed from it.
            after_each(function() CTLDSceneManager.getInstance().getModel = nil end)

            local function refuseFOB(reason)
                CTLDSceneManager.getInstance().getModel = function() return { crate = { fobCompatible = true } } end
                CTLDFOBManager.getInstance().checkSpatialGuards = function() return false, reason end
            end

            it("tells the dropper why a FOB is refused: inside a logistic zone", function()
                registerDropper()
                refuseFOB("inside_lgz")
                assert.is_not_nil(landParachutedCrate(PLAYER_UNIT))
                assert.is_true(said(tr("You can't deploy a FOB inside a logistic zone. Move out of it, at least %1 m away.",
                    ctld.gs("fobMinDistanceFromZones"))))
            end)

            it("tells the dropper why a FOB is refused: too close to a zone", function()
                registerDropper()
                refuseFOB("too_close")
                assert.is_not_nil(landParachutedCrate(PLAYER_UNIT))
                assert.is_true(said(tr("FOB deployment blocked: move at least %1 m away from any logistic zone or FOB under construction.",
                    ctld.gs("fobMinDistanceFromZones"))))
            end)

            it("tells nobody and logs a warning, not a success, when the crate has no dropper", function()
                registerDropper()
                spawnResult = false
                landParachutedCrate(nil)
                assert.equals(0, #messages)
                assert.is_true(logged("WARNING", "not created"))
                assert.is_false(logged("INFO", "auto-unpack (parachute) EQUIPMENT"))
            end)

            it("raises nothing when the dropper has left the slot", function()
                spawnResult = false
                assert.has_no.errors(function() landParachutedCrate("a pilot who left") end)
                assert.equals(0, #messages)
            end)

            it("logs the unpack, and no warning, when the equipment was created", function()
                landParachutedCrate(PLAYER_UNIT)
                assert.is_true(logged("INFO", "auto-unpack (parachute) EQUIPMENT"))
                assert.is_false(logged("WARNING", "not created"))
            end)

            it("logs the cause in the warning (DCS refusal, or nothing attempted)", function()
                spawnResult = false
                landParachutedCrate(nil)
                assert.is_true(logged("WARNING", "refused"))
                logs = {}
                jtacLimit = 0
                landParachutedCrate(nil, true)
                assert.is_true(logged("WARNING", "nothing attempted"))
            end)

        end)

    end)
end)

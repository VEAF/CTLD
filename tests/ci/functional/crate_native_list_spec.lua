---@diagnostic disable
-- tests/ci/functional/crate_native_list_spec.lua
-- FIX-NATIVE-CARRY-DETECTION ticket 06 -- native crate load and release are read from the DCS
-- on-board cargo list (ADR 0022), not from the aircraft's bounding box, a speed guard or a drift
-- reference. The aircraft double deliberately has no getDesc / getPosition / getVelocity: the old
-- geometric detection would raise on it.
-- ============================================================

describe("CTLDCrateManager native cargo detection (on-board cargo list)", function()

    local cm, pm
    local aircraft, cargoList, listFails, listGets, airborne
    local unloadCalls, scheduled, loaded, unloaded, loadCrateCalls, logs
    local origGs, origGetByName, origInAir, origSchedule, origLog, origSetupPm
    local testLang, origOutText, messages   -- player messages: active language and captured texts
    local doorsOpen                         -- DCS releases a cargo (Unit:UnloadCargo) only with the cargo-bay doors open

    local function cargoObj(name) return { getName = function() return name end } end

    local function makeStatic(name)
        return {
            getName  = function() return name end,
            isExist  = function() return true end,
            getPoint = function() return { x = 5000, y = 0, z = 5000 } end,   -- nowhere near the aircraft
        }
    end

    local function makeCrate(name)
        local crate = CTLDCrate:new({
            crateName   = name,
            descriptor  = { unit = "ammo_cargo", desc = "Ammo", cratesRequired = 1 },
            spawnMethod = CTLDCrate.SPAWN_METHOD.CRATE_SPAWN,
            position    = { x = 5000, y = 0, z = 5000 },
            coalition   = coalition.side.BLUE,
            dcsStatic   = makeStatic(name),
        })
        cm.crates[name] = crate
        return crate
    end

    local function setType(typeName)
        aircraft.getTypeName = function() return typeName end
    end

    before_each(function()
        listFails, listGets, airborne = false, 0, false
        unloadCalls, scheduled, loaded, unloaded, loadCrateCalls, logs = {}, {}, {}, {}, {}, {}
        cargoList = {}

        CTLDCrateManager._instance = nil
        CTLDPlayerManager._instance = nil
        EventDispatcher._instance = nil
        pm = CTLDPlayerManager.getInstance()
        cm = CTLDCrateManager.getInstance()
        cm.crates = {}
        cm.refreshUnpackSectionForUnit       = function() end
        cm.refreshCrateFlightSectionForUnit  = function() end
        cm.refreshLoadCrateSection           = function() end
        cm.refreshRequestEquipmentSection    = function() end
        cm.loadCrate = function(_, name) loadCrateCalls[#loadCrateCalls + 1] = name end
        pm.refreshForUnit = function() end

        aircraft = {
            getName         = function() return "nc6_player" end,
            getTypeName     = function() return "Mi-8MT" end,
            isExist         = function() return true end,
            getPoint        = function() return { x = 0, y = 0, z = 0 } end,
            getCargosOnBoard = function()
                listGets = listGets + 1
                if listFails then error("no such function") end
                return cargoList
            end,
            UnloadCargo     = function(_, st)
                local name = st:getName()
                unloadCalls[#unloadCalls + 1] = name
                if doorsOpen then   -- doors closed: DCS ignores the call without an error (measured in game)
                    for i = #cargoList, 1, -1 do
                        if cargoList[i]:getName() == name then table.remove(cargoList, i) end
                    end
                end
            end,
        }
        pm._players["nc6_player"] = { unitName = "nc6_player", groupId = 9901, coalition = coalition.side.BLUE }

        origGetByName = Unit.getByName
        Unit.getByName = function(n) if n == "nc6_player" then return aircraft end end
        testLang, messages, doorsOpen = nil, {}, true
        origOutText = trigger.action.outTextForGroup
        trigger.action.outTextForGroup = function(_, text) messages[#messages + 1] = text end
        origGs = ctld.gs
        ctld.gs = function(k)
            if k == "i18n_lang" and testLang then return testLang end
            if k == "capabilitiesByType" then
                return {
                    ["Mi-8MT"] = { useNativeDcsCargoSystem = true, convertNativeLoadToCTLD = false },
                    ["UH-1H"]  = { useNativeDcsCargoSystem = true, convertNativeLoadToCTLD = true },
                }
            end
            return origGs(k)
        end
        origInAir = ctld.utils.inAir
        ctld.utils.inAir = function() return airborne end
        origSchedule = timer.scheduleFunction
        timer.scheduleFunction = function(fn, _, t) scheduled[#scheduled + 1] = { fn = fn, t = t }; return 0 end
        origLog = ctld.utils.log
        ctld.utils.log = function(level, fmt, ...)
            logs[#logs + 1] = { level = level, text = select("#", ...) > 0 and string.format(fmt, ...) or fmt }
        end

        local ed = EventDispatcher.getInstance()
        ed:subscribe("OnCrateLoaded",   function(p) loaded[#loaded + 1] = p end)
        ed:subscribe("OnCrateUnloaded", function(p) unloaded[#unloaded + 1] = p end)
    end)

    after_each(function()
        Unit.getByName          = origGetByName
        ctld.gs                 = origGs
        trigger.action.outTextForGroup = origOutText
        ctld.utils.inAir        = origInAir
        timer.scheduleFunction  = origSchedule
        ctld.utils.log          = origLog
        CTLDCrateManager._instance = nil
        CTLDPlayerManager._instance = nil
        EventDispatcher._instance = nil
    end)

    local function count(level, pattern)
        local n = 0
        for _, l in ipairs(logs) do
            if l.level == level and (not pattern or string.find(l.text, pattern, 1, true)) then n = n + 1 end
        end
        return n
    end

    describe("entry", function()

        it("a tracked crate appearing on the list becomes native carry, wherever it is", function()
            local crate = makeCrate("nc6_crate_a")
            cargoList = { cargoObj("nc6_crate_a") }
            cm:_checkNativeDCSCargo()
            assert.is_true(crate:isLoaded())
            assert.is_true(crate.loadedByDCSNative)
            assert.equals(aircraft, crate.loadedBy)
            assert.equals(1, #loaded)
            assert.equals("dcs_native", loaded[1].method)
            assert.equals("nc6_crate_a", loaded[1].crateName)
            assert.equals("nc6_player", loaded[1].carrierUnitName)
        end)

        it("does not load a tracked crate that is not on the list", function()
            local crate = makeCrate("nc6_crate_b")
            cargoList = { cargoObj("something_else") }
            cm:_checkNativeDCSCargo()
            assert.is_false(crate:isLoaded())
            assert.equals(0, #loaded)
        end)

        it("ignores an untracked entry, with one debug trace, and changes no state", function()
            local crate = makeCrate("nc6_crate_c")
            cargoList = { cargoObj("tablet_crate_9") }
            cm:_checkNativeDCSCargo()
            cm:_checkNativeDCSCargo()
            assert.is_false(crate:isLoaded())
            assert.equals(0, #loaded)
            assert.equals(1, count("DEBUG", "tablet_crate_9"))
        end)

        it("leaves a vehicle's CRG: companion entry to the vehicle scan, without a trace", function()
            makeCrate("nc6_crate_d")
            cargoList = { cargoObj("CRG:some_vehicle_unit") }
            cm:_checkNativeDCSCargo()
            assert.equals(0, count("DEBUG"))
            assert.equals(0, #loaded)
        end)

        it("skips an invalid list entry whose name cannot be read, and still loads the valid crate", function()
            local crate = makeCrate("nc6_crate_x")
            cargoList = {
                { getName = function() error("invalid object") end },
                cargoObj("nc6_crate_x"),
            }
            assert.has_no.errors(function() cm:_checkNativeDCSCargo() end)
            assert.is_true(crate:isLoaded())
        end)

        it("returns before reading any list when no crate is tracked", function()
            cm:_checkNativeDCSCargo()
            assert.equals(0, listGets)
        end)

        it("never scans an aircraft that is not a registered player unit", function()
            makeCrate("nc6_crate_e")
            pm._players["nc6_player"] = nil
            cargoList = { cargoObj("nc6_crate_e") }
            cm:_checkNativeDCSCargo()
            assert.equals(0, listGets)
        end)

        it("an unreadable list logs one warning for the type and the type is no longer watched", function()
            local crate = makeCrate("nc6_crate_f")
            listFails = true
            cm:_checkNativeDCSCargo()
            cm:_checkNativeDCSCargo()
            assert.equals(1, count("WARN"))
            assert.equals(1, listGets)
            assert.is_false(crate:isLoaded())
        end)

    end)

    describe("release", function()

        local function loadNative(name)
            local crate = makeCrate(name)
            cargoList = { cargoObj(name) }
            cm:_checkNativeDCSCargo()
            assert.is_true(crate:isLoaded())
            return crate
        end

        it("leaving the list with the transport on the ground: LANDED, OnCrateUnloaded dcs_native", function()
            local crate = loadNative("nc6_crate_g")
            cargoList = {}
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.is_nil(crate.loadedBy)
            assert.equals(1, #unloaded)
            assert.equals("dcs_native", unloaded[1].method)
            assert.equals(0, #scheduled)
        end)

        it("leaving the list with the transport airborne: FALLING until it touches the ground", function()
            local crate = loadNative("nc6_crate_h")
            airborne = true
            cargoList = {}
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.FALLING, crate.state)
            assert.is_true(crate.fromParachute)
            assert.equals("dcs_native", unloaded[1].method)
            assert.equals(1, #scheduled, "the existing landing poll is scheduled")
        end)

        it("does not release while the crate stays on the list", function()
            local crate = loadNative("nc6_crate_i")
            cm:_checkNativeDCSCargo()
            cm:_checkNativeDCSCargo()
            assert.is_true(crate:isLoaded())
            assert.equals(0, #unloaded)
        end)

        it("releases nothing when the list cannot be read", function()
            local crate = loadNative("nc6_crate_j")
            listFails = true
            cm:_checkNativeDCSCargo()
            assert.is_true(crate:isLoaded())
        end)

        it("transport no longer existing: the crate is reset to the ground", function()
            local crate = loadNative("nc6_crate_k")
            aircraft.isExist = function() return false end
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.is_nil(crate.loadedBy)
        end)

    end)

    -- FIX-NATIVE-GROUND-UNLOAD-LOST (#332): on the VMCT server, crates unloaded through the C-130J-30 tablet stayed loaded in
    -- CTLD with no log line; the release only looked at a crate whose DCS object it held still existed. A native crate is now
    -- always resolved with a line: its carrier gone, or its name gone from the list, it is put back on the ground, rebound to
    -- an object of its name when DCS re-created it, removed from tracking when nothing of that name exists (carrier gone), or
    -- reported once after 10 s (carrier present).
    describe("a native crate is never lost in silence (#332)", function()

        local origStaticGet, origGetTime, now, byName

        before_each(function()
            byName = {}
            origStaticGet = StaticObject.getByName
            StaticObject.getByName = function(n) return byName[n] end
            origGetTime = timer.getTime
            now = 100
            timer.getTime = function() return now end
        end)

        after_each(function()
            StaticObject.getByName = origStaticGet
            timer.getTime = origGetTime
        end)

        local function loadNative(name)
            local crate = makeCrate(name)
            cargoList = { cargoObj(name) }
            cm:_checkNativeDCSCargo()
            assert.is_true(crate:isLoaded())
            return crate
        end

        local function objectGone(crate) crate.dcsStatic.isExist = function() return false end end

        local function recreate(name, pos)
            local obj = {
                getName  = function() return name end,
                isExist  = function() return true end,
                getPoint = function() return pos end,
            }
            byName[name] = obj
            return obj
        end

        local function logged(level, crateName, word)
            for _, l in ipairs(logs) do
                if l.level == level and string.find(l.text, crateName, 1, true)
                    and (not word or string.find(l.text, word, 1, true)) then
                    return true
                end
            end
            return false
        end

        it("carrier gone, the crate's object re-created under its name: rebound and back on the ground there", function()
            local crate = loadNative("ul_a")
            objectGone(crate)
            local obj = recreate("ul_a", { x = 77, y = 0, z = 88 })
            aircraft.isExist = function() return false end
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.is_nil(crate.loadedBy)
            assert.equals(obj, crate.dcsStatic)
            assert.same({ x = 77, y = 0, z = 88 }, crate.position)
            assert.is_true(logged("INFO", "ul_a", "rebound"))
        end)

        it("carrier gone and no object of the crate's name: removed from tracking, with a line", function()
            local crate = loadNative("ul_b")
            objectGone(crate)
            aircraft.isExist = function() return false end
            cm:_checkNativeDCSCargo()
            assert.is_nil(cm.crates["ul_b"])
            assert.is_true(logged("INFO", "ul_b"))
            assert.equals(0, #unloaded)
        end)

        it("carrier gone with the crate's object still there: back on the ground, as before", function()
            local crate = loadNative("ul_c")
            aircraft.isExist = function() return false end
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.is_true(logged("INFO", "ul_c", "transport lost"))
        end)

        it("name gone from the list, object re-created: rebound and released as a ground unload, offered in Unpack", function()
            local crate = loadNative("ul_d")
            objectGone(crate)
            local obj = recreate("ul_d", { x = 12, y = 0, z = 34 })
            cargoList = {}
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.equals(obj, crate.dcsStatic)
            assert.same({ x = 12, y = 0, z = 34 }, crate.position)
            assert.is_true(crate:isOnGround())
            assert.equals(1, #unloaded)
            assert.equals("dcs_native", unloaded[1].method)
            assert.equals("[CTLD] Crate unloaded (DCS native): Ammo", messages[#messages])
            assert.is_true(logged("INFO", "ul_d", "rebound"))
        end)

        it("name gone from the list and no object of its name: still loaded, one warning after 10 s, never twice", function()
            local crate = loadNative("ul_e")
            objectGone(crate)
            cargoList = {}
            cm:_checkNativeDCSCargo()                 -- t = 100: first seen missing
            now = 109
            cm:_checkNativeDCSCargo()
            assert.equals(0, count("WARN"), "no warning before 10 s: an ordinary unload takes a few seconds")
            now = 111
            cm:_checkNativeDCSCargo()
            now = 140
            cm:_checkNativeDCSCargo()
            assert.equals(1, count("WARN"))
            assert.is_true(logged("WARN", "ul_e", "nc6_player"))
            assert.is_true(crate:isLoaded())
            assert.equals(0, #unloaded)
        end)

        it("an object of the crate's name appearing later is still caught", function()
            local crate = loadNative("ul_f")
            objectGone(crate)
            cargoList = {}
            cm:_checkNativeDCSCargo()
            now = 130
            cm:_checkNativeDCSCargo()
            recreate("ul_f", { x = 1, y = 0, z = 2 })
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.equals(1, #unloaded)
        end)

        it("a crate missing from the list whose carrier then disappears is removed from tracking", function()
            local crate = loadNative("ul_g")
            objectGone(crate)
            cargoList = {}
            cm:_checkNativeDCSCargo()
            aircraft.isExist = function() return false end
            cm:_checkNativeDCSCargo()
            assert.is_nil(cm.crates["ul_g"])
            assert.is_true(crate:isLoaded(), "the crate object itself is left as it was: only tracking ends")
        end)

        it("a crate still on the list is left alone, even when its object is gone", function()
            local crate = loadNative("ul_h")
            objectGone(crate)
            now = 200
            cm:_checkNativeDCSCargo()
            assert.is_true(crate:isLoaded())
            assert.equals(0, count("WARN"))
            assert.equals(0, #unloaded)
        end)

    end)

    describe("conversion kept for convertNativeLoadToCTLD types", function()

        it("converts once even though the crate stays listed during the delay", function()
            setType("UH-1H")
            local crate = makeCrate("nc6_crate_l")
            cargoList = { cargoObj("nc6_crate_l") }
            cm:_checkNativeDCSCargo()
            cargoList = { cargoObj("nc6_crate_l") }   -- DCS still lists it during the delay
            cm:_checkNativeDCSCargo()
            cm:_checkNativeDCSCargo()
            assert.same({ "nc6_crate_l" }, unloadCalls, "the DCS load is released once")
            assert.equals(1, #scheduled, "one delayed CTLD load")
            assert.is_false(crate.loadedByDCSNative)
            assert.equals(0, #loaded, "no native load event: CTLD loads it after the delay")

            cargoList = {}                            -- DCS has released it by the end of the delay
            scheduled[1].fn()
            assert.same({ "nc6_crate_l" }, loadCrateCalls)
        end)

        it("can be converted again after the delay if it re-enters the list", function()
            setType("UH-1H")
            makeCrate("nc6_crate_m")
            cargoList = { cargoObj("nc6_crate_m") }
            cm:_checkNativeDCSCargo()
            scheduled[1].fn()
            cargoList = { cargoObj("nc6_crate_m") }   -- it re-enters the list
            cm:_checkNativeDCSCargo()
            assert.equals(2, #unloadCalls)
        end)

    end)

    -- FIX-NATIVE-CONVERSION-DOORS: a load through the DCS cargo UI is handed over to CTLD only once DCS has really released the
    -- cargo, which it does only with the cargo-bay doors open and the aircraft on the ground (otherwise Unit:UnloadCargo is
    -- ignored without an error). With the doors closed the crate stays in DCS-native carry — nothing is destroyed, so DCS is
    -- never left with an entry for a cargo that no longer exists — and the pilot is told how to fit it with a parachute: the F10
    -- "Fit parachute" action asks DCS for the release and completes the hand-over. Opening the doors alone does nothing, so a
    -- pilot can still unload the crate from the DCS cargo UI.
    describe("hand-over needs the cargo bay doors", function()

        local PLAYER = { unitName = "nc6_player", groupId = 9901, groupName = "G", coalition = coalition.side.BLUE }

        local function said(text)
            for _, m in ipairs(messages) do if m == text then return true end end
            return false
        end

        local function loadUh1hCrate(name)
            setType("UH-1H")
            local crate = makeCrate(name)
            cargoList = { cargoObj(name) }
            cm:_checkNativeDCSCargo()
            return crate
        end

        local function fitParachute()
            cm:fitParachute(PLAYER)
            if scheduled[#scheduled] then scheduled[#scheduled].fn() end   -- the delayed check after the release request
        end

        it("doors closed at loading: the crate is not handed over and stays in DCS-native carry", function()
            doorsOpen = false
            local crate = loadUh1hCrate("nd_a")
            scheduled[1].fn()
            assert.same({}, loadCrateCalls, "the static object is not destroyed while DCS still holds the cargo")
            assert.is_true(crate:isLoaded())
            assert.is_true(crate.loadedByDCSNative)
            assert.is_not_nil(crate.dcsStatic)
        end)

        it("doors closed at loading: explains how to fit a parachute, and does not say the crate is parachute-ready", function()
            doorsOpen = false
            loadUh1hCrate("nd_b")
            scheduled[1].fn()
            assert.is_true(said(ctld.tr(
                "Crate loaded. To fit it with a parachute: open the doors, then use F10 > CTLD > %1 > %2.",
                ctld.tr("Crate Commands"), ctld.tr("Fit parachute"))))
            assert.is_false(said(ctld.tr("[CTLD] Crate loaded (parachute-ready): %1", "Ammo")))
        end)

        it("the explanation is in French when the language is French", function()
            testLang = "fr"
            doorsOpen = false
            loadUh1hCrate("nd_c")
            scheduled[1].fn()
            assert.is_true(said("Caisse chargée. Pour y ajouter un parachute : ouvrez les portes, puis F10 > CTLD > "
                .. ctld.tr("Crate Commands") .. " > " .. ctld.tr("Fit parachute") .. "."))
        end)

        it("opening the doors alone does not hand the crate over: the pilot can still unload it from the DCS cargo UI", function()
            doorsOpen = false
            local crate = loadUh1hCrate("nd_d")
            scheduled[1].fn()
            local callsBefore = #unloadCalls

            doorsOpen = true
            cm:_checkNativeDCSCargo()
            cm:_checkNativeDCSCargo()
            assert.equals(callsBefore, #unloadCalls, "CTLD does not ask DCS for a release by itself")
            assert.same({}, loadCrateCalls)

            cargoList = {}                                 -- the pilot unloads it from the DCS cargo UI
            cm:_checkNativeDCSCargo()
            assert.equals(CTLDCrate.STATE.LANDED, crate.state)
            assert.equals(1, #unloaded)
            assert.equals("dcs_native", unloaded[1].method)
            assert.same({}, loadCrateCalls)
        end)

        it("Fit parachute with the doors open: DCS releases the cargo and the crate is handed over", function()
            doorsOpen = false
            local crate = loadUh1hCrate("nd_e")
            scheduled[1].fn()
            doorsOpen = true

            fitParachute()

            assert.same({ "nd_e" }, loadCrateCalls)
            assert.is_false(crate.loadedByDCSNative)
            assert.is_true(said(ctld.tr("[CTLD] Crate loaded (parachute-ready): %1", "Ammo")))
        end)

        it("Fit parachute with the doors closed: nothing is destroyed and the pilot is asked to open them", function()
            doorsOpen = false
            local crate = loadUh1hCrate("nd_f")
            scheduled[1].fn()

            fitParachute()

            assert.same({}, loadCrateCalls)
            assert.is_true(crate.loadedByDCSNative)
            assert.is_true(said(ctld.tr("The cargo bay doors are closed: open them, then use Fit parachute again.")))
            -- and it can be tried again once the doors are open
            doorsOpen = true
            fitParachute()
            assert.same({ "nd_f" }, loadCrateCalls)
        end)

        it("Fit parachute does nothing in flight: DCS does not release a cargo there", function()
            doorsOpen = false
            local crate = loadUh1hCrate("nd_g")
            scheduled[1].fn()
            airborne = true
            local callsBefore = #unloadCalls

            cm:fitParachute(PLAYER)

            assert.equals(callsBefore, #unloadCalls)
            assert.same({}, loadCrateCalls)
            assert.is_true(crate.loadedByDCSNative)
        end)

        it("an unreadable on-board list when verifying counts as still on board: nothing is destroyed", function()
            doorsOpen = true                                -- DCS does release it
            local crate = loadUh1hCrate("nd_h")
            listFails = true
            scheduled[1].fn()
            assert.same({}, loadCrateCalls)
            assert.is_true(crate.loadedByDCSNative)
        end)

        it("doors open at loading: handed over after the delay, as before", function()
            doorsOpen = true
            local crate = loadUh1hCrate("nd_i")
            scheduled[1].fn()
            assert.same({ "nd_i" }, loadCrateCalls)
            assert.is_false(crate.loadedByDCSNative)
            assert.is_true(said(ctld.tr("[CTLD] Crate loaded (parachute-ready): %1", "Ammo")))
        end)

    end)
    -- FIX-NATIVE-CRATE-MESSAGES-I18N: the four player messages go through ctld.tr, so a French pilot
    -- reads French. makeCrate's descriptor label is "Ammo".
    describe("player messages are translated", function()

        local function lastMessage() return messages[#messages] end

        it("native load, in French", function()
            testLang = "fr"
            makeCrate("nc6_msg_a")
            cargoList = { cargoObj("nc6_msg_a") }
            cm:_checkNativeDCSCargo()
            assert.equals("[CTLD] Caisse chargée (natif DCS) : Ammo", lastMessage())
        end)

        it("native load, in English (unchanged)", function()
            makeCrate("nc6_msg_b")
            cargoList = { cargoObj("nc6_msg_b") }
            cm:_checkNativeDCSCargo()
            assert.equals("[CTLD] Crate loaded (DCS native): Ammo", lastMessage())
        end)

        it("conversion to CTLD management, in French", function()
            testLang = "fr"
            setType("UH-1H")
            makeCrate("nc6_msg_c")
            cargoList = { cargoObj("nc6_msg_c") }
            cm:_checkNativeDCSCargo()
            scheduled[1].fn()
            assert.equals("[CTLD] Caisse chargée (prête pour le parachutage) : Ammo", lastMessage())
        end)

        it("release on the ground, in French", function()
            makeCrate("nc6_msg_d")
            cargoList = { cargoObj("nc6_msg_d") }
            cm:_checkNativeDCSCargo()
            testLang = "fr"
            cargoList = {}
            cm:_checkNativeDCSCargo()
            assert.equals("[CTLD] Caisse déchargée (natif DCS) : Ammo", lastMessage())
        end)

        it("release in flight, in French", function()
            makeCrate("nc6_msg_e")
            cargoList = { cargoObj("nc6_msg_e") }
            cm:_checkNativeDCSCargo()
            testLang = "fr"
            airborne = true
            cargoList = {}
            cm:_checkNativeDCSCargo()
            assert.equals("[CTLD] Caisse en chute (parachute natif DCS) : Ammo", lastMessage())
        end)

    end)

end)

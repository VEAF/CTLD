---@diagnostic disable
-- tests/ci/unit/aasystem_axis_spec.lua
-- FEAT-AA-SYSTEM-TEMPLATES: the main defence axis in magnetic degrees, and the axis an AI drop-off zone gives
-- (maintainer, 2026-12-27).

describe("AA system defence axis, magnetic (FEAT-AA-SYSTEM-TEMPLATES)", function()

    local M = CTLDCrateAssemblyManager
    local savedNet, savedNorth, savedHeading

    -- The declination DCS gives through its magvar module, radians, positive east.
    local function withDeclination(rad)
        _G.net = { dostring_in = function(state, code)
            assert.equals("gui", state)
            assert.is_truthy(code:find("magvar", 1, true))
            return tostring(rad), true
        end }
    end

    before_each(function()
        savedNet, savedNorth, savedHeading = _G.net, ctld.utils.getNorthCorrectionInRadians, ctld.utils.getHeadingInRadians
        -- DCS compasses read the map heading minus the declination: the map's offset from true north, as measured on
        -- the Caucasus, plays no part and must not reach the axis.
        ctld.utils.getNorthCorrectionInRadians = function() return math.rad(-5.8) end
    end)

    after_each(function()
        _G.net = savedNet
        ctld.utils.getNorthCorrectionInRadians = savedNorth
        ctld.utils.getHeadingInRadians = savedHeading
    end)

    describe("ctld.utils.getMagneticDeclination", function()
        it("reads the declination from the magvar module of DCS", function()
            withDeclination(0.112)
            assert.are.near(0.112, ctld.utils.getMagneticDeclination({ x = 0, y = 0, z = 0 }), 1e-9)
        end)

        it("is nil when DCS does not answer", function()
            _G.net = nil
            assert.is_nil(ctld.utils.getMagneticDeclination({ x = 0, y = 0, z = 0 }))
            _G.net = { dostring_in = function() error("refused") end }
            assert.is_nil(ctld.utils.getMagneticDeclination({ x = 0, y = 0, z = 0 }))
            _G.net = { dostring_in = function() return "not a number", true end }
            assert.is_nil(ctld.utils.getMagneticDeclination({ x = 0, y = 0, z = 0 }))
        end)
    end)

    describe("the message", function()
        it("announces the axis in magnetic degrees (map heading minus the declination)", function()
            withDeclination(math.rad(6))
            M._instance = nil
            local m = M.getInstance()
            m._spawnGroup = function() return { getName = function() return "g" end, getUnits = function() return {} end } end
            m._getDetails = function() return {} end
            local said = {}
            local orig = trigger.action.outTextForCoalition
            trigger.action.outTextForCoalition = function(_, txt) said[#said + 1] = txt end
            m:spawnSystemAt("HAWK AA System", { x = 0, y = 0, z = 0 }, coalition.side.BLUE, 2, math.rad(90))
            trigger.action.outTextForCoalition = orig
            M._instance = nil
            assert.is_truthy(table.concat(said, "\n"):find("Main defence axis: 84° magnetic", 1, true))
        end)

        it("says map north when the declination cannot be read", function()
            _G.net = nil
            M._instance = nil
            local m = M.getInstance()
            m._spawnGroup = function() return { getName = function() return "g" end, getUnits = function() return {} end } end
            m._getDetails = function() return {} end
            local said = {}
            local orig = trigger.action.outTextForCoalition
            trigger.action.outTextForCoalition = function(_, txt) said[#said + 1] = txt end
            m:spawnSystemAt("HAWK AA System", { x = 0, y = 0, z = 0 }, coalition.side.BLUE, 2, math.rad(90))
            trigger.action.outTextForCoalition = orig
            M._instance = nil
            assert.is_truthy(table.concat(said, "\n"):find("Main defence axis: 90° (map north)", 1, true))
        end)
    end)

    describe("CTLDCrateAssemblyManager.deliveryAxis", function()
        local transport = {}

        it("without a zone axis: the transport's heading at landing", function()
            ctld.utils.getHeadingInRadians = function() return math.rad(200) end
            assert.are.near(math.rad(200), M.deliveryAxis({}, transport, { x = 0, y = 0, z = 0 }), 1e-9)
            assert.are.near(math.rad(200), M.deliveryAxis(nil, transport, { x = 0, y = 0, z = 0 }), 1e-9)
        end)

        it("with a zone axis: that magnetic heading, turned to the map frame", function()
            withDeclination(math.rad(6))
            ctld.utils.getHeadingInRadians = function() return math.rad(200) end
            assert.are.near(math.rad(276), M.deliveryAxis({ aiAaAxis = 270 }, transport, { x = 0, y = 0, z = 0 }), 1e-9)
        end)

        it("with a zone axis and no declination: the heading taken from map north", function()
            _G.net = nil
            assert.are.near(math.rad(270), M.deliveryAxis({ aiAaAxis = 270 }, transport, { x = 0, y = 0, z = 0 }), 1e-9)
        end)
    end)

    describe("the aaAxis field of an AI drop-off zone", function()
        local savedGs

        local function load(entry)
            savedGs = ctld.gs
            ctld.gs = function(k) if k == "aiZones" then return { entry } end return savedGs(k) end
            local zm = CTLDZoneManager.getInstance()
            local origGetZone = trigger.misc.getZone
            trigger.misc.getZone = function() return { point = { x = 0, y = 0, z = 0 }, radius = 300 } end
            zm._troopZones[entry.dcsZoneName] = nil
            zm:_loadAIZonesFromConfig()
            trigger.misc.getZone = origGetZone
            ctld.gs = savedGs
            local z = zm._troopZones[entry.dcsZoneName]
            zm._troopZones[entry.dcsZoneName] = nil
            return z
        end

        it("is kept on the zone, in degrees", function()
            local z = load({ dcsZoneName = "axis_zone", coalition = "BLUE", isDropoff = true, aaAxis = 270 })
            assert.equals(270, z.aiAaAxis)
        end)

        it("comes from the configuration only, whatever the zone's name (convention or free)", function()
            -- The naming convention is a ctld-tools shortcut: the engine reads aaAxis, never the name.
            assert.equals(90, load({ dcsZoneName = "LZ hawk east", coalition = "BLUE", isDropoff = true, aaAxis = 90 }).aiAaAxis)
            assert.is_nil(load({ dcsZoneName = "AIZ_front_B_D_G_270", coalition = "BLUE", isDropoff = true }).aiAaAxis)
            assert.equals(270, load({ dcsZoneName = "AIZ_front_B_D_G_270", coalition = "BLUE", isDropoff = true, aaAxis = 270 }).aiAaAxis)
        end)

        it("is ignored when missing or out of 0-360", function()
            assert.is_nil(load({ dcsZoneName = "axis_zone", coalition = "BLUE", isDropoff = true }).aiAaAxis)
            assert.is_nil(load({ dcsZoneName = "axis_zone", coalition = "BLUE", isDropoff = true, aaAxis = 400 }).aiAaAxis)
            assert.is_nil(load({ dcsZoneName = "axis_zone", coalition = "BLUE", isDropoff = true, aaAxis = "east" }).aiAaAxis)
        end)
    end)
end)

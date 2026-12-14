---@diagnostic disable
-- tests/ci/unit/scene_heading_spec.lua
-- FIX-SCENE-NORTH-CORRECTION (issue #369): every object of a scene faces the scene's reference heading plus the
-- relative heading of its step, with no north correction; the north correction itself is math.atan2's angle.
-- ============================================================

-- A map whose grid north departs from true north: the point one degree of latitude north of any point lies
-- 111 km north and 11.6 km east of it (about 6°, as on the edges of a transverse Mercator map).
local NORTH_DX, NORTH_DZ = 111000, 11600

local function fakeConvergence(dx, dz)
    coord.LOtoLL = function(p) return p.x, p.z end
    coord.LLtoLO = function(lat, lon) return { x = lat - 1 + dx, y = 0, z = lon + dz } end
end

-- A unit at the origin, its nose along the map's x axis (heading 0).
local function unitAtOrigin(name)
    return {
        getName = function() return name end, isExist = function() return true end,
        getCoalition = function() return coalition.side.BLUE end, getCountry = function() return 2 end,
        getPoint = function() return { x = 0, y = 0, z = 0 } end,
        getPosition = function() return { x = { x = 1, y = 0, z = 0 }, p = { x = 0, y = 0, z = 0 } } end,
    }
end

local ROOT = debug.getinfo(1, "S").source:match("^@(.+)tests[\\/]ci[\\/]unit[\\/]") or ""

-- Signed difference between a heading in radians and an expected heading in degrees, in (-180, 180].
local function offBy(rad, expectedDeg)
    local d = (math.deg(rad) - expectedDeg) % 360
    if d > 180 then d = d - 360 end
    return d
end

describe("FIX-SCENE-NORTH-CORRECTION", function()
    local saved

    before_each(function()
        saved = { LOtoLL = coord.LOtoLL, LLtoLO = coord.LLtoLO, spawn = CTLDObjectRegistry.spawnObject,
                  addStatic = coalition.addStaticObject, laidOut = CTLDFatCowManager.onSceneLaidOut,
                  schedule = ctld.scheduler.schedule }
        fakeConvergence(NORTH_DX, NORTH_DZ)
        -- The scene waits between steps: run each delayed step at once.
        ctld.scheduler.schedule = function(fn, arg) fn(arg) end
    end)

    after_each(function()
        coord.LOtoLL, coord.LLtoLO = saved.LOtoLL, saved.LLtoLO
        CTLDObjectRegistry.spawnObject, coalition.addStaticObject = saved.spawn, saved.addStatic
        CTLDFatCowManager.onSceneLaidOut = saved.laidOut
        ctld.scheduler.schedule = saved.schedule
    end)

    describe("getNorthCorrectionInRadians", function()
        it("returns the angle of the offset to true north, not atan of its east part", function()
            local got = ctld.utils.getNorthCorrectionInRadians("spec", { x = 0, y = 0, z = 0 })
            assert.is_near(math.atan2(NORTH_DZ, NORTH_DX), got, 1e-9)
            assert.is_near(5.97, math.deg(got), 0.01)
        end)

        it("is a few hundredths of a degree for 60 m east over 111 km north", function()
            fakeConvergence(111000, 60)
            assert.is_near(0.031, math.deg(ctld.utils.getNorthCorrectionInRadians("spec", { x = 0, y = 0, z = 0 })), 0.001)
        end)

        it("keeps the quadrant: 3π/4 for 1 m east and 1 m south", function()
            fakeConvergence(-1, 1)
            assert.is_near(3 * math.pi / 4, ctld.utils.getNorthCorrectionInRadians("spec", { x = 0, y = 0, z = 0 }), 1e-9)
        end)
    end)

    describe("a polar step", function()
        it("spawns its object at the reference heading plus the step's relative heading", function()
            local hdgs = {}
            CTLDObjectRegistry.spawnObject = function(key, coa, cid, x, z, hdg)
                hdgs[#hdgs + 1] = hdg
                return { getName = function() return key end, isExist = function() return true end }
            end
            CTLDSceneManager.getInstance():registerSceneModel({
                name = "Spec_SceneHeading",
                steps = {
                    { delayAfterPreviousStep = 0, registryKey = "FARP_Tent", polar = { distance = 30, angle = 45 },
                      relativeHeadingInDegrees = 90 },
                    { delayAfterPreviousStep = 0, registryKey = "FARP_Tent", polar = { distance = 30, angle = 300 },
                      relativeHeadingInDegrees = 220 },
                },
            })
            CTLDSceneManager.getInstance():playScene(unitAtOrigin("Heli-1"), "Spec_SceneHeading", {})
            assert.equals(2, #hdgs)
            assert.is_near(0, offBy(hdgs[1], 90), 1e-6)
            assert.is_near(0, offBy(hdgs[2], 220), 1e-6)
        end)
    end)

    describe("the Fat Cow dressing", function()
        it("spawns each static at the reference heading plus its own heading", function()
            if not CTLDSceneManager.getInstance():getModel("Fat Cow FARP") then
                dofile(ROOT .. "src/scenes/CTLD_fatCowScene.lua")
            end
            local statics = {}
            local function obj(name) return { getName = function() return name end, isExist = function() return true end } end
            CTLDObjectRegistry.spawnObject = function(key, coa, cid, x, z, hdg, overrides)
                return obj((overrides and overrides.name) or (key .. "-1"))
            end
            coalition.addStaticObject = function(_, sd) statics[#statics + 1] = sd; return obj(sd.name) end
            CTLDFatCowManager.onSceneLaidOut = function() end
            local scene = CTLDSceneManager.getInstance():playScene(unitAtOrigin("Cow-1"), "Fat Cow FARP",
                { farpName = "CTLD_FatCow_FARP_1" })
            local dressing = CTLDSceneManager.getInstance():getModel("Fat Cow FARP").DRESSING
            assert.equals(#dressing, #statics)
            for i, d in ipairs(dressing) do
                assert.is_near(0, offBy(statics[i].heading, d.heading), 1e-6)
            end
            CTLDSceneManager.getInstance():packScene(scene)
        end)
    end)
end)

---@diagnostic disable
-- tests/ci/functional/parachute_landing_poll_spec.lua
-- FIX-CRATE-PARACHUTE-TIMEOUT -- a DCS-parachuted crate is followed until it lands (GitHub #395).
-- ============================================================

describe("DCS-parachuted crate: landing", function()

    local cm, now, poll, point, exists, unpacks, logs
    local origSchedule, origGetTime, origHeight, origLog, crate

    before_each(function()
        now, poll, exists, unpacks, logs = 0, nil, true, 0, {}
        point = { x = 100, y = 2000, z = 200 }
        CTLDCrateManager._instance = nil
        cm = CTLDCrateManager.getInstance()
        cm.crates = {}
        origSchedule, origGetTime = ctld.scheduler.schedule, timer.getTime
        origHeight, origLog = land.getHeight, ctld.utils.log
        ctld.scheduler.schedule = function(fn) poll = fn end
        timer.getTime = function() return now end
        land.getHeight = function() return 0 end
        ctld.utils.log = function(_, fmt, ...) logs[#logs + 1] = string.format(fmt, ...) end
        crate = CTLDCrate:new({
            crateName = "falling", descriptor = { unit = "Hummer", desc = "Humvee", cratesRequired = 1, weight = 1000 },
            spawnMethod = CTLDCrate.SPAWN_METHOD.CRATE_SPAWN, position = { x = 0, y = 0, z = 0 },
            coalition = coalition.side.BLUE,
        })
        cm.crates.falling = crate
        crate.state, crate.fromParachute = CTLDCrate.STATE.FALLING, true
        crate.dcsStatic = {
            isExist  = function() return exists end,
            getPoint = function() return { x = point.x, y = point.y, z = point.z } end,
        }
    end)

    after_each(function()
        ctld.scheduler.schedule, timer.getTime = origSchedule, origGetTime
        land.getHeight, ctld.utils.log = origHeight, origLog
        CTLDCrateManager._instance = nil
    end)

    local function track()
        cm._checkAutoUnpack = function() unpacks = unpacks + 1 end
        cm:_scheduleParachuteLandingPoll(crate)
    end

    -- `seconds` polls, the crate coming down `rate` metres at each.
    local function run(seconds, rate)
        for _ = 1, seconds do
            now = now + 1
            point.y = point.y - rate
            if poll and not poll(nil, now) then poll = nil end
        end
    end

    it("still descending after five minutes: falling, not unpacked, position followed", function()
        track()
        run(300, 5)
        assert.equals(CTLDCrate.STATE.FALLING, crate.state)
        assert.equals(0, unpacks)
        assert.equals(500, crate.position.y)
    end)

    it("on the ground: landed at the touchdown position, unpacked once", function()
        track()
        run(199, 10)
        point.x = 130
        run(20, 10)
        assert.equals(CTLDCrate.STATE.LANDED, crate.state)
        assert.equals(130, crate.position.x)
        assert.equals(1, unpacks)
    end)

    it("not moving for 10 s above the ground: landed where it is", function()
        point.y = 50
        track()
        run(10, 0)
        assert.equals(CTLDCrate.STATE.FALLING, crate.state)
        run(1, 0)
        assert.equals(CTLDCrate.STATE.LANDED, crate.state)
        assert.equals(50, crate.position.y)
        assert.equals(1, unpacks)
    end)

    it("carried by a moving ship, no longer descending: landed", function()
        point.y = 20
        track()
        for _ = 1, 12 do
            point.x = point.x + 8
            run(1, 0)
        end
        assert.equals(CTLDCrate.STATE.LANDED, crate.state)
        assert.equals(1, unpacks)
    end)

    it("on a deck rising and falling 4 m with the swell: landed", function()
        point.y = 20
        track()
        for i = 1, 40 do
            point.y = 20 + 2 * math.sin(i * 2 * math.pi / 8)
            run(1, 0)
        end
        assert.equals(CTLDCrate.STATE.LANDED, crate.state)
        assert.equals(1, unpacks)
    end)

    it("object gone while falling: landing cancelled, nothing unpacked", function()
        track()
        exists = false
        run(1, 0)
        assert.equals(CTLDCrate.STATE.LANDED, crate.state)
        assert.equals(0, unpacks)
    end)

    it("incomplete recipe: one line with found and required", function()
        crate.descriptor.cratesRequired = 3
        crate.state, crate.position = CTLDCrate.STATE.LANDED, { x = 0, y = 0, z = 0 }
        cm:_checkAutoUnpack(crate)
        local found = 0
        for _, text in ipairs(logs) do
            if text:find("1 of 3", 1, true) then found = found + 1 end
        end
        assert.equals(1, found)
    end)
end)

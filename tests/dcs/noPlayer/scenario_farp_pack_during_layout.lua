---@diagnostic disable
-- @tier: auto-slow
-- =============================================================================
-- FPL — FIX-FARP-PACK-DURING-LAYOUT live check (ticket 02).
--
--   1. A Countryside FARP is redeployed with a warehouse stock (5000 kg of jet fuel), as an unpack of its crates does.
--   2. About 10 s later, while it is still laying out, the REAL F10 "Pack Countryside FARP" command is refused: the
--      pilot reads the time left, no crate is created, the scene goes on laying out.
--   3. Once the layout is complete the warehouse holds the stock, and the same command packs the FARP: every crate
--      carries the stock, the scene is gone.
--
-- The transport is a MOCK 5 km from the first BLUE player (no crate next to a live aircraft). Everything created is
-- cleaned up at the end.
--
-- Result: _SCN_FPL_RESULT  ("[FPL] PASS n/n" | "[FPL] FAIL ..." | "[FPL] ABORT ...")
-- =============================================================================

if not ctld or not ctld.utils or not CtldScene or not CtldScene.secondsLeftToLayOut then
    _SCN_FPL_RESULT = "[FPL] ABORT: CTLD not initialized, or built without FIX-FARP-PACK-DURING-LAYOUT"
    return _SCN_FPL_RESULT
end
if _SCN_FPL_RUNNING then return _SCN_FPL_RESULT or "[FPL] RUNNING" end
_SCN_FPL_RUNNING = true
_SCN_FPL_RESULT  = "[FPL] STARTED"

do
local TAG      = "[FPL]"
local MOCK     = "FPL_mock_transport"
local GROUP_ID = 9999997
local BLUE     = coalition.side.BLUE
local FUEL     = 5000
local passed, failed, reasons = 0, 0, {}

local function log(fmt, ...) ctld.utils.log("INFO", "%s " .. fmt, TAG, ...) end
local function check(id, ok, msg)
    if ok then passed = passed + 1; log("PASS %s", id)
    else failed = failed + 1; reasons[#reasons + 1] = id .. ": " .. msg; log("FAIL %s — %s", id, msg) end
end

local cm = CTLDCrateManager.getInstance()
local sm = CTLDSceneManager.getInstance()

local player = coalition.getPlayers(BLUE)[1]
if not player then
    _SCN_FPL_RUNNING = false
    _SCN_FPL_RESULT  = "[FPL] ABORT: no BLUE player"
    return _SCN_FPL_RESULT
end

local pp = player:getPoint()
local S  = { x = pp.x, z = pp.z + 5000 }
S.y = land.getHeight({ x = S.x, y = S.z })
local pt = { x = S.x, y = S.y + 1, z = S.z }

local mock = {
    getName      = function() return MOCK end,
    isExist      = function() return true end,
    getCoalition = function() return BLUE end,
    getCountry   = function() return country.id.USA end,
    getTypeName  = function() return "UH-1H" end,
    getPoint     = function() return pt end,
    getVelocity  = function() return { x = 0, y = 0, z = 0 } end,
    getGroup     = function() return { getID = function() return GROUP_ID end, getName = function() return "FPL_mock_group" end } end,
    inAir        = function() return false end,
    getDesc      = function() return { box = { min = { x = -8.86, y = -1.63, z = -1.59 }, max = { x = 3.95, y = 1.59, z = 1.56 } } } end,
    getPosition  = function()
        return { p = pt, x = { x = 1, y = 0, z = 0 }, y = { x = 0, y = 1, z = 0 }, z = { x = 0, y = 0, z = 1 } }
    end,
}
local origGetByName = Unit.getByName
Unit.getByName = function(n) if n == MOCK then return mock end return origGetByName(n) end

-- What the mock's group reads.
local said = {}
local origOutTextForGroup = trigger.action.outTextForGroup
trigger.action.outTextForGroup = function(gid, text, ...)
    if gid == GROUP_ID then said[#said + 1] = text end
    return origOutTextForGroup(gid, text, ...)
end

local cfg = CTLDConfig.get()
local savedRepack = cfg.settings["enableFARPRepack"]
cfg.settings["enableFARPRepack"] = true

local function cratesBy(spawner)
    local out = {}
    for _, c in pairs(cm.crates) do if c.spawnedBy == spawner then out[#out + 1] = c end end
    return out
end

local function ourScene()
    for _, sc in pairs(sm._active) do
        if sc._modelName == "Countryside FARP" and sc._params and sc._params.player == MOCK then return sc end
    end
end

local function finish()
    for _, c in pairs(cm.crates) do
        if c.spawnedBy == MOCK then cm:destroyCrate(c.crateName) end
    end
    local sc = ourScene()
    if sc then sm:packScene(sc) end
    cfg.settings["enableFARPRepack"] = savedRepack
    Unit.getByName = origGetByName
    trigger.action.outTextForGroup = origOutTextForGroup
    CTLDPlayerManager.getInstance()._players[MOCK] = nil
    _SCN_FPL_RUNNING = false
    if failed == 0 then
        _SCN_FPL_RESULT = string.format("%s PASS %d/%d", TAG, passed, passed)
    else
        _SCN_FPL_RESULT = string.format("%s FAIL %d/%d: %s", TAG, failed, passed + failed, table.concat(reasons, " | "))
    end
    trigger.action.outText(_SCN_FPL_RESULT, 15)
    log("%s (cleanup done)", _SCN_FPL_RESULT)
end

local function guarded(fn)
    local ok, err = pcall(fn)
    if not ok then
        failed = failed + 1
        reasons[#reasons + 1] = "error: " .. tostring(err)
        log("ERROR in step: %s", tostring(err))
        finish()
    end
end

--- The mock's "Pack Countryside FARP" command, from a freshly built menu (nil when the entry is absent).
local function packNode()
    local playerObj = { unitName = MOCK, groupId = GROUP_ID, groupName = "FPL_mock_group", coalition = BLUE,
                        typeName = "UH-1H", isTransport = true, canCarryVehicles = false }
    CTLDPlayerManager.getInstance()._players[MOCK] = playerObj
    CTLDPlayerManager.getInstance():buildMenu(playerObj)
    cm:refreshPackEquiptSection(playerObj, false, true)
    local menu = ctld.MenuManager:getInstance():getMenuByGroupId(GROUP_ID)
    return menu and menu:_getNode({ ctld.tr("CTLD"), ctld.tr("Crate Commands"), ctld.tr("Pack Equipt"),
                                    ctld.tr("Pack %1", "Countryside FARP") })
end

-- ── 1. Redeploy a Countryside FARP with a stock ──────────────────────────────
local snapshot = { liquid = { [0] = FUEL, [1] = 0, [2] = 0, [3] = 0 }, weapon = {}, aircraft = {} }
local scene = sm:playSceneAtPos("Countryside FARP", pt, BLUE, country.id.USA,
                                { player = MOCK, repackData = { warehouseSnapshot = snapshot } })
check("1 Countryside FARP redeployed with a stock", scene ~= nil, "playSceneAtPos returned nil")
if not scene then
    finish()
    return _SCN_FPL_RESULT
end

-- ── 2. A pack while it lays out is refused ───────────────────────────────────
timer.scheduleFunction(function()
    guarded(function()
        local sc = ourScene()
        check("2.0 the FARP is still laying out at +10 s", sc ~= nil and not sc._completed, "already complete or gone")
        local node = packNode()
        check("2.1 the Pack entry is offered during the layout", node ~= nil, "no Pack entry")
        if not (sc and node) then return finish() end
        local nSaid = #said
        node.functionToCall({ unitName = MOCK, sceneName = sc._name })
        local msg = said[nSaid + 1] or ""
        local seconds = tonumber(msg:match("(%d+) s"))
        log("refusal: '%s'", msg)
        check("2.2 the pack is refused with the time left", msg:find("still being laid out", 1, true) ~= nil
              and seconds ~= nil and seconds >= 1 and seconds <= 60, "message '" .. msg .. "'")
        check("2.3 no crate created", #cratesBy(MOCK) == 0, #cratesBy(MOCK) .. " crate(s)")
        check("2.4 the FARP goes on laying out", ourScene() == sc, "the scene left the active set")

        -- ── 3. Once laid out, the pack goes through with the stock ───────────
        local deadline = timer.getTime() + 120
        local function waitComplete()
            guarded(function()
                local s3 = ourScene()
                if s3 and s3._completed then
                    local ab = s3._params.farpName and Airbase.getByName(s3._params.farpName)
                    local fuel = ab and ab:getWarehouse() and ab:getWarehouse():getLiquidAmount(0) or -1
                    check("3.1 the laid-out FARP holds the stock", fuel >= FUEL - 100, "jet fuel " .. tostring(fuel))
                    local n3 = packNode()
                    local model = sm:getModel("Countryside FARP")
                    local required = model.crate.cratesRequired or 1
                    n3.functionToCall({ unitName = MOCK, sceneName = s3._name })
                    local crates = cratesBy(MOCK)
                    check("3.2 the pack goes through", #crates == required, #crates .. " crates, expected " .. required)
                    local stocked = #crates > 0
                    for _, c in ipairs(crates) do
                        local snap = c.metadata and c.metadata.warehouseSnapshot
                        stocked = stocked and snap ~= nil and (snap.liquid and snap.liquid[0] or 0) >= FUEL - 100
                    end
                    check("3.3 every crate carries the stock", stocked, "a crate lacks the jet fuel")
                    check("3.4 the scene is gone", ourScene() == nil, "the scene is still active")
                    return finish()
                end
                if timer.getTime() > deadline then
                    check("3.1 the FARP finished laying out", false, "not complete after 120 s")
                    return finish()
                end
                timer.scheduleFunction(waitComplete, nil, timer.getTime() + 3)
            end)
        end
        timer.scheduleFunction(waitComplete, nil, timer.getTime() + 3)
    end)
    return nil
end, nil, timer.getTime() + 10)

return _SCN_FPL_RESULT
end

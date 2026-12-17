---@diagnostic disable
-- @tier: auto
-- =============================================================================
-- AUTO -- FEAT-CRATE-SECTION-VISIBILITY ticket 06: crate sections in Request Equipment
-- =============================================================================
-- Builds the Request Equipment menu of a BLUE UH-1H standing at the centre of a real BLUE logistics
-- zone of the mission, with the real crate manager, configuration and zone manager; only the menu
-- is a recorder (no F10 entry is created, nothing is spawned). Reads which section submenus the
-- builder adds under the zone:
--
-- F-CSV.1 : default configuration -> the BLUE sections are shown (Combat Vehicles, Drone...)
-- F-CSV.2 : hiddenCrateSections = {SAM long range} -> that section absent, the others present
-- F-CSV.3 : a hidden section's crate is still found by its weight
-- F-CSV.4 : an emptied section (Artillery = {}) -> absent
-- F-CSV.5 : JTAC drops off -> Drone (BLUE: JTAC crate only) absent
-- F-CSV.6 : an unknown hidden name -> ignored (sections unchanged) and logged once
--
-- Everything is restored at the end: settings, the processed catalogue tables (scene crates
-- injected after start included), the menu manager and Unit.getByName.
-- =============================================================================

if not ctld or not ctld.utils then
    trigger.action.outText("[SCN-CSV] ABORT: CTLD not initialized. Inject CTLD.lua first.", 15)
    _SCN_CSV_RESULT = "[SCN-CSV] ABORT: CTLD not initialized"
    return _SCN_CSV_RESULT
end

if _SCN_CSV_RUNNING then
    trigger.action.outText("[SCN-CSV] already running -- wait or restart DCS.", 10)
    return _SCN_CSV_RESULT or "[SCN-CSV] RUNNING"
end
_SCN_CSV_RUNNING = true
_SCN_CSV_RESULT  = "[SCN-CSV] STARTED"

do  -- isolation scope
local cfg = CTLDConfig.get()
local TAG = "[SCN-CSV]"
local _t0 = os.clock()

local function log(msg) ctld.utils.log("INFO", "%s %s", TAG, msg) end

local passed, failed = 0, 0

local function check(id, desc, cond, detail)
    if cond then
        passed = passed + 1
        log("[PASS] " .. id .. ": " .. desc)
    else
        failed = failed + 1
        log("[FAIL] " .. id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
        error(id .. ": " .. desc .. (detail and (" | " .. detail) or ""))
    end
end

-- ---- saved state ------------------------------------------------------------
local mgr = CTLDCrateManager.getInstance()
local saved = {
    hidden     = cfg.settings["hiddenCrateSections"],
    crates     = cfg.settings["spawnableCrates"],
    jtac       = cfg.settings["JTAC_dropEnabled"],
    processed  = mgr._processedCrates,
    weights    = mgr._weightIndex,
    hiddenSet  = mgr._hiddenSections,
    getMM      = ctld.MenuManager.getInstance,
    getByName  = Unit.getByName,
    inAir      = ctld.utils.inAir,
    utilsLog   = ctld.utils.log,
}

local function cleanup()
    cfg.settings["hiddenCrateSections"] = saved.hidden
    cfg.settings["spawnableCrates"]     = saved.crates
    cfg.settings["JTAC_dropEnabled"]    = saved.jtac
    mgr._processedCrates = saved.processed
    mgr._weightIndex     = saved.weights
    mgr._hiddenSections  = saved.hiddenSet
    ctld.MenuManager.getInstance = saved.getMM
    Unit.getByName   = saved.getByName
    ctld.utils.inAir = saved.inAir
    ctld.utils.log   = saved.utilsLog
end

-- ---- the recorder menu --------------------------------------------------------
local sectionsShown = {}
local recorder = {
    clearBranch = function() end,
    addCommand  = function() end,
    refresh     = function() end,
    addSubMenu  = function(_, path, name)
        if #path == 3 then sectionsShown[name] = true end   -- { CTLD, Request Equipment, <zone> }
    end,
}

local PLAYER_UNIT = "SCN_CSV_UH1H"
local player = { unitName = PLAYER_UNIT, groupId = 99731, groupName = "SCN_CSV_GRP",
                 coalition = coalition.side.BLUE, typeName = "UH-1H", isTransport = true }

local zoneCenter

local function build()
    sectionsShown = {}
    mgr:refreshRequestEquipmentSection(player)
    return sectionsShown
end

-- Re-run the real catalogue processing on the current settings (hidden list, crates).
local function reprocess()
    mgr:_processSpawnableCrates()
end

local function count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
local function names(t) local l = {}; for k in pairs(t) do l[#l + 1] = k end; table.sort(l); return table.concat(l, ", ") end

local _ok, _err = pcall(function()
    -- A real BLUE logistics zone that offers crates.
    local zone
    for _, z in ipairs(CTLDZoneManager.getInstance():getLogisticZonesForCoalition(coalition.side.BLUE)) do
        if not (z.services and z.services.cratesPickup == false) then zone = z; break end
    end
    if not zone then error("ABORT: no BLUE logistics zone offering crates in this mission") end
    zoneCenter = zone:getCenter()
    log("zone " .. tostring(zone:registryKey()))

    ctld.MenuManager.getInstance = function() return { getMenuByGroupId = function() return recorder end } end
    ctld.utils.inAir = function() return false end
    Unit.getByName = function(n)
        if n == PLAYER_UNIT then
            return {
                isExist     = function() return true end,
                getPoint    = function() return { x = zoneCenter.x, y = 0, z = zoneCenter.z } end,
                getTypeName = function() return "UH-1H" end,
                getCoalition = function() return coalition.side.BLUE end,
            }
        end
        return saved.getByName(n)
    end

    -- F-CSV.1 default configuration
    cfg.settings["JTAC_dropEnabled"] = true
    cfg.settings["hiddenCrateSections"] = {}
    reprocess()
    local s = build()
    check("F-CSV.1", "default: Combat Vehicles, SAM long range and Drone shown", s["Combat Vehicles"] and s["SAM long range"] and s["Drone"], names(s))
    local baseline = count(s)

    -- F-CSV.2 hide one section
    cfg.settings["hiddenCrateSections"] = { "SAM long range" }
    reprocess()
    s = build()
    check("F-CSV.2", "SAM long range hidden, the others still shown", not s["SAM long range"] and s["Combat Vehicles"] and count(s) == baseline - 1, names(s))

    -- F-CSV.3 the hidden section's crates stay known by weight
    local samWeight
    for _, e in ipairs(saved.crates["SAM long range"] or {}) do
        if e.weight then samWeight = e.weight; break end
    end
    check("F-CSV.3", "a hidden section's crate is still found by its weight", samWeight and mgr:findDescriptorByWeight(samWeight) ~= nil, tostring(samWeight))

    -- F-CSV.4 empty a section
    local crates = {}
    for k, v in pairs(saved.crates) do crates[k] = v end
    crates["Artillery"] = {}
    cfg.settings["spawnableCrates"] = crates
    cfg.settings["hiddenCrateSections"] = {}
    reprocess()
    s = build()
    check("F-CSV.4", "an emptied section is not shown", not s["Artillery"] and s["Combat Vehicles"], names(s))
    cfg.settings["spawnableCrates"] = saved.crates

    -- F-CSV.5 JTAC drops off: BLUE's Drone section holds only a JTAC crate
    cfg.settings["JTAC_dropEnabled"] = false
    reprocess()
    s = build()
    check("F-CSV.5", "Drone not shown while JTAC drops are off", not s["Drone"] and s["Combat Vehicles"], names(s))
    cfg.settings["JTAC_dropEnabled"] = true

    -- F-CSV.6 an unknown name: ignored and logged once
    local warned = 0
    ctld.utils.log = function(level, fmt, ...)
        if level == "WARNING" and tostring(fmt):find("hiddenCrateSections", 1, true) then warned = warned + 1 end
        return saved.utilsLog(level, fmt, ...)
    end
    cfg.settings["hiddenCrateSections"] = { "No Such Section" }
    reprocess()
    ctld.utils.log = saved.utilsLog
    s = build()
    check("F-CSV.6", "an unknown hidden name is ignored and logged once", count(s) == baseline and warned == 1, "shown=" .. count(s) .. " warned=" .. warned)
end)

local _ms = math.floor((os.clock() - _t0) * 1000)
pcall(cleanup)
_SCN_CSV_RUNNING = false

if not _ok then
    local reason = tostring(_err)
    if reason:find("ABORT:", 1, true) then
        _SCN_CSV_RESULT = TAG .. " " .. reason:sub(reason:find("ABORT:", 1, true))
    else
        _SCN_CSV_RESULT = TAG .. " FAIL: " .. reason
    end
    trigger.action.outText(_SCN_CSV_RESULT, 60, true)
    return _SCN_CSV_RESULT
end

_SCN_CSV_RESULT = TAG .. " PASS " .. passed .. "/" .. (passed + failed) .. " (" .. _ms .. "ms)"
trigger.action.outText(_SCN_CSV_RESULT, 30, true)
return _SCN_CSV_RESULT

end  -- do isolation scope
return _SCN_CSV_RESULT

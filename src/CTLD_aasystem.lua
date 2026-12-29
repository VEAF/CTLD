-- ============================================================
-- CTLD_aasystem.lua
-- CTLDCrateAssemblyManager singleton
--
-- Manages multi-part AA system assembly, rearm, and repair.
-- Supported systems: HAWK, Patriot, NASAMS, BUK, KUB, S-300.
--
-- Spawn geometry:
--   All parts are placed relative to the unpacking transport unit
--   (same pattern as CTLD_fob.lua: reference point at 100 m / 12 o'clock
--   of the transport, then parts arranged in a circle of radius spawnRadius
--   around that reference).  This avoids terrain issues caused by scattered
--   crate positions.
--
-- Usage (called by M7 menu):
--   local aam = CTLDCrateAssemblyManager.getInstance()
--   local handled = aam:tryUnpackOrRepair(heliUnit, crate, allCrates, radius)
--   -- if handled == false, caller falls through to standard unpack.
--
-- Events published:
--   OnAASystemDeployed  — full system assembled for the first time
--   OnAASystemRearmed   — extra launchers added to an existing complete system
--   OnAASystemRepaired  — damaged system respawned in place
--
-- Config keys: aaSystemTemplates, AASystemLimitRED, AASystemLimitBLUE,
--              AASystemCrateStacking
--
-- Dependencies: class (lib/class.lua), ctld.utils, ctld.gs,
--               EventDispatcher
-- DCS API: Unit, Group, land.getHeight, timer, trigger.action
-- ============================================================

---@diagnostic disable
ctld = ctld or {}

-- ============================================================
-- AA system templates (catalogue data, see below).
-- ============================================================

CTLDCrateAssemblyManager = class()
CTLDCrateAssemblyManager._instance = nil

-- AA system templates (FEAT-AA-SYSTEM-TEMPLATES): built from the catalogue key `aaSystemTemplates` by
-- CTLDConfig:load (buildTemplates below). The deployable crates live in the catalogue too (spawnableCrates);
-- each element names the crate that builds it by its weight, so a crate identifies exactly one template.
--
-- Catalogue entry (keyed by the template name):
--   side      number   coalition owning this system (1=RED, 2=BLUE)
--   elements  array:
--     unit         string  DCS type name of the ground unit spawned
--     desc         string  i18n key of the element (missing-part messages)
--     crateWeight  number  weight of the crate that builds this element (absent when noCrate)
--     noCrate      bool    true = always present at assembly, no crate needed
--     launcher     bool    true = this element triggers rearm detection
--     traverse     number  traverse of the unit in degrees (360 = turns all round)
--     units        array   { angle, distance, heading }: degrees and metres relative to the main defence axis
--                          and the site centre (the polar convention of scene steps)
-- Built entry: { name, side, count (= #parts), parts = { DCSTypename, desc, crateWeight, NoCrate, launcher,
--   traverse, units } }, sorted by name.
CTLDCrateAssemblyManager.TEMPLATES = {}

--- Build the runtime templates from the catalogue map `aaSystemTemplates`.
-- @param map table|nil  template name -> catalogue entry
-- @return array  built templates, sorted by name
function CTLDCrateAssemblyManager.buildTemplates(map)
    local out = {}
    for name, entry in pairs(map or {}) do
        if type(entry) == "table" then
            local parts = {}
            for _, el in ipairs(entry.elements or {}) do
                parts[#parts + 1] = {
                    DCSTypename = el.unit,
                    desc        = el.desc or el.unit,
                    crateWeight = el.crateWeight,
                    NoCrate     = el.noCrate and true or nil,
                    launcher    = el.launcher and true or nil,
                    traverse    = el.traverse or 360,
                    units       = el.units or {},
                    overCrating = el.overCrating,
                }
            end
            out[#out + 1] = {
                name = name, side = entry.side, count = #parts, parts = parts,
                overCrating      = entry.overCrating or "reinforce",
                minSpacing       = entry.minSpacing or 10,
                depthStep        = entry.depthStep or 30,
                clearance        = entry.clearance or 50,
                active           = entry.active ~= false,
            }
        end
    end
    table.sort(out, function(x, y) return x.name < y.name end)
    -- FEAT-AA-SYSTEM-TEMPLATES ticket 04: two templates naming the same crate weight build the wrong system.
    local seen = {}
    for _, t in ipairs(out) do
        for _, p in ipairs(t.parts) do
            local w = p.crateWeight
            if w then
                if seen[w] and seen[w] ~= t.name and ctld.utils and ctld.utils.log then
                    ctld.utils.log("WARN", "CTLDCrateAssemblyManager: crate weight %s is used by templates '%s' and '%s'",
                        tostring(w), seen[w], t.name)
                end
                seen[w] = seen[w] or t.name
            end
        end
    end
    return out
end

--- The crate weights of the inactive templates that no active template uses (FEAT-AA-SYSTEM-TEMPLATES ticket 12):
-- those crates are not offered in Request Equipment.
-- @return table  weight -> true
function CTLDCrateAssemblyManager.inactiveWeights(catalogue)
    local hidden, used = {}, {}
    local offNames, offTypes, usedTypes = {}, {}, {}
    for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
        local off = (t.active == false)
        if off then offNames[t.name] = true end
        for _, p in ipairs(t.parts) do
            if off then offTypes[p.DCSTypename] = true else usedTypes[p.DCSTypename] = true end
            if p.crateWeight then
                if off then hidden[p.crateWeight] = true else used[p.crateWeight] = true end
            end
        end
    end
    -- Crates no element names: the repair crate, and the crates of the elements that need none.
    for _, entries in pairs(catalogue or {}) do
        for _, e in ipairs(entries) do
            if e.weight and (offNames[e._repairFor] or (offTypes[e.unit] and not usedTypes[e.unit])) then
                hidden[e.weight] = true
            end
        end
    end
    for w in pairs(used) do hidden[w] = nil end
    return hidden
end

-- The systems whose launcher count the removed aaLaunchers setting used to size (catalogue < 2.9.0).
local _AA_LAUNCHERS_SIZED = {
    ["HAWK AA System"] = true, ["NASAMS AA System"] = true,
    ["BUK AA System"]  = true, ["KUB AA System"]    = true,
}

--- Give the launcher element of the systems aaLaunchers used to size `n` units, in place: spread over the
-- arc of the drawn launchers with the CTLD 2 spacing, at their distance, facing outward when they did, else with their heading.
-- @param map table|nil  aaSystemTemplates (template name -> catalogue entry)
-- @param n   number     launcher count (the snapshot's aaLaunchers)
function CTLDCrateAssemblyManager.resizeLaunchers(map, n)
    n = math.floor(n)
    if type(map) ~= "table" or n < 1 then return end
    for name, entry in pairs(map) do
        if _AA_LAUNCHERS_SIZED[name] and type(entry) == "table" then
            for _, el in ipairs(entry.elements or {}) do
                local drawn = el.launcher and el.units or nil
                if drawn and #drawn > 1 and #drawn ~= n then
                    -- CTLD 2 spacing: the element's arc split in n equal steps from its first unit.
                    local m, first, last = #drawn, drawn[1], drawn[#drawn]
                    local arc = ((last.angle - first.angle) % 360) * m / (m - 1)
                    local outward = (first.heading or 0) == (first.angle or 0)
                    local units = {}
                    for i = 1, n do
                        local a = first.angle + arc * (i - 1) / n
                        units[i] = { angle = a, distance = first.distance, heading = outward and a or first.heading }
                    end
                    el.units = units
                end
            end
        end
    end
end

-- ============================================================
-- Singleton
-- ============================================================

function CTLDCrateAssemblyManager.getInstance()
    if not CTLDCrateAssemblyManager._instance then
        local o = setmetatable({}, CTLDCrateAssemblyManager)
        o:init()
        CTLDCrateAssemblyManager._instance = o
    end
    return CTLDCrateAssemblyManager._instance
end

function CTLDCrateAssemblyManager:init()
    -- groupName → { details = [{point,unit,name,hdg}], template = template }
    self._completeSystems = {}
    ctld.utils.log("INFO", "CTLDCrateAssemblyManager: init complete")
end

-- ============================================================
-- Module-local helpers
-- ============================================================

-- _REARM_DIST / _ASSEMBLY_DIST are MM-configurable: ctld.gs("aaRearmDistance") /
-- ctld.gs("aaAssemblyDistance") (externalised to CTLD_config.yaml).

--- The site centre: `dist` metres (default 100) ahead of a position along a heading.
local function _centreAhead(pt, hdg, dist)
    dist = dist or 100
    local fx  = pt.x + math.cos(hdg) * dist
    local fz  = pt.z + math.sin(hdg) * dist
    return { x = fx, y = land.getHeight({ x = fx, y = fz }), z = fz }
end

--- The main defence axis of a site deployed by a transport: its heading, radians.
local function _axisOf(transport)
    return ctld.utils.getHeadingInRadians("CTLDCrateAssemblyManager._axisOf", transport, true)
end

--- The message line announcing a site's main defence axis, in whole magnetic degrees (the pilot's compass), or
-- from map north when DCS gives no declination (maintainer, 2026-12-27).
-- @param axis  number  map-frame heading, radians
-- @param point vec3    where the site stands
local function _axisLine(axis, point)
    local decl = ctld.utils.getMagneticDeclination(point)
    if decl then
        -- the compasses of DCS count from map north: no correction towards true north
        local mag = axis - decl
        return ctld.tr("Main defence axis: %1° magnetic", math.floor(math.deg(mag) + 0.5) % 360)
    end
    return ctld.tr("Main defence axis: %1° (map north)", math.floor(math.deg(axis) + 0.5) % 360)
end

--- The main defence axis of a system an AI transport delivers, map frame, radians: the drop-off zone's axis
-- (`aaAxis`, magnetic degrees) when it has one, else the transport's heading at landing (maintainer, 2026-12-27).
-- Without a declination the zone's axis is taken from map north, and a log line says so.
-- @param zone      table|nil  the AI drop-off zone (aiAaAxis)
-- @param transport Unit
-- @param point     vec3       where the transport landed
-- @return number
function CTLDCrateAssemblyManager.deliveryAxis(zone, transport, point)
    if zone and zone.aiAaAxis then
        local rad = math.rad(zone.aiAaAxis)
        local decl = ctld.utils.getMagneticDeclination(point)
        if not decl then
            ctld.utils.log("WARN", "CTLDCrateAssemblyManager: no magnetic declination, the axis %s of zone '%s' is taken from map north",
                tostring(zone.aiAaAxis), tostring(zone.dcsName or zone.zoneName))
            return rad % (2 * math.pi)
        end
        return (rad + decl) % (2 * math.pi)
    end
    return _axisOf(transport)
end

--- Compute the reference spawn origin: 100 m at 12 o'clock from the transport.
-- Mirrors _computeCentroid in CTLD_fob.lua.
local function _computeOrigin(transport)
    return _centreAhead(transport:getPoint(), _axisOf(transport))
end

--- True when a crate descriptor builds a template part: by the part's crate weight when it has one,
-- by its DCS type otherwise (a crate-less part, a descriptor without weight, or a weight no template claims).
local function _weightClaimed(weight)
    for _, t in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
        for _, p in ipairs(t.parts) do
            if p.crateWeight == weight then return true end
        end
    end
    return false
end

local function _crateBuildsPart(descriptor, part)
    if part.crateWeight and descriptor.weight then
        if descriptor.weight == part.crateWeight then return true end
        -- A crate of the mission maker's own, whose weight no template claims, builds by its unit type (legacy).
        if _weightClaimed(descriptor.weight) then return false end
    end
    return descriptor.unit ~= nil and descriptor.unit == part.DCSTypename
end

--- The DCS type of the template part a crate builds, or nil.
local function _partOfCrate(descriptor, template)
    for _, part in ipairs(template.parts) do
        if _crateBuildsPart(descriptor, part) then return part.DCSTypename end
    end
    return nil
end

--- True when a crate builds the launcher part of a template.
local function _crateIsLauncher(descriptor, template)
    for _, part in ipairs(template.parts) do
        if part.launcher and _crateBuildsPart(descriptor, part) then return true end
    end
    return false
end

-- ============================================================
-- Public helpers
-- ============================================================

--- Find the AA template that owns a given unit type or repair marker.
-- @param unitName  string|nil  DCS type name (from crate descriptor.unit), or nil
-- @param repairFor string|nil  template name (from crate descriptor._repairFor), or nil
-- @param weight    number|nil  crate weight (from crate descriptor.weight): a crate identifies one template
-- @return table|nil, boolean   template entry (or nil), isRepair flag
function CTLDCrateAssemblyManager:getTemplateForUnit(unitName, repairFor, weight)
    local descriptor = { unit = unitName, weight = weight }
    -- A unit type can belong to several templates: an active one wins over an inactive one.
    local inactive
    for _, tmpl in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
        if repairFor and tmpl.name == repairFor then return tmpl, true end
        if unitName or weight then
            for _, part in ipairs(tmpl.parts) do
                if _crateBuildsPart(descriptor, part) then
                    if tmpl.active ~= false then return tmpl, false end
                    inactive = inactive or tmpl
                    break
                end
            end
        end
    end
    return inactive, false
end

--- Count complete active AA systems for a given coalition.
-- A system is complete when its group is still alive and contains the
-- required number of unique part types.
-- @param coalitionId number  coalition.side.*
-- @return number
function CTLDCrateAssemblyManager:countComplete(coalitionId)
    local count = 0
    for groupName, entry in pairs(self._completeSystems) do
        local grp = Group.getByName(groupName)
        if grp and grp:getCoalition() == coalitionId then
            local units = grp:getUnits() or {}
            local uniqueTypes = {}
            for _, u in ipairs(units) do
                if u:getLife() > 0 then
                    uniqueTypes[u:getTypeName()] = true
                end
            end
            local typeCount = 0
            for _ in pairs(uniqueTypes) do typeCount = typeCount + 1 end
            if typeCount >= entry.template.count then
                count = count + 1
            end
        end
    end
    return count
end

--- Return the config limit for a coalition.
-- @param coalitionId number
-- @return number
function CTLDCrateAssemblyManager:getAllowedCount(coalitionId)
    if coalitionId == coalition.side.BLUE then
        return ctld.gs("AASystemLimitBLUE")
    end
    return ctld.gs("AASystemLimitRED")
end

--- Find an AA system template by its display name.
-- Used by aiPickVehicleEntry (Feature U) to detect AA system names in vehicleStock.
-- @param name string   template display name (e.g. "HAWK AA System")
-- @return table|nil    template entry from TEMPLATES, or nil
function CTLDCrateAssemblyManager:getTemplateByName(name)
    if not name then return nil end
    for _, tmpl in ipairs(CTLDCrateAssemblyManager.TEMPLATES) do
        if tmpl.name == name then return tmpl end
    end
    return nil
end

--- Spawn an AA system directly at a given world point, bypassing crate assembly.
-- Called by onAILand dropoff when vEntry.isAASystem=true (Feature U).
-- @param templateName string   display name of the template (e.g. "HAWK AA System")
-- @param point        vec3     position of the transport (the site centre is 100 m ahead of it)
-- @param coa          number   coalition.side.*
-- @param countryId    number   DCS country ID (from Unit:getCountry())
-- @return boolean     true if spawned successfully
function CTLDCrateAssemblyManager:spawnSystemAt(templateName, point, coa, countryId, axis)
    local template = self:getTemplateByName(templateName)
    if not template then
        ctld.utils.log("WARN",
            "CTLDCrateAssemblyManager:spawnSystemAt — template '%s' not found", templateName)
        return false, ctld.tr("unknown system")
    end

    if template.active == false then
        ctld.utils.log("WARN",
            "CTLDCrateAssemblyManager:spawnSystemAt: template '%s' is inactive, AI delivery refused", templateName)
        return false, ctld.tr("system not active")
    end

    -- Check system limit
    local active  = self:countComplete(coa)
    local allowed = self:getAllowedCount(coa)
    if active + 1 > allowed then
        ctld.utils.log("WARN",
            "CTLDCrateAssemblyManager:spawnSystemAt — AA system limit reached (%d/%d)",
            active, allowed)
        trigger.action.outTextForCoalition(
            coa,
            ctld.tr("Cannot deploy %1: AA system limit reached (%2/%3)",
                templateName, active, allowed),
            10)
        return false, ctld.tr("AA system limit reached")
    end

    -- Same site as a pilot's unpack: centre ahead of the transport, oriented by its heading.
    axis = axis or 0
    local centre = _centreAhead(point, axis, CTLDCrateAssemblyManager.centreDistance(template))
    local positions, types, headings = self:computeSite(template, centre, axis)

    local spawnedGroup = self:_spawnGroup(positions, types, headings, countryId)
    if not spawnedGroup then
        ctld.utils.log("ERROR",
            "CTLDCrateAssemblyManager:spawnSystemAt — _spawnGroup failed for %s", templateName)
        return false, ctld.tr("DCS refused to create it")
    end

    self._completeSystems[spawnedGroup:getName()] = {
        details  = self:_getDetails(spawnedGroup, template),
        template = template,
    }

    EventDispatcher.getInstance():publish("OnAASystemDeployed", {
        systemName = template.name,
        groupName  = spawnedGroup:getName(),
        heli       = nil,
        coalition  = coa,
        position   = centre,
        timestamp  = timer.getAbsTime(),
    })

    trigger.action.outTextForCoalition(
        coa,
        ctld.tr("AI deployed a full %1.\n\nAA Active System limit: %2\nActive: %3",
            template.name, allowed, active + 1) .. "\n" .. _axisLine(axis, centre),
        10)

    ctld.utils.log("INFO",
        "CTLDCrateAssemblyManager:spawnSystemAt — deployed %s group=%s coalition=%d",
        template.name, spawnedGroup:getName(), coa)
    return true
end

-- ============================================================
-- Main entry point
-- ============================================================

--- Try to handle an unpack action as an AA system operation.
-- Called by the M7 menu controller before falling through to standard unpack.
--
-- @param heli      Unit        transport unit performing the action
-- @param crate     CTLDCrate   the nearest crate (already confirmed on ground)
-- @param allCrates table       CTLDCrateManager.crates  (name → CTLDCrate)
-- @param radius    number|nil  search radius for nearby crates (default 500 m)
-- @return boolean  true if an AA action was performed (caller must not unpack further)
function CTLDCrateAssemblyManager:tryUnpackOrRepair(heli, crate, allCrates, radius)
    if not crate or not crate.descriptor then return false end
    -- An assembly never takes a crate of the other side.
    local side, usable = heli and heli:getCoalition(), {}
    for name, c in pairs(allCrates or {}) do
        if CTLDCrateManager.isUsableBy(c, side) then usable[name] = c end
    end
    allCrates = usable

    local unitName  = crate.descriptor.unit
    local repairFor = crate.descriptor._repairFor
    local template, isRepair = self:getTemplateForUnit(unitName, repairFor, crate.descriptor.weight)
    if not template then return false end
    if template.active == false then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(heli),
            ctld.tr("%1 is not available in this mission.", template.name), 10)
        return true
    end

    if isRepair then
        self:_repair(heli, crate, template)
    else
        self:_assemble(heli, crate, allCrates, template, radius or ctld.gs("aaAssemblyDistance"))
    end
    return true
end

-- ============================================================
-- _assemble  (new deployment or rearm path)
-- ============================================================

--- Main assembly logic: collect nearby parts, check completeness, spawn.
-- First tries the rearm path if the nearest crate is a launcher and a
-- complete system exists within rearm distance.
-- @param heli      Unit
-- @param crate     CTLDCrate   nearest crate (the one the player is at)
-- @param allCrates table       name → CTLDCrate
-- @param template  table
-- @param radius    number      part search radius in metres
function CTLDCrateAssemblyManager:_assemble(heli, crate, allCrates, template, radius)
    -- Rearm path: launcher crate + existing complete system nearby
    if _crateIsLauncher(crate.descriptor, template) then
        if self:_rearm(heli, crate, allCrates, template) then return end
    end

    -- Compute reference origin (100 m / 12 o'clock of heli)
    local origin = _computeOrigin(heli)

    -- ---- Collect all on-ground crates that are parts of this template ----
    -- systemParts[partName] = { desc, launcher, NoCrate, found, required, crates[] }
    local systemParts = {}
    for _, part in ipairs(template.parts) do
        systemParts[part.DCSTypename] = {
            desc     = part.desc,
            launcher = part.launcher,
            NoCrate  = part.NoCrate,
            found    = part.NoCrate and 1 or 0,
            required = 1,
            crates   = {},
        }
    end

    for _, c in pairs(allCrates) do
        if c:isOnGround() and c.descriptor then
            local pName = _partOfCrate(c.descriptor, template)
            if pName and systemParts[pName] then
                local dist = ctld.utils.getDistance(
                    "CTLDCrateAssemblyManager:_assemble",
                    origin, c.position)
                if dist <= radius then
                    local sp = systemParts[pName]
                    -- First occurrence: read cratesRequired from descriptor
                    if sp.found == 0 then
                        sp.required = c.descriptor.cratesRequired or 1
                    end
                    sp.found = sp.found + 1
                    table.insert(sp.crates, c)
                end
            end
        end
    end

    -- ---- Check completeness, build missing-parts message ----
    local missingTxt = ""
    for _, part in ipairs(template.parts) do
        local sp = systemParts[part.DCSTypename]
        if sp.found < sp.required then
            missingTxt = missingTxt .. ctld.tr("Missing %1\n", "Missing " .. sp.desc .. "\n")
        end
    end

    if missingTxt ~= "" then
        trigger.action.outTextForGroup(
            ctld.utils.getGroupId(heli),
            ctld.tr("Cannot build %1\n%2\n\nOr the crates are not close enough together",
                    "Cannot build " .. template.name .. "\n" .. missingTxt ..
                    "\nOr the crates are not close enough together"),
            20)
        return
    end

    -- ---- Check system limit ----
    local coalitionId   = heli:getCoalition()
    local active        = self:countComplete(coalitionId)
    local allowed       = self:getAllowedCount(coalitionId)
    if active + 1 > allowed then
        trigger.action.outTextForGroup(
            ctld.utils.getGroupId(heli),
            ctld.tr("Out of parts for AA Systems. Current limit is %1\n",
                    "Out of parts for AA Systems. Current limit is " .. allowed),
            10)
        return
    end

    -- ---- Compute the site: complete crate sets per part, centre kept clear of the aircraft ----
    local stacking = ctld.gs("AASystemCrateStacking")
    local sets = {}
    for _, part in ipairs(template.parts) do
        local sp = systemParts[part.DCSTypename]
        sets[part.DCSTypename] = (stacking and not sp.NoCrate)
            and math.max(1, math.floor(sp.found / sp.required)) or 1
    end
    local axis = _axisOf(heli)
    local centre = _centreAhead(heli:getPoint(), axis, CTLDCrateAssemblyManager.centreDistance(template, sets))
    local positions, types, headings = self:computeSite(template, centre, axis, sets)

    -- ---- Spawn group first: the crates are consumed only once it exists (ADR 0028) ----
    local spawnedGroup = self:_spawnGroup(positions, types, headings, heli:getCountry())
    if not spawnedGroup then
        ctld.utils.log("ERROR", "CTLDCrateAssemblyManager:_assemble — spawnGroup failed for " .. template.name)
        trigger.action.outTextForGroup(ctld.utils.getGroupId(heli),
            ctld.tr("Unpack failed: the equipment could not be created."), 10)
        return
    end

    -- ---- Destroy consumed crates (the group exists) ----
    -- Use CTLDCrateManager:destroyCrate() so that OnCrateCleared is published for
    -- each consumed crate and the F10 unpack menu refreshes for nearby pilots.
    local cm = CTLDCrateManager.getInstance()
    local crateNames = {}   -- every crate the assembly consumed, for OnAASystemDeployed (issue #328)
    for _, part in ipairs(template.parts) do
        local sp = systemParts[part.DCSTypename]
        if sp.NoCrate then
            -- FIX-AASYSTEM-NOCRATE-LINGERS: a NoCrate part is always satisfied regardless of
            -- whether a real crate exists (see systemParts init above), so the amountFactor/
            -- "how many crates per system" arithmetic below doesn't apply — there is no such
            -- thing as "one system's worth" for a part that was never required to have a crate.
            -- If a real crate was found anyway (a mission maker or a confused pilot loaded one
            -- individually — see docs/developer/subsystems/aa.md, this is deliberately still
            -- possible), it was already counted as consumed during collection above, so destroy
            -- every one of them here, not just some.
            for _, c in ipairs(sp.crates) do
                crateNames[#crateNames + 1] = c.crateName
                cm:destroyCrate(c.crateName)
            end
        else
            -- Only the crates of the sets built: a crate left over from an incomplete set stays on the ground
            -- (CTLD 2 multiplied the crates found by the crates per set and destroyed them all).
            local toDelete  = sets[part.DCSTypename] * sp.required
            local deleted   = 0
            for _, c in ipairs(sp.crates) do
                if deleted >= toDelete then break end
                crateNames[#crateNames + 1] = c.crateName
                cm:destroyCrate(c.crateName)
                deleted = deleted + 1
            end
        end
    end

    self._completeSystems[spawnedGroup:getName()] = {
        details  = self:_getDetails(spawnedGroup, template),
        template = template,
    }

    EventDispatcher.getInstance():publish("OnAASystemDeployed", {
        systemName  = template.name,
        groupName   = spawnedGroup:getName(),
        crateNames  = crateNames,
        heli        = heli,
        coalition   = coalitionId,
        position    = centre,
        timestamp   = timer.getAbsTime(),
    })

    trigger.action.outTextForCoalition(
        coalitionId,
        ctld.tr("%1 successfully deployed a full %2 in the field.\n\nAA Active System limit: %3\nActive: %4",
            ctld.utils.getPlayerNameOrType(heli), template.name, allowed, active + 1) .. "\n" .. _axisLine(axis, centre),
        10)

    ctld.utils.log("INFO", string.format(
        "CTLDCrateAssemblyManager: deployed %s group=%s coalition=%d",
        template.name, spawnedGroup:getName(), coalitionId))
end

-- ============================================================
-- _rearm  (add launchers to existing complete system)
-- ============================================================

--- Add launcher crates to an existing complete system within rearm distance.
-- @param heli      Unit
-- @param crate     CTLDCrate   launcher crate
-- @param allCrates table
-- @param template  table
-- @return boolean  true if the rearm was handled (performed, or refused by DCS and reported)
function CTLDCrateAssemblyManager:_rearm(heli, crate, allCrates, template)
    local nearest = self:_findNearest(heli, template)
    if not nearest or nearest.dist > ctld.gs("aaRearmDistance") then return false end

    local grp   = nearest.group
    local units = grp:getUnits() or {}

    -- Collect current unit positions/types/headings from the live group
    local uniqueTypes = {}
    local points, types, headings = {}, {}, {}
    for _, u in ipairs(units) do
        if u:getLife() > 0 then
            uniqueTypes[u:getTypeName()] = true
            table.insert(points,   u:getPoint())
            table.insert(types,    u:getTypeName())
            table.insert(headings, ctld.utils.getHeadingInRadians(
                "CTLDCrateAssemblyManager:_rearm", u, true))
        end
    end

    local typeCount = 0
    for _ in pairs(uniqueTypes) do typeCount = typeCount + 1 end
    if typeCount < template.count then return false end  -- system not complete

    -- Respawn with same positions/types/headings (fully rearmed) first: the old group and the launcher crate
    -- go only once it exists (ADR 0028). A refusal keeps both; true still tells the caller the rearm was
    -- handled, so it does not go on to assemble a new system from the same crates.
    local spawnedGroup = self:_spawnGroup(points, types, headings, heli:getCountry())
    if not spawnedGroup then
        ctld.utils.log("ERROR", "CTLDCrateAssemblyManager:_rearm — spawnGroup failed, system and crate kept")
        trigger.action.outTextForGroup(ctld.utils.getGroupId(heli),
            ctld.tr("Unpack failed: the equipment could not be created."), 10)
        return true
    end

    -- Destroy old group
    self._completeSystems[grp:getName()] = nil
    grp:destroy()

    self._completeSystems[spawnedGroup:getName()] = {
        details  = self:_getDetails(spawnedGroup, template),
        template = template,
    }

    -- Destroy launcher crate through the crate manager: it also leaves the registry (no ghost crate)
    -- and OnCrateCleared is published.
    CTLDCrateManager.getInstance():destroyCrate(crate.crateName)

    EventDispatcher.getInstance():publish("OnAASystemRearmed", {
        systemName = template.name,
        groupName  = spawnedGroup:getName(),
        crateNames = { crate.crateName },
        heli       = heli,
        coalition  = heli:getCoalition(),
        timestamp  = timer.getAbsTime(),
    })

    trigger.action.outTextForCoalition(
        heli:getCoalition(),
        ctld.tr("%1 successfully rearmed a full %2 in the field",
            ctld.utils.getPlayerNameOrType(heli),
            template.name),
        20)

    ctld.utils.log("INFO", "CTLDCrateAssemblyManager: rearmed " .. template.name)
    return true
end

-- ============================================================
-- _repair  (respawn damaged system in place)
-- ============================================================

--- Repair a damaged AA system: respawn it at the same positions/headings.
-- @param heli      Unit
-- @param crate     CTLDCrate   repair crate
-- @param template  table
function CTLDCrateAssemblyManager:_repair(heli, crate, template)
    local nearest = self:_findNearest(heli, template)
    if not nearest or nearest.dist > ctld.gs("aaRearmDistance") then
        trigger.action.outTextForGroup(
            ctld.utils.getGroupId(heli),
            ctld.tr("Cannot repair %1. No damaged %1 within %2m",
                template.name, ctld.gs("aaRearmDistance")),
            10)
        return
    end

    local entry   = self._completeSystems[nearest.group:getName()]
    local oldGrp  = nearest.group

    local points, types, headings = {}, {}, {}
    for _, detail in ipairs(entry.details) do
        table.insert(points,   detail.point)
        table.insert(types,    detail.unit)
        table.insert(headings, detail.hdg)
    end

    -- Respawn first: the damaged group and the repair crate go only once the new group exists (ADR 0028).
    local spawnedGroup = self:_spawnGroup(points, types, headings, heli:getCountry())
    if not spawnedGroup then
        ctld.utils.log("ERROR", "CTLDCrateAssemblyManager:_repair — spawnGroup failed, system and crate kept")
        trigger.action.outTextForGroup(ctld.utils.getGroupId(heli),
            ctld.tr("Unpack failed: the equipment could not be created."), 10)
        return
    end

    -- Destroy old (damaged) group
    self._completeSystems[oldGrp:getName()] = nil
    oldGrp:destroy()

    self._completeSystems[spawnedGroup:getName()] = {
        details  = self:_getDetails(spawnedGroup, template),
        template = template,
    }

    -- Destroy repair crate through the crate manager (leaves the registry, publishes OnCrateCleared).
    CTLDCrateManager.getInstance():destroyCrate(crate.crateName)

    EventDispatcher.getInstance():publish("OnAASystemRepaired", {
        systemName = template.name,
        groupName  = spawnedGroup:getName(),
        crateNames = { crate.crateName },
        heli       = heli,
        coalition  = heli:getCoalition(),
        timestamp  = timer.getAbsTime(),
    })

    trigger.action.outTextForCoalition(
        heli:getCoalition(),
        ctld.tr("%1 successfully repaired a full %2 in the field.",
            ctld.utils.getPlayerNameOrType(heli),
            template.name),
        10)

    ctld.utils.log("INFO", "CTLDCrateAssemblyManager: repaired " .. template.name)
end

-- ============================================================
-- Internal helpers
-- ============================================================

--- Find the nearest complete AA system of a given template type
-- that belongs to the same coalition as heli.
-- @param heli      Unit
-- @param template  table
-- @return table|nil  { group=Group, dist=number }
function CTLDCrateAssemblyManager:_findNearest(heli, template)
    local best     = nil
    local bestDist = -1
    local heliPos  = heli:getPoint()

    for groupName, entry in pairs(self._completeSystems) do
        if entry.template.name == template.name then
            local grp = Group.getByName(groupName)
            if grp and grp:getCoalition() == heli:getCoalition() then
                local units = grp:getUnits() or {}
                for _, u in ipairs(units) do
                    if u:getLife() > 0 then
                        local d = ctld.utils.getDistance(
                            "CTLDCrateAssemblyManager:_findNearest",
                            u:getPoint(), heliPos)
                        if d and (bestDist < 0 or d < bestDist) then
                            bestDist = d
                            best     = grp
                        end
                        break
                    end
                end
            end
        end
    end

    if best then return { group = best, dist = bestDist } end
    return nil
end

--- Capture current positions/types/headings of all alive units in a group.
-- Used to persist state for repair.
-- @param group    DCS Group
-- @param template table
-- @return array   { point, unit, name, hdg }
function CTLDCrateAssemblyManager:_getDetails(group, template)
    local details = {}
    local units   = group:getUnits() or {}
    for _, u in ipairs(units) do
        table.insert(details, {
            point = u:getPoint(),
            unit  = u:getTypeName(),
            name  = u:getName(),
            hdg   = ctld.utils.getHeadingInRadians(
                        "CTLDCrateAssemblyManager:_getDetails", u, true),
        })
    end
    return details
end

--- The units of a site in polar form, over-crating applied (FEAT-AA-SYSTEM-TEMPLATES ticket 03).
-- Each part is laid out `sets[DCSTypename]` times (complete crate sets, default 1). Extra sets follow the part's
-- overCrating option, else the template's: "opposite" turns each set by 360/sets degrees (2 sets: the opposite sector), "reinforce" inserts the extra
-- units between the drawn ones within the part's share of the ring (the CTLD 2 stacking), "depth" puts each
-- extra set depthStep metres further from the centre than the drawn unit, wherever it stands. Extra units then step away from the centre until each one is at least
-- minSpacing from every other unit (automatic, no option); the drawn units never move.
-- @param template table      built template
-- @param sets     table|nil  DCSTypename -> number of complete crate sets
-- @return array of { type, angle, distance, heading } (degrees, metres, relative to the axis and the centre)
function CTLDCrateAssemblyManager.layout(template, sets)
    local out = {}
    local nParts = #(template.parts or {})
    for _, part in ipairs(template.parts or {}) do
        local s = math.max(1, math.floor((sets and sets[part.DCSTypename]) or 1))
        local mode = part.overCrating or template.overCrating or "reinforce"
        local units = part.units or {}
        local n = #units
        -- Units facing outward (heading = angle) keep facing outward when densified, others keep their heading.
        local outward = n > 0
        for _, u in ipairs(units) do
            if (u.heading or 0) ~= (u.angle or 0) then outward = false end
        end
        local placed = {}
        for j = 0, s - 1 do
            for i, u in ipairs(units) do
                local a, d, h = u.angle or 0, u.distance or 0, u.heading or 0
                if j > 0 then
                    if mode == "opposite" then
                        a, h = a + 360 * j / s, h + 360 * j / s
                    elseif mode == "depth" then
                        d = d + j * (template.depthStep or 30)
                    else
                        local gap
                        if n > 1 then
                            local o = (i < n) and units[i + 1] or units[i - 1]
                            gap = math.abs(((o.angle or 0) - a + 180) % 360 - 180)
                        else
                            gap = nParts > 0 and 360 / nParts or 0
                        end
                        a = a + gap * j / s
                        if outward then h = a end
                    end
                end
                placed[#placed + 1] = { type = part.DCSTypename, angle = a, distance = d, heading = h, extra = j > 0 }
            end
        end
        for _, pu in ipairs(placed) do out[#out + 1] = pu end
    end
    -- The drawn units never move; each extra unit steps away from the centre, metre by metre, until it is at
    -- least minSpacing from every unit already placed, whatever its element (maintainer, 2026-12-26).
    local want = template.minSpacing or 10
    local function gapTo(pu, other)
        local ap, aq = math.rad(pu.angle), math.rad(other.angle)
        local dx = pu.distance * math.cos(ap) - other.distance * math.cos(aq)
        local dz = pu.distance * math.sin(ap) - other.distance * math.sin(aq)
        return math.sqrt(dx * dx + dz * dz)
    end
    local settled = {}
    for _, pu in ipairs(out) do
        if not pu.extra then settled[#settled + 1] = pu end
    end
    for _, pu in ipairs(out) do
        if pu.extra then
            local limit = pu.distance + 1000
            local tooClose = true
            while tooClose and pu.distance < limit do
                tooClose = false
                for _, other in ipairs(settled) do
                    if gapTo(pu, other) < want then tooClose = true break end
                end
                if tooClose then pu.distance = pu.distance + 1 end
            end
            settled[#settled + 1] = pu
        end
    end
    return out
end

--- How far ahead of the aircraft the site centre goes: at least 100 m, and far enough that every unit stays
-- `clearance` metres (template, default 50) away from the aircraft.
-- @param template table      built template
-- @param sets     table|nil  as for layout
-- @return number metres
function CTLDCrateAssemblyManager.centreDistance(template, sets)
    local far = 0
    for _, u in ipairs(CTLDCrateAssemblyManager.layout(template, sets)) do
        if u.distance > far then far = u.distance end
    end
    return math.max(100, far + (template.clearance or 50))
end

--- Compute a site from a template, its centre and its main defence axis.
-- Each unit is stored as angle, distance and heading relative to the main defence axis (the polar convention of
-- scene steps): angle 0 is straight along the axis, 90 to its right.
-- @param template table      built template
-- @param centre   vec3       site centre
-- @param axis     number     main defence axis, map-frame heading in radians
-- @param sets     table|nil  DCSTypename -> number of complete crate sets (over-crating)
-- @return positions[], types[], headings[] (radians, 0 <= h < 2*pi)
function CTLDCrateAssemblyManager:computeSite(template, centre, axis, sets)
    local positions, types, headings = {}, {}, {}
    for _, u in ipairs(CTLDCrateAssemblyManager.layout(template, sets)) do
        local x, z, hdgDeg = ctld.utils.getRelativeCoords(
            centre.x, centre.z, axis, 0, u.angle, u.distance, u.heading, 0)
        table.insert(positions, { x = x, y = land.getHeight({ x = x, y = z }), z = z })
        table.insert(types,     u.type)
        table.insert(headings,  math.rad(hdgDeg % 360))
    end
    return positions, types, headings
end

--- Spawn a multi-unit ground group via dynAdd.
-- @param positions array   vec3 per unit
-- @param types     array   DCS type name per unit
-- @param headings  array   radians per unit
-- @param countryId number  DCS country ID (from Unit:getCountry())
-- @return DCS Group or nil
function CTLDCrateAssemblyManager:_spawnGroup(positions, types, headings, countryId)
    if #positions == 0 then return nil end

    -- A rearm or a repair spawns the new group while the old one still stands (ADR 0028), and two systems
    -- of the same type can be spawned in the same second: the group name and its unit names carry a uid of
    -- their own, since DCS replaces a group spawned under an existing name (#325).
    local groupUid  = ctld.utils.getNextUniqId()
    local baseName  = types[1] .. "_CTLD_AA_" .. groupUid
    local groupData = {
        visible  = false,
        hidden   = false,
        category = Group.Category.GROUND,
        country  = countryId,
        name     = baseName,
        task     = {},
        units    = {},
    }

    for i, pos in ipairs(positions) do
        local hdg = headings[i] or 0
        groupData.units[i] = {
            type           = types[i],
            name           = string.format("CTLD_AA_%s_%d_%d", types[i]:gsub("[%s/\\]", "_"), i, groupUid),
            x              = pos.x,
            y              = pos.z,   -- dynAdd convention: y == world Z
            heading        = hdg,
            skill          = "High",
            playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive(),
        }
    end

    local result = ctld.utils.dynAdd("CTLDCrateAssemblyManager:_spawnGroup", groupData)
    if not result then return nil end
    return Group.getByName(result.name)
end

-- ============================================================
-- CTLD_troop.lua
-- CTLDTroopGroup entity + CTLDTroopManager singleton
--
-- Dependencies: CTLDConfig (ctld.gs), CTLDUtils, CTLDObjectRegistry, CTLDZoneManager
-- DCS API: coalition.addGroup, Group, Unit, land, trigger.action, missionCommands
--
-- TroopGroup lifecycle states:
--   TRZ_LOADED     : troops onboard a transport (loaded from a TroopZone)
--   DEPLOYED       : troops on the ground as a live DCS group
--   FIELD_LOADED   : troops onboard a transport (recovered from field)
--   DEPLOYED_EXZ   : silent drop into EXZ_ — DCS group never spawned, flag counter only
--   RETURNED_TO_TRZ: troops returned to TroopZone — instance discarded
-- ============================================================

---@diagnostic disable
ctld = ctld or {}

-- ============================================================
-- CTLDTroopGroup  (entity)
-- ============================================================

CTLDTroopGroup = class()

CTLDTroopGroup.STATE = {
    TRZ_LOADED     = "TRZ_LOADED",
    DEPLOYED       = "deployed",
    FIELD_LOADED   = "FIELD_LOADED",
    DEPLOYED_EXZ   = "DEPLOYED_EXZ",
    RETURNED_TO_TRZ = "RETURNED_TO_TRZ",
}

-- Cosmetic mortar-servant units are spawned by CTLDObjectRegistry.spawnObject as
-- "SVNT-<uid>" (namePrefix "SVNT" + a numeric suffix — see _registerOneTemplate below).
-- They never count as a real troop for capacity, weight, or logical-count purposes.
-- Single predicate shared by every alive/logical-count filter in this file.
local function _isServantUnitName(name)
    return name:match("^SVNT") ~= nil
end

--- Constructor.
-- @param data table:
--   templateKey   (string|nil)  CTLDObjectRegistry key (nil for recovered groups)
--   templateName   (string)      display name
--   unitTotal      (number)      total unit count (alive at construction time)
--   weight         (number)      total cargo weight (kg)
--   coalitionId    (number)      coalition.side.*
--   countryId      (number)      DCS country id
--   state          (string|nil)  CTLDTroopGroup.STATE.* — defaults to TRZ_LOADED
--   _aliveUnits    (table|nil)   map[unitName] = dcsUnit (references, not indices)
--   _jtacUnits     (table|nil)   map[unitName] = true (subset of _aliveUnits flagged JTAC)
--   skill          (string|nil)  the skill an extracted group had in the field; nil = the current troop skill
function CTLDTroopGroup:init(data)
    self.templateKey  = data.templateKey
    self.templateName = data.templateName
    self.unitTotal    = data.unitTotal
    self.weight       = data.weight
    self.coalitionId  = data.coalitionId
    self.countryId    = data.countryId
    self.state       = data.state or CTLDTroopGroup.STATE.TRZ_LOADED
    self.dcsGroup    = nil
    self.loadTime    = timer.getAbsTime()
    self._aliveUnits    = data._aliveUnits    or {}  -- map[unitName] = dcsUnit (DCS Unit reference)
    self._jtacUnits     = data._jtacUnits     or {}  -- map[unitName] = true
    self.dropOrder      = data.dropOrder              -- FEAT-TROOP-DROP-ORDER: the template's, kept aboard
    self.skill          = data.skill                  -- FEAT-TROOP-SKILL: kept by an extracted group
end

--- Transition to DEPLOYED: record the spawned DCS group.
-- @param dcsGroup Group|nil  spawned DCS group (nil for objective-zone silent drops)
function CTLDTroopGroup:deploy(dcsGroup)
    self.state    = CTLDTroopGroup.STATE.DEPLOYED
    self.dcsGroup = dcsGroup
end

--- Returns true if troops are onboard the transport (TRZ_LOADED or FIELD_LOADED).
function CTLDTroopGroup:isInTransit()
    return self.state == CTLDTroopGroup.STATE.TRZ_LOADED
        or self.state == CTLDTroopGroup.STATE.FIELD_LOADED
end

--- Returns the count of alive JTAC units in this group.
function CTLDTroopGroup:getJtacCount()
    local n = 0
    for _ in pairs(self._jtacUnits) do n = n + 1 end
    return n
end

--- Returns true if this group has at least one alive JTAC unit.
function CTLDTroopGroup:hasAliveJtac()
    return self:getJtacCount() > 0
end

--- Syncs _aliveUnits / _jtacUnits from the current DCS group.
-- Fully rebuilds both maps from actual DCS unit names.
-- JTAC units are identified by the "JTAC" name prefix (set by _registerOneTemplate).
-- This prefix is exclusive to jtac-role units — all other roles use INF/MG/AT/AA/MORTAR.
-- @param dcsGroup Group|nil  the DCS group (nil to clear refs)
function CTLDTroopGroup:_syncFromDCSGroup(dcsGroup)
    self._aliveUnits = {}
    self._jtacUnits  = {}  -- full reset: rebuild from real DCS unit names
    if not dcsGroup or not dcsGroup:isExist() then
        self.unitTotal = 0
        return
    end
    local units = dcsGroup:getUnits() or {}
    for _, unit in ipairs(units) do
        if unit:isExist() then
            local name = unit:getName()
            if not _isServantUnitName(name) then
                self._aliveUnits[name] = unit
                if name:match("^JTAC") then
                    self._jtacUnits[name] = true
                end
            end
        end
    end
    self.unitTotal = 0
    for _ in pairs(self._aliveUnits) do self.unitTotal = self.unitTotal + 1 end
end

--- Removes a dead unit from _aliveUnits and _jtacUnits.
-- Called by CTLDTroopManager:onUnitDead() on S_EVENT_DEAD.
-- @param unitName string
function CTLDTroopGroup:_removeDeadUnit(unitName)
    self._aliveUnits[unitName] = nil
    self._jtacUnits[unitName]  = nil
    self.unitTotal = 0
    for _ in pairs(self._aliveUnits) do self.unitTotal = self.unitTotal + 1 end
end

--- Transition to DEPLOYED: record the spawned DCS group and sync unit refs.
-- @param dcsGroup Group|nil  spawned DCS group (nil for DEPLOYED_EXZ silent drops)
function CTLDTroopGroup:disembark(dcsGroup)
    self.state    = CTLDTroopGroup.STATE.DEPLOYED
    self.dcsGroup = dcsGroup
    if dcsGroup then
        self:_syncFromDCSGroup(dcsGroup)
    end
end

--- Alias for backward compatibility during transition.
CTLDTroopGroup.deploy = CTLDTroopGroup.disembark

--- Transition to TRZ_LOADED: troops loaded from TroopZone (new load).
-- @param template table  loadableGroup template (used to init _aliveUnits from composition)
function CTLDTroopGroup:setTRZLoaded(template)
    self.state    = CTLDTroopGroup.STATE.TRZ_LOADED
    self.dcsGroup = nil
    self:_initFromTemplate(template)
end

--- Build _aliveUnits / _jtacUnits from a template at load time (before DCS group exists).
-- @param template table  loadableGroup template
function CTLDTroopGroup:_initFromTemplate(template)
    self._aliveUnits = {}
    self._jtacUnits  = {}
    local idx = 0
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        local n = template[role] or 0
        for i = 1, n do
            idx = idx + 1
            local unitName = string.format("%s_u%d", template.name or "Troop", idx)
            self._aliveUnits[unitName] = idx  -- placeholder: slot number, not a DCS Unit ref yet
            if role == "jtac" then
                self._jtacUnits[unitName] = true
            end
        end
    end
end

-- ============================================================
-- CTLDTroopManager  (singleton)
-- ============================================================

CTLDTroopManager = class()

CTLDTroopManager._instance = nil

-- ============================================================
-- Unit types per role per coalition
-- ============================================================

-- Default DCS typeNames per role, indexed by coalition (1=RED, 2=BLUE).
-- MMs can override per-template via tmpl.componentTypes = { roleName = {[1]=tn,[2]=tn} }.
-- Custom role names (e.g. civ1, civ2) are also supported via componentTypes.
CTLDTroopManager._ROLE_TYPENAMES = {
    inf    = { [1] = "Infantry AK",        [2] = "Soldier M4 GRG"    },
    mg     = { [1] = "Paratrooper AKS-74", [2] = "Soldier M249"      },
    at     = { [1] = "Paratrooper RPG-16", [2] = "Paratrooper RPG-16"},
    aa     = { [1] = "SA-18 Igla manpad",  [2] = "Soldier stinger"   },
    mortar = { [1] = "2B11 mortar",        [2] = "2B11 mortar"       },
    jtac   = { [1] = "Infantry AK",        [2] = "Soldier M4 GRG"    },  -- same model, name prefix = "JTAC"
    civ    = { [1] = "Civilian",           [2] = "Civilian"           },  -- generic civilian (no weapon weight)
}

-- Equipment-only weight (kg) per role, used as additive on top of base+kit.
-- Fallback defaults — overridden at init() time from ctld.gs() config keys.
CTLDTroopManager._ROLE_EQUIP_WEIGHTS = {
    inf    = 5,    -- RIFLE_WEIGHT
    mg     = 10,   -- MG_WEIGHT
    at     = 7.6,  -- RPG_WEIGHT
    aa     = 18,   -- MANPAD_WEIGHT
    mortar = 26,   -- MORTAR_WEIGHT
    jtac   = 20,   -- JTAC_WEIGHT + RIFLE_WEIGHT
    civ    = 2,    -- CIV_WEIGHT (light personal items)
}

-- Processing order for standard roles. Custom roles declared in componentTypes are
-- appended dynamically per template in _registerOneTemplate.
CTLDTroopManager._ROLE_ORDER = { "aa", "inf", "mg", "at", "mortar", "jtac", "civ" }

-- ============================================================
-- Singleton
-- ============================================================

function CTLDTroopManager.getInstance()
    if CTLDTroopManager._instance == nil then
        CTLDTroopManager._instance = setmetatable({}, CTLDTroopManager)
        CTLDTroopManager._instance:init()
    end
    return CTLDTroopManager._instance
end

-- ============================================================
-- Init
-- ============================================================

function CTLDTroopManager:init()
    self._inTransit        = {}              -- [unitName] = { CTLDTroopGroup, ... } (always a list)
    self._droppedGroups    = { [1]={}, [2]={} }  -- [coalition] = { groupName, ... }
    self._droppedTemplates = {}              -- [groupName] = templateKey (for re-deploy after extract)
    self._parachuteEffect  = CTLDNullParachuteEffect:new()
    self._marches          = {}              -- [groupName] = a march with immobile units (ADR 0031)
    self._marchIgnoreDeath = {}              -- [unitName] = time until which a reported death is CTLD's own
    self._troopSkillNow    = nil             -- the level set by setTroopSkill; nil = troopSkill
    self._groupSkills      = {}              -- [groupName] = the skill the troop group was given when it appeared
    self._templates        = {}              -- mutable runtime list (standard + custom)
    self:_registerTemplates()
    self:_loadUserConfig()
    self:_initWeightConfig()
    self._templateCount = #self._templates
    -- Every second: remember where the loaded aircraft are, deal with those that are gone (#390).
    ctld.scheduler.schedule(function(_, t)
        local inst = CTLDTroopManager._instance
        if inst then
            local ok, err = pcall(inst.cleanupDeadTransports, inst)
            if not ok then ctld.utils.log("WARN", "CTLDTroopManager: abandoned-cargo check failed: %s", tostring(err)) end
        end
        return t + 1
    end, nil, timer.getTime() + 1)
    CTLDPlayerManager.getInstance():registerMenuSection({
        key    = "troops",
        manager = self,
        method  = "buildMenuSection",
        order   = 20,
    })
    ctld.utils.log("INFO", "CTLDTroopManager initialized — %d templates registered",
        self._templateCount)
    return self
end

--- Replace the parachute visual effect handler.
-- @param effect CTLDParachuteEffect
function CTLDTroopManager:setParachuteEffect(effect)
    self._parachuteEffect = effect
end

-- ============================================================
-- Template registration → CTLDObjectRegistry entries
-- ============================================================

local function _sanitizeKey(name)
    return (name:gsub("[^%w]", "_"))
end

-- The name prefix of a troop group, landed or parachuted (issue #363): "TroopGrp_<sanitised template name>".
local function _troopGroupPrefix(templateName)
    return "TroopGrp_" .. _sanitizeKey(templateName)
end

-- Populates self._templates from config and registers each standard template.
-- Mutates source objects (adds _dbKey, total, hasJtac, custom, disabled) — consistent with legacy.
function CTLDTroopManager:_registerTemplates()
    local cfgTemplates = ctld.gs("loadableGroups") or {}
    for _, tmpl in ipairs(cfgTemplates) do
        tmpl.custom   = false
        tmpl.disabled = false
        table.insert(self._templates, tmpl)
        self:_registerOneTemplate(tmpl)
    end
end

-- Computes total/hasJtac, assigns _dbKey, and inserts a GROUND descriptor into CTLDObjectRegistry.
-- Safe to call at init or at runtime (createLoadableGroup).
-- Supports tmpl.componentTypes = { roleName = {[1]=typeName,[2]=typeName} } to override
-- DCS typeNames per role. Custom role names not in _ROLE_ORDER (e.g. civ1, civ2) are also
-- supported: their quantities come from tmpl[roleName] and their typeNames from componentTypes.
function CTLDTroopManager:_registerOneTemplate(tmpl)
    local ct = type(tmpl.componentTypes) == "table" and tmpl.componentTypes or nil

    -- Build set of standard roles for fast lookup
    local standardRoles = {}
    for _, r in ipairs(CTLDTroopManager._ROLE_ORDER) do standardRoles[r] = true end

    -- Collect custom roles: declared in componentTypes but not in _ROLE_ORDER
    local customRoles = {}
    if ct then
        for role, _ in pairs(ct) do
            if not standardRoles[role] then
                customRoles[#customRoles + 1] = role
            end
        end
        table.sort(customRoles)  -- deterministic order
    end

    local total   = 0
    local hasJtac = false
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        local n = tmpl[role] or 0
        total   = total + n
        if role == "jtac" and n > 0 then hasJtac = true end
    end
    for _, role in ipairs(customRoles) do
        total = total + (tmpl[role] or 0)
    end
    tmpl.total   = total
    tmpl.hasJtac = hasJtac

    -- Resolve typeName for a role/coalition, with componentTypes override and mod fallback.
    local function resolveTypeName(role, componentTypes)
        return function(cid)
            -- componentTypes override (per-template)
            local desired = componentTypes and componentTypes[role]
                and componentTypes[role][cid]
            if desired then
                -- Custom componentType used as-is. Validity is checked at dev time (the asset-check
                -- companion / design-time gate), not by a runtime probe (ADR 0007).
                return desired
            end
            -- Standard table fallback
            local roleTypes = CTLDTroopManager._ROLE_TYPENAMES[role]
            if roleTypes then
                return roleTypes[cid] or roleTypes[2]
            end
            -- Last-resort: standard soldier for unknown custom roles with no componentTypes entry
            return CTLDTroopManager._ROLE_TYPENAMES["inf"][cid]
                or CTLDTroopManager._ROLE_TYPENAMES["inf"][2]
        end
    end

    -- Build the units array (no dx/dz: circle formation computes them at spawn time)
    -- Each mortar system spawns an additional servant soldier (crew member).
    -- The servant does not count toward tmpl.total or weight.
    local units = {}

    -- Standard roles (with special behaviors for mortar/jtac)
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        local n      = tmpl[role] or 0
        local isJtac = (role == "jtac")
        for _ = 1, n do
            table.insert(units, {
                namePrefix = isJtac and "JTAC" or string.upper(role),
                unitType   = resolveTypeName(role, ct),
            })
            if role == "mortar" then
                -- svntOf = true: spawnObject anchors this unit 1 m from the preceding mortar
                -- instead of placing it in the circle; it does not count toward the circle spread.
                table.insert(units, {
                    namePrefix = "SVNT",
                    svntOf     = true,
                    unitType   = resolveTypeName("inf", nil),
                })
            end
        end
    end

    -- Custom roles (no special spawn behavior)
    for _, role in ipairs(customRoles) do
        local n = tmpl[role] or 0
        for _ = 1, n do
            table.insert(units, {
                namePrefix = string.upper(role),
                unitType   = resolveTypeName(role, ct),
            })
        end
    end

    local key   = "troop_" .. _sanitizeKey(tmpl.name)
    tmpl._dbKey = key

    CTLDObjectRegistry._db[key] = {
        groupType  = "GROUND",
        namePrefix = _troopGroupPrefix(tmpl.name),
        task       = "Ground Nothing",
        category   = Unit.Category.GROUND_UNIT,
        formation  = { type = "circle" },
        units      = units,
    }

    ctld.utils.log("INFO", "_registerOneTemplate: '%s' → key='%s' (%d units)",
        tmpl.name, key, total)
end

-- Applies ctld_config_user.customLoadableGroups and ctld_config_user.disableLoadableGroups.
-- Reads weight config keys and caches runtime values on the instance.
-- Called once at init() after config is loaded.
function CTLDTroopManager:_initWeightConfig()
    self._soldierWeight = ctld.gs("SOLDIER_WEIGHT")
    self._kitWeight     = ctld.gs("KIT_WEIGHT")
    self._roleEquipWeights = {
        inf    = ctld.gs("RIFLE_WEIGHT"),
        mg     = ctld.gs("MG_WEIGHT"),
        at     = ctld.gs("RPG_WEIGHT"),
        aa     = ctld.gs("MANPAD_WEIGHT"),
        mortar = ctld.gs("MORTAR_WEIGHT"),
        jtac   = (ctld.gs("JTAC_WEIGHT")) + (ctld.gs("RIFLE_WEIGHT")),
        civ    = ctld.gs("CIV_WEIGHT"),
    }
end

-- Computes total weight (kg) for a troop group template.
-- Each soldier's base weight is randomised in [SOLDIER_WEIGHT×0.9, SOLDIER_WEIGHT×1.2].
-- KIT_WEIGHT and role-specific equipment are then added.
-- @param template  table  group template with role count fields (inf, mg, at, aa, mortar, jtac)
-- @return number  total weight in kg
function CTLDTroopManager:_weightForGroup(template)
    local sw    = self._soldierWeight   or 80
    local kit   = self._kitWeight       or 20
    local equip = self._roleEquipWeights or CTLDTroopManager._ROLE_EQUIP_WEIGHTS
    local civW  = ctld.gs("CIV_WEIGHT")
    local total = 0

    local function addRoleWeight(role, n)
        local w = equip[role]
        if not w then
            -- Custom role: civ* → CIV_WEIGHT, others → RIFLE_WEIGHT
            w = (role:sub(1, 3) == "civ") and civW or (equip.inf or 5)
        end
        for _ = 1, n do
            local base = sw * (0.9 + math.random() * 0.3)
            total = total + base + kit + w
        end
    end

    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        addRoleWeight(role, template[role] or 0)
    end

    -- Custom roles from componentTypes
    local ct = template.componentTypes
    if type(ct) == "table" then
        local standardRoles = {}
        for _, r in ipairs(CTLDTroopManager._ROLE_ORDER) do standardRoles[r] = true end
        for role, _ in pairs(ct) do
            if not standardRoles[role] then
                addRoleWeight(role, template[role] or 0)
            end
        end
    end

    return total
end

function CTLDTroopManager:_loadUserConfig()
    local cfg = (type(ctld_config_user) == "table") and ctld_config_user or {}

    local customs = cfg.customLoadableGroups
    if type(customs) == "table" then
        for _, entry in ipairs(customs) do
            local ok, err = self:createLoadableGroup(entry)
            if not ok then
                ctld.utils.log("WARN", "_loadUserConfig: skipped custom group — %s", err)
            end
        end
    end

    local disables = cfg.disableLoadableGroups
    if type(disables) == "table" then
        for _, name in ipairs(disables) do
            local ok, err = self:disableLoadableGroup(name)
            if not ok then
                ctld.utils.log("WARN", "_loadUserConfig: could not disable '%s' — %s", name, err)
            end
        end
    end
end

-- ============================================================
-- Public API — LoadableGroup management
-- ============================================================

-- Returns the template entry with this name, or nil.
function CTLDTroopManager:_findTemplate(name)
    for _, tmpl in ipairs(self._templates) do
        if tmpl.name == name then return tmpl end
    end
    return nil
end

-- Creates and registers a custom loadable group template.
-- @param config table  { name, composition={inf,mg,at,aa,mortar,jtac}, side }
-- @return boolean, string|nil
--- The soldiers of a composition: the standard roles and those `componentTypes` declares.
-- @return table role -> count, number total
function CTLDTroopManager:_rolesOfComposition(composition, componentTypes)
    local roles, total = {}, 0
    local function take(role)
        if not roles[role] then
            roles[role] = composition[role] or 0
            total = total + roles[role]
        end
    end
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do take(role) end
    for role in pairs(componentTypes or {}) do take(role) end
    return roles, total
end

function CTLDTroopManager:createLoadableGroup(config)
    if type(config) ~= "table" then
        return false, "config must be a table"
    end
    if not config.name or config.name == "" then
        return false, "name is required"
    end
    if type(config.composition) ~= "table" then
        return false, "composition is required"
    end

    local roles, total = self:_rolesOfComposition(config.composition, config.componentTypes)
    if total == 0 then
        return false, "composition must have at least 1 soldier"
    end

    if self:_findTemplate(config.name) then
        ctld.utils.log("WARN", "createLoadableGroup: '%s' already exists, skipping", config.name)
        return false, "template name already exists"
    end

    local tmpl = {
        name     = config.name,
        componentTypes = config.componentTypes,
        side     = config.side,
        custom   = true,
        dropOrder = config.dropOrder,   -- FEAT-TROOP-DROP-ORDER
        disabled = false,
    }
    for role, n in pairs(roles) do tmpl[role] = n end
    table.insert(self._templates, tmpl)
    self:_registerOneTemplate(tmpl)

    ctld.utils.log("INFO", "createLoadableGroup: '%s' (%d soldiers, side=%s)",
        tmpl.name, tmpl.total, tostring(tmpl.side or "both"))
    return true
end

-- Removes a template (standard or custom).
-- @param name string
-- @return boolean, string|nil
function CTLDTroopManager:removeLoadableGroup(name)
    for i, tmpl in ipairs(self._templates) do
        if tmpl.name == name then
            CTLDObjectRegistry._db[tmpl._dbKey] = nil
            table.remove(self._templates, i)
            ctld.utils.log("INFO", "removeLoadableGroup: '%s' removed", name)
            return true
        end
    end
    return false, "template not found: " .. tostring(name)
end

-- Edits a custom template's composition and/or side restriction.
-- Standard templates cannot be edited (use createLoadableGroup instead).
-- @param name   string
-- @param config table  { composition={...}, side }
-- @return boolean, string|nil
function CTLDTroopManager:editLoadableGroup(name, config)
    local tmpl = self:_findTemplate(name)
    if not tmpl then
        return false, "template not found: " .. tostring(name)
    end
    if not tmpl.custom then
        return false, "cannot edit standard template '" .. name .. "' — create a custom one instead"
    end
    if type(config) ~= "table" then
        return false, "config must be a table"
    end

    if type(config.composition) == "table" then
        local types = config.componentTypes or tmpl.componentTypes
        local roles, total = self:_rolesOfComposition(config.composition, types)
        if total == 0 then
            return false, "composition must have at least 1 soldier"
        end
        for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do tmpl[role] = nil end
        for role in pairs(tmpl.componentTypes or {}) do tmpl[role] = nil end
        for role, n in pairs(roles) do tmpl[role] = n end
        tmpl.componentTypes = types
    end

    if config.side ~= nil then
        tmpl.side = config.side
    end

    -- Re-register to update ObjectRegistry and recompute total/hasJtac
    self:_registerOneTemplate(tmpl)

    ctld.utils.log("INFO", "editLoadableGroup: '%s' updated (%d soldiers, side=%s)",
        tmpl.name, tmpl.total, tostring(tmpl.side or "both"))
    return true
end

-- Hides a template from the F10 menu without removing it.
-- @param name string
-- @return boolean, string|nil
function CTLDTroopManager:disableLoadableGroup(name)
    local tmpl = self:_findTemplate(name)
    if not tmpl then return false, "template not found: " .. tostring(name) end
    tmpl.disabled = true
    ctld.utils.log("INFO", "disableLoadableGroup: '%s' hidden from menu", name)
    return true
end

-- Restores a previously disabled template in the F10 menu.
-- @param name string
-- @return boolean, string|nil
function CTLDTroopManager:enableLoadableGroup(name)
    local tmpl = self:_findTemplate(name)
    if not tmpl then return false, "template not found: " .. tostring(name) end
    tmpl.disabled = false
    ctld.utils.log("INFO", "enableLoadableGroup: '%s' restored to menu", name)
    return true
end

-- ============================================================
-- Public API — cargo queries
-- ============================================================

-- Returns the list of CTLDTroopGroup in transit for unitName, or nil.
function CTLDTroopManager:getInTransit(unitName)
    local list = self._inTransit[unitName]
    return (list and #list > 0) and list or nil
end

-- Returns true if unitName has at least one troop group onboard.
function CTLDTroopManager:hasTroops(unitName)
    local list = self._inTransit[unitName]
    return list ~= nil and #list > 0
end

-- Returns total troop cargo weight (kg) across all groups for unitName, or 0.
function CTLDTroopManager:getWeight(unitName)
    local list = self._inTransit[unitName]
    if not list then return 0 end
    local total = 0
    for _, grp in ipairs(list) do total = total + grp.weight end
    return total
end

--- Updates DCS internal cargo weight for this transport.
--- Delegates to ctld.utils.updateTransportWeight to aggregate all cargo sources
--- (troops + crates + vehicles) into a single setUnitInternalCargo call.
function CTLDTroopManager:_updateWeight(unitName)
    ctld.utils.updateTransportWeight(unitName)
end

-- ============================================================
-- Gesture events (OnTroopsLoaded / Unloaded / Extracted / Returned)
-- ============================================================

--- Announces a troop gesture that really happened (issue #308). Same shape as the vehicle events: the
-- group, the carrier, the player, a timestamp, and what the gesture adds (zone, method, destination).
-- `player` is the slot unit name of a player transport, nil for an AI transport.
-- @param eventName string
-- @param unit      DCS Unit  the transport
-- @param group     CTLDTroopGroup
-- @param extra     table|nil  fields added to the payload
function CTLDTroopManager:_publishGesture(eventName, unit, group, extra)
    local unitName = unit:getName()
    local pObj     = CTLDPlayerManager.getInstance():getPlayer(unitName)
    local payload  = {
        troops          = group,
        carrierUnitName = unitName,
        player          = pObj and pObj.unitName or nil,
        timestamp       = timer.getAbsTime(),
    }
    for k, v in pairs(extra or {}) do payload[k] = v end
    EventDispatcher.getInstance():publish(eventName, payload)
end

-- ============================================================
-- Behaviour of a dropped group (issue #309, ADR 0029)
-- ============================================================

--- The DCS skill levels a troop unit can be given (FEAT-TROOP-SKILL). Random lets DCS draw a level per unit.
local _TROOP_SKILLS = { Average = true, Good = true, High = true, Excellent = true, Random = true }

--- The skill CTLD gives the troop groups that appear now: the level set by setTroopSkill, else troopSkill, or
-- Excellent when troopSkill is not a DCS level.
-- @return string
function CTLDTroopManager:_troopSkill()
    if self._troopSkillNow then return self._troopSkillNow end
    local skill = ctld.gs("troopSkill")
    if _TROOP_SKILLS[skill] then return skill end
    return "Excellent"
end

--- Changes the skill of the troop groups that appear after the call (FEAT-TROOP-SKILL). The groups already in the field
-- keep theirs, also when they are extracted and dropped again. Lasts until the mission restarts; one level for both
-- coalitions.
-- @param skill string  "Average", "Good", "High", "Excellent" or "Random" (DCS draws a level for each soldier)
-- @return boolean  true when accepted; false (and nothing changed) for an unknown value
function CTLDTroopManager:setTroopSkill(skill)
    if not _TROOP_SKILLS[skill] then
        ctld.utils.log("WARN", "setTroopSkill: unknown skill '%s' refused (Average, Good, High, Excellent or Random)",
            tostring(skill))
        return false
    end
    self._troopSkillNow = skill
    ctld.utils.log("INFO", "setTroopSkill: troop groups that appear from now on get the skill '%s'", skill)
    return true
end

--- The nearest enemy ground group's leader within `searchDistance` of `point`, as CTLD v1 found it
-- (ctld.findNearestEnemy): the first alive unit of each enemy ground group, no line of sight required.
-- @param point          vec3
-- @param coalitionId    number  coalition of the dropped group
-- @param searchDistance number  metres; 0 or nil looks for nobody
-- @return vec3|nil
function CTLDTroopManager:_nearestEnemyPoint(point, coalitionId, searchDistance)
    if not (searchDistance and searchDistance > 0) then return nil end
    local enemySide = (coalitionId == coalition.side.BLUE) and coalition.side.RED or coalition.side.BLUE
    local best, bestDist = nil, searchDistance
    for _, group in ipairs(coalition.getGroups(enemySide, Group.Category.GROUND) or {}) do
        local units = group:getUnits()
        if units and #units > 0 then
            local leader
            for _, u in ipairs(units) do
                if u:getLife() > 0 then leader = u; break end
            end
            if leader then
                local p    = leader:getPoint()
                local dist = ctld.utils.getDistance("CTLDTroopManager:_nearestEnemyPoint", point, p)
                if dist < bestDist then best, bestDist = p, dist end
            end
        end
    end
    return best
end

--- A dropped group acts on its own, as in CTLD v1: it goes for the nearest enemy within `searchDistance`, and with
-- none in range walks to a random point within `maximumMoveDistance` of where it was dropped. Both distances at 0
-- (or no enemy and no move distance) give no order: the group stays where it was dropped. The caller has already
-- left the groups a waypoint zone orders.
-- @param grpName      string  the DCS group's name
-- @param dropPt       vec3    where it was dropped
-- @param coalitionId  number
-- @param searchDistance number|nil  metres (nil: maximumSearchDistance; a scripted spawn passes its own)
-- @return boolean  true when an order was scheduled
function CTLDTroopManager:_orderDroppedGroup(grpName, dropPt, coalitionId, searchDistance)
    local dest = self:_nearestEnemyPoint(dropPt, coalitionId, searchDistance or ctld.gs("maximumSearchDistance"))
    if not dest then
        local moveDist = math.floor(tonumber(ctld.gs("maximumMoveDistance")) or 0)
        if moveDist <= 0 then return false end
        dest = {
            x = dropPt.x + math.random(0, moveDist) - math.random(0, moveDist),
            z = dropPt.z + math.random(0, moveDist) - math.random(0, moveDist),
        }
        dest.y = land.getHeight({ x = dest.x, y = dest.z })
    end

    return self:_scheduleRoute(grpName, dropPt, dest)
end

--- Orders a group to go from `fromPt` to `destPt` (two waypoints, off road, as v1's ctld.orderGroupToMoveToPoint).
-- @return boolean  true when the order was scheduled
function CTLDTroopManager:_scheduleRoute(grpName, fromPt, destPt)
    local wpFrom = ctld.utils.buildWP("_scheduleRoute", fromPt, 'Off Road', 50)
    local wpDest = ctld.utils.buildWP("_scheduleRoute", destPt, 'Off Road', 50)
    if not (wpFrom and wpDest) then return false end

    -- Delay 2 s: the DCS group controller may be empty immediately after the spawn.
    ctld.scheduler.schedule(function(arg)
        CTLDTroopManager.getInstance():_giveRoute(arg.grpName, arg.fromPt, arg.destPt)
    end, { grpName = grpName, fromPt = fromPt, destPt = destPt }, timer.getTime() + 2)
    return true
end

--- Every route CTLD gives a dropped group goes through here (ADR 0031): the march sets off with its immobile units
-- carried or under a stand-in, then the group gets its two-point route (off road), alarm state auto, fire at will.
-- @return boolean  true when the route was given
function CTLDTroopManager:_giveRoute(grpName, fromPt, destPt)
    local grp = Group.getByName(grpName)
    if not grp or not grp:isExist() then return false end
    local wpFrom = ctld.utils.buildWP("_giveRoute", fromPt, 'Off Road', 50)
    local wpDest = ctld.utils.buildWP("_giveRoute", destPt, 'Off Road', 50)
    if not (wpFrom and wpDest) then return false end
    grp = self:_startMarch(grpName, grp, destPt) or grp
    local ctrl = grp:getController()
    ctrl:setOption(AI.Option.Ground.id.ALARM_STATE, AI.Option.Ground.val.ALARM_STATE.AUTO)
    ctrl:setOption(AI.Option.Ground.id.ROE,         AI.Option.Ground.val.ROE.OPEN_FIRE)
    ctrl:setTask({ id = 'Mission', params = { route = { points = { wpFrom, wpDest } } } })
    return true
end

-- FEAT-TROOP-DROP-ORDER: what a template's dropped group does on its own. The names of the template task this
-- replaces (`specificParams.task`, never exposed) are aliases; its line-of-sight search is not kept.
CTLDTroopManager.DROP_ORDERS = { zoneThenEnemyThenWander = true, zoneOnly = true, enemyOnly = true }
local _DROP_ORDER_ALIASES   = { gotoNearestWPZ = "zoneOnly", AttackNearestEnemyOnLos = "enemyOnly" }
local _DEFAULT_DROP_ORDER   = "zoneThenEnemyThenWander"

--- The drop order of a troop template, resolved once per template: its `dropOrder`, else the old
-- `specificParams.task`, aliases mapped; absent or unknown gives the default (an unknown value warns once).
-- @param tmpl table|nil  the troop template
-- @return string
function CTLDTroopManager:_dropOrderOf(tmpl)
    if not tmpl then return _DEFAULT_DROP_ORDER end
    if tmpl._dropOrder then return tmpl._dropOrder end
    local raw = tmpl.dropOrder
    if raw == nil and type(tmpl.specificParams) == "table" then raw = tmpl.specificParams.task end
    local order = _DROP_ORDER_ALIASES[raw] or raw
    if order ~= nil and not CTLDTroopManager.DROP_ORDERS[order] then
        ctld.utils.log("WARN", "troop template '%s': unknown dropOrder '%s' (zoneThenEnemyThenWander, zoneOnly or "
            .. "enemyOnly), zoneThenEnemyThenWander applies", tostring(tmpl.name), tostring(raw))
        order = nil
    end
    tmpl._dropOrder = order or _DEFAULT_DROP_ORDER
    return tmpl._dropOrder
end

--- The whole routing of a dropped group, by its drop order. The default, `zoneThenEnemyThenWander`: the waypoint
-- zone it was dropped in (it marches to the zone's centre), else the nearest enemy, else a random walk (ADR 0029).
-- `zoneOnly`: the nearest waypoint zone of its side, wherever it was dropped. `enemyOnly`: the nearest enemy within
-- the search distance. With nothing that fits, the group stays where it was dropped. Every drop path goes through
-- here (ground unload, fast-rope, both troop parachutes, AI transports, vehicle unload, scripted spawns).
-- @param grpName        string
-- @param pt             vec3    where it was dropped
-- @param coalitionId    number
-- @param dropOrder      string|nil  the troop template's drop order (nil for a vehicle: the default)
-- @param searchDistance number|nil  enemy search distance (nil: maximumSearchDistance)
function CTLDTroopManager:_orderDropped(grpName, pt, coalitionId, dropOrder, searchDistance)
    local zm = CTLDZoneManager.getInstance()
    if dropOrder == "zoneOnly" then
        local zone = zm:getNearestWaypointZone(pt, coalitionId)
        if zone and self:_scheduleRoute(grpName, pt, zone:getCenter()) then
            ctld.utils.log("INFO", "dropped group '%s' (zoneOnly) ordered to waypoint zone '%s'", grpName,
                tostring(zone.zoneName))
        end
        return
    end
    if dropOrder == "enemyOnly" then
        local dest = self:_nearestEnemyPoint(pt, coalitionId, searchDistance or ctld.gs("maximumSearchDistance"))
        if dest then self:_scheduleRoute(grpName, pt, dest) end
        return
    end
    local wpzZone = zm:getWaypointZoneAt(pt, coalitionId)
    if wpzZone then
        if self:_scheduleRoute(grpName, pt, wpzZone:getCenter()) then
            ctld.utils.log("INFO", "dropped group '%s' ordered to march to the centre of waypoint zone '%s'", grpName,
                tostring(wpzZone.zoneName))
        end
        return
    end
    self:_orderDroppedGroup(grpName, pt, coalitionId, searchDistance)
end

-- ============================================================
-- The march of a group with immobile units (ADR 0031)
-- ============================================================

-- Unit types that do not follow a route in DCS: the 2B11 has a maximum speed of 0; the DCS JTAC type did not follow a
-- route in the ParaSim tests although its maximum speed is a rifleman's. Their maximum speed alone does not find them.
local _IMMOBILE_TYPES = { ["2B11 mortar"] = true, ["JTAC"] = true }
local _MARCH_CHECK_S, _MARCH_ARRIVED_M, _MARCH_MOVED_M, _MARCH_STOPPED_S = 5, 50, 5, 60

local function _flatDistance(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

--- A death DCS reports for a unit CTLD itself removes or replaces in the next seconds is not a casualty.
function CTLDTroopManager:_ignoreDeathOf(unitName)
    self._marchIgnoreDeath[unitName] = timer.getTime() + 5
end

--- How many mortars a marching group carries (they count as troops: ADR 0031).
function CTLDTroopManager:_carriedCount(groupName)
    local march = self._marches[groupName]
    return march and #march.carried or 0
end

--- The group's live units, in order, with their name, type and position.
local function _liveUnits(grp)
    local ok, units = pcall(function() return grp:getUnits() end)
    local out = {}
    if not ok or type(units) ~= "table" then return out end
    for _, u in ipairs(units) do
        if u and u:isExist() then
            local okPos, pos = pcall(function() return u:getPosition() end)
            local heading = (okPos and pos and pos.x) and math.atan2(pos.x.z, pos.x.x) or 0
            out[#out + 1] = { unit = u, name = u:getName(), type = u:getTypeName(), point = u:getPoint(),
                              heading = heading }
        end
    end
    return out
end

--- Sets a group off on a march: an immobile unit followed by its servant is carried (recorded, removed from the field);
-- one with no servant walks under its coalition's rifleman, the group being recreated with that stand-in under the same
-- unit name. Returns the group to route (recreated or not), or nil when the group has no immobile unit.
function CTLDTroopManager:_startMarch(name, grp, destPt)
    local march = self._marches[name]
    if march then                                  -- a new route for a group already marching: same carried units
        march.dest, march.ref, march.refTime = destPt, nil, nil
        return nil
    end
    local live = _liveUnits(grp)
    local carried, standIns, count = {}, {}, 0
    for i, e in ipairs(live) do
        if _IMMOBILE_TYPES[e.type] then
            local nextUnit = live[i + 1]
            if nextUnit and _isServantUnitName(nextUnit.name) then
                carried[#carried + 1] = { name = e.name, type = e.type, servant = nextUnit.name }
            else
                standIns[e.name] = e.type
                count = count + 1
            end
        end
    end
    if #carried == 0 and count == 0 then return nil end

    march = { dest = destPt, carried = carried, standIns = standIns, coalition = grp:getCoalition(),
              countryId = live[1].unit:getCountry() }
    self._marches[name] = march
    for _, c in ipairs(carried) do
        self:_ignoreDeathOf(c.name)
        local u = Unit.getByName(c.name)
        if u then u:destroy() end
    end
    if count > 0 and not self:_rebuildMarchGroup(name, march, false) then
        ctld.utils.log("WARN", "march: '%s' could not take its stand-in unit(s): it will not follow its route", name)
    else
        ctld.utils.log("INFO", "march: '%s' sets off with %d carried and %d stand-in unit(s)", name, #carried, count)
    end
    ctld.scheduler.schedule(function(gn, t) return CTLDTroopManager.getInstance():_watchMarch(gn, t) end,
        name, timer.getTime() + _MARCH_CHECK_S)
    return Group.getByName(name)
end

--- Recreates a marching group under its name, every unit where it stands. At departure (final = false) an immobile unit
-- with no servant becomes its coalition's rifleman under the same unit name; at the end of the march (final = true) it
-- gets its own type back and each carried mortar comes back 1 m from its servant, or from the first surviving unit.
-- The deaths DCS reports for the replaced units are CTLD's own.
function CTLDTroopManager:_rebuildMarchGroup(name, march, final)
    local grp  = Group.getByName(name)
    local live = grp and _liveUnits(grp) or {}
    if #live == 0 then return nil end
    local standInType = (CTLDTroopManager._ROLE_TYPENAMES.inf or {})[march.coalition] or "Soldier M4 GRG"
    -- Each unit keeps its heading. The mission API cannot read a unit's skill: the recreated units get the one CTLD
    -- recorded for the group when it appeared (FEAT-TROOP-SKILL).
    local skill = self._groupSkills[name] or self:_troopSkill()
    local defs, at = {}, {}
    local function add(unitName, typeName, p, heading)
        defs[#defs + 1] = { name = unitName, type = typeName, x = p.x, y = p.z, heading = heading or 0, skill = skill,
                            playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive() }
    end
    -- A carried mortar destroyed in this same instant may still be listed by DCS: it is never put back by a departure
    -- rebuild (seen in game, FEAT-IMMOBILE-TYPES-MARCH ticket 04); a final rebuild puts it back beside its servant below.
    local carriedNames = {}
    for _, c in ipairs(march.carried) do carriedNames[c.name] = true end
    local kept = {}
    for _, e in ipairs(live) do
        if not carriedNames[e.name] then kept[#kept + 1] = e end
    end
    live = kept
    if #live == 0 then return nil end
    for _, e in ipairs(live) do at[e.name] = e.point end
    for _, e in ipairs(live) do
        if final then
            for _, c in ipairs(march.carried) do
                if c.servant == e.name then add(c.name, c.type, { x = e.point.x + 1, z = e.point.z }, e.heading) end
            end
        end
        local typeName = e.type
        if march.standIns[e.name] then typeName = final and march.standIns[e.name] or standInType end
        add(e.name, typeName, e.point, e.heading)
        self:_ignoreDeathOf(e.name)
    end
    if final then                                  -- a mortar whose servant fell comes back beside a survivor
        for _, c in ipairs(march.carried) do
            if not at[c.servant] then
                add(c.name, c.type, { x = live[1].point.x + 1, z = live[1].point.z }, live[1].heading)
            end
        end
    end
    -- addGroup refuses by raising or by returning nothing.
    local ok, res = ctld.utils.spawnAs("GROUND", march.countryId, { name = name, task = "Ground Nothing", units = defs })
    if not (ok and res) then
        for _, e in ipairs(live) do self._marchIgnoreDeath[e.name] = nil end   -- nobody was replaced
        ctld.utils.log("DEBUG", "march: '%s' not recreated: %s", name, tostring(res))
        return nil
    end
    -- The laser spots of the replaced DCS objects outlive them: a JTAC lasing stops now, once its unit is really
    -- replaced, and finds it again, by name, at its next turn.
    local jm = CTLDJTACManager.getInstance()
    for _, e in ipairs(live) do
        local jtac = jm:getJTACByName(e.name)
        if jtac and jtac.currentTarget then jm:_stopLaseAndPublish(jtac, CTLDJTAC.STOP_REASON.UNIT_REPLACED) end
    end
    return Group.getByName(name)
end

--- Every few seconds while a group marches: arrived (a unit near the destination) or stopped (no unit has moved for a
-- while: a fight, a JTAC lasing, an obstacle) ends the march where the group stands, with no new route.
function CTLDTroopManager:_watchMarch(name, t)
    local march = self._marches[name]
    if not march then return nil end
    local grp  = Group.getByName(name)
    local live = grp and _liveUnits(grp) or {}
    if #live == 0 then
        self._marches[name] = nil
        ctld.utils.log("INFO", "march: '%s' ended with no unit left", name)
        return nil
    end
    local now, arrived, moved = timer.getTime(), false, false
    local positions = {}
    for _, e in ipairs(live) do
        positions[e.name] = e.point
        if _flatDistance(e.point, march.dest) <= _MARCH_ARRIVED_M then arrived = true end
        local before = march.ref and march.ref[e.name]
        if before and _flatDistance(e.point, before) > _MARCH_MOVED_M then moved = true end
    end
    if not march.ref or moved then march.ref, march.refTime = positions, now end
    local stopped = now - march.refTime >= _MARCH_STOPPED_S
    if not (arrived or stopped) then return t + _MARCH_CHECK_S end

    self._marches[name] = nil
    if not self:_rebuildMarchGroup(name, march, true) then
        self._marches[name] = march                       -- what it carries is not lost: try again
        if not march.warned then
            march.warned = true
            ctld.utils.log("WARN", "march: '%s' could not be rebuilt with its immobile units, trying again", name)
        end
        return t + _MARCH_CHECK_S
    end
    ctld.utils.log("INFO", "march: '%s' %s, rebuilt with its immobile units", name, arrived and "arrived" or "stopped")
    return nil
end

-- ============================================================
-- loadFromZone
-- ============================================================

-- Loads a troop template onto unit from the TRZ pickup zone the unit is currently in.
-- @param unit      DCS Unit object
-- @param zone      CtldZone (zoneType == "pickup")
-- @param template  entry from ctld.gs("loadableGroups") (must have _dbKey, total, hasJtac set)
-- @return bool
function CTLDTroopManager:embarkFromTroopZone(unit, zone, template)
    local unitName  = unit:getName()
    local coalition = unit:getCoalition()
    local typeName  = unit:getTypeName()

    -- Zone coalition check
    if zone.coalition ~= 0 and zone.coalition ~= coalition then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("This pickup zone is not available to your coalition."), 10)
        return false
    end

    -- Position check: unit must be inside the zone
    if not zone:isInZone(unit:getPoint()) then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("You must land inside the pickup zone to load troops."), 10)
        return false
    end

    -- Zone active check
    if not zone.active then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("This pickup zone is not active."), 10)
        return false
    end

    -- Zone stock check (TRZ native: pickCurrentStock; 0=unlimited if pickMaxStock==0)
    if zone:hasPickup() and zone.pickMaxStock ~= 0 and zone.pickCurrentStock < CTLDTroopZone.stockCost(zone, template.total) then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("This pickup zone is empty."), 10)
        return false
    end

    -- Compute weight from role counts (needed for capacity check)
    local weight = self:_weightForGroup(template)

    -- Capacity check: always cumulative via _canEmbark (multiple groups allowed up to transport limit).
    do
        local ok, reason = self:_canEmbark(typeName, unitName, template.total, weight)
        if not ok then
            trigger.action.outTextForGroup(ctld.utils.getGroupId(unit), reason, 10)
            return false
        end
    end

    -- Global infantry limit check per coalition
    local limits = ctld.gs("nbLimitSpawnedTroops") or { 0, 0 }
    if limits[1] ~= 0 or limits[2] ~= 0 then
        local inGame = self:_countDroppedTroops(coalition) + self:_countTroopsAboard(coalition)
        if inGame + template.total > (limits[coalition] or 0) then
            trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
                ctld.tr("Infantry coalition limit reached, cannot load more troops."), 10)
            return false
        end
    end

    -- Build _aliveUnits / _jtacUnits from template role composition
    local _aliveUnits = {}
    local _jtacUnits  = {}
    local idx = 0
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        local n = template[role] or 0
        for i = 1, n do
            idx = idx + 1
            local slotName = string.format("%s_u%d", template.name, idx)
            _aliveUnits[slotName] = idx  -- placeholder: slot ref until DCS spawn
            if role == "jtac" then
                _jtacUnits[slotName] = true
            end
        end
    end

    -- Store transit group entity (append to list)
    local troopGroup = CTLDTroopGroup:new({
        templateKey    = template._dbKey,
        templateName   = template.name,
        unitTotal      = template.total,
        weight         = weight,
        coalitionId    = coalition,
        countryId      = unit:getCountry(),
        state          = CTLDTroopGroup.STATE.TRZ_LOADED,
        _aliveUnits    = _aliveUnits,
        _jtacUnits     = _jtacUnits,
        dropOrder      = self:_dropOrderOf(template),
    })
    troopGroup.dcsGroup = nil
    self:_board(unit, troopGroup)

    -- Consume pickup stock (TRZ native API; no-op for unlimited zones)
    zone:consumeStock(CTLDTroopZone.stockCost(zone, template.total))

    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
        ctld.tr("Loaded: %1 (%2 troops).", template.name, template.total), 10)

    ctld.utils.log("INFO", "embarkFromTroopZone: '%s' loaded '%s' (%d units, %.0f kg)",
        unitName, template.name, template.total, weight)

    local _wok, _werr = pcall(self._updateWeight, self, unitName)
    if not _wok then ctld.utils.log("WARN", "CTLDTroopManager: _updateWeight failed for '%s': %s", unitName, tostring(_werr)) end

    local _pObj = CTLDPlayerManager.getInstance():getPlayer(unitName)
    if _pObj then self:refreshMenuSection(_pObj) end

    self:_publishGesture("OnTroopsLoaded", unit, troopGroup, { zone = zone.zoneName })

    return true
end

-- ============================================================
-- disembark (fast-rope or combat drop)
-- ============================================================

-- Deploys troops from unit into combat (fast-rope if conditions met, else ground drop).
-- If inside a TRZ with objectiveFlag: troops are counted only (flag increment), no DCS group spawned.
-- @param unit  DCS Unit object
-- @return bool
function CTLDTroopManager:disembark(unit)
    local unitName = unit:getName()
    local list     = self._inTransit[unitName]
    local group    = list and list[1]

    if not group then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("No troops onboard."), 10)
        return false
    end

    local canFastRope = self:_safeToFastRope(unit)
    local onGround    = not self:_isInAir(unit)

    if not canFastRope and not onGround then
        local maxH   = ctld.gs("fastRopeMaximumHeight")
        local pt2    = unit:getPoint()
        local altAGL = pt2.y - land.getHeight({ x = pt2.x, y = pt2.z })
        local vel2   = unit:getVelocity()
        local speed2 = math.sqrt(vel2.x^2 + vel2.y^2 + vel2.z^2)
        local gid    = ctld.utils.getGroupId(unit)
        if altAGL > maxH + 3.0 then
            trigger.action.outTextForGroup(gid,
                ctld.tr("Too high to fast-rope! Descend below %1 ft.",
                    math.floor(maxH * 3.2808399)), 10)
        end
        if speed2 >= 2.2 then
            trigger.action.outTextForGroup(gid,
                ctld.tr("Too fast to fast-rope! Slow down and hover."), 10)
        end
        return false
    end

    local pt  = unit:getPoint()
    local hdg = ctld.utils.getHeadingInRadians("TroopManager.deploy", unit, true)

    -- TRZ objective check: if zone has objectiveFlag, count troops silently (no DCS group spawn)
    local exzZone = CTLDZoneManager.getInstance():isUnitInZone(unitName, "extract")
    if exzZone then
        if exzZone.objectiveFlag then
            local current = trigger.misc.getUserFlag(exzZone.objectiveFlag) or 0
            trigger.action.setUserFlag(exzZone.objectiveFlag, current + group.unitTotal)
        end
        group:deploy(nil)
        ctld.utils.log("INFO", "deploy: %d troops sent to objective TRZ '%s' (flag %s)",
            group.unitTotal, exzZone.zoneName, tostring(exzZone.objectiveFlag))
    else
        -- Place group center at (safeR + spreadR) from the aircraft in a random direction.
        -- This guarantees the closest unit in the circle stays at least safeR (≥10m)
        -- from the transport, and successive disembark calls do not spawn on top of each other.
        local safeR     = ctld.utils.getSecureDistanceFromUnit(unitName) or 10
        local spreadR   = ctld.gs("spawnDistanceInCircle")
        local randAngle = math.random() * 2 * math.pi
        local centerDist = safeR + spreadR
        local spawnX    = pt.x + math.sin(randAngle) * centerDist
        local spawnZ    = pt.z + math.cos(randAngle) * centerDist

        if not self:_putOnGround(group, spawnX, spawnZ, hdg, pt) then
            trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
                ctld.tr("These troops cannot be disembarked."), 10)
            return false
        end
    end

    table.remove(list, 1)
    if #list == 0 then self._inTransit[unitName] = nil end
    local _wok, _werr = pcall(self._updateWeight, self, unitName)
    if not _wok then ctld.utils.log("WARN", "CTLDTroopManager: _updateWeight failed for '%s': %s", unitName, tostring(_werr)) end

    local _pObj = CTLDPlayerManager.getInstance():getPlayer(unitName)
    if _pObj then self:refreshMenuSection(_pObj) end

    -- The drop happened: announce it (one event per group, "Unload All" loops over this method).
    local byRope = canFastRope and self:_isInAir(unit)
    self:_publishGesture("OnTroopsUnloaded", unit, group, {
        method      = byRope and "fast_rope" or "ground",
        destination = exzZone and { type = "extraction_zone", troopZone = exzZone.zoneName }
                              or  { type = "combat", troopZone = nil },
    })

    -- Confirm message
    local dest = exzZone and ctld.tr("into %1", exzZone.zoneName) or ctld.tr("into combat")
    local told = byRope and ctld.tr("fast-roped [%1] %2.", group.templateName, dest)
                         or ctld.tr("dropped [%1] %2.", group.templateName, dest)
    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit), told, 10)

    return true
end

--- Spawns the DCS group of a carried group around (spawnX, spawnZ), records it as dropped, then orders it.
-- @param orderFrom table|nil  point the drop order is given from; nil = the group stays where it is
-- @return boolean
function CTLDTroopManager:_putOnGround(group, spawnX, spawnZ, hdg, orderFrom)
    local spreadR = ctld.gs("spawnDistanceInCircle")
    local skill = group.skill or self:_troopSkill()   -- an extracted group keeps its own
    local dcsGroup = CTLDObjectRegistry.spawnObject(
        group.templateKey,
        group.coalitionId,
        group.countryId,
        spawnX, spawnZ, hdg,
        { circleRadius = spreadR, skill = skill }
    )

    if not dcsGroup then
        ctld.utils.log("ERROR", "deploy: spawnObject failed for key '%s'", group.templateKey)
        return false
    end

    group:deploy(dcsGroup)
    table.insert(self._droppedGroups[group.coalitionId], dcsGroup:getName())
    -- Store both key and display name to restore templateName correctly after field pickup (BUG-06)
    -- Store original weight and total for accurate weight estimation after unit losses (BUG-07)
    self._droppedTemplates[dcsGroup:getName()] = {
        key            = group.templateKey,
        name           = group.templateName,
        weight         = group.weight,
        total          = group.unitTotal,
        dropOrder      = group.dropOrder,
    }
    self._groupSkills[dcsGroup:getName()] = skill

    if group:hasAliveJtac() then
        local jm = CTLDJTACManager.getInstance()
        for jtacName, _ in pairs(group._jtacUnits) do
            -- JTACs are tracked at unit level (unitName) within a composite group.
            -- Use startLaseTroopUnit (Unit.getByName) — not startLase (Group.getByName).
            jm:startLaseTroopUnit(jtacName)
            ctld.utils.log("INFO", "deploy: startLaseTroopUnit('%s') for JTAC unit", jtacName)
        end
    end

    local grpName = dcsGroup:getName()

    -- The template's drop order: a waypoint zone, an enemy, a random walk (FEAT-TROOP-DROP-ORDER, ADR 0029).
    if orderFrom then self:_orderDropped(grpName, orderFrom, group.coalitionId, group.dropOrder) end
    return true
end

-- Deploys the group at 1-based index idx (multi-group: used by submenu items).
-- Falls back to disembark() if idx == 1 or nil.
-- @param unit DCS Unit, idx number
function CTLDTroopManager:disembarkIndex(unit, idx)
    idx = idx or 1
    if idx == 1 then return self:disembark(unit) end
    local unitName = unit:getName()
    local list     = self._inTransit[unitName]
    if not list or not list[idx] then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("No troops onboard."), 10)
        return false
    end
    -- Swap target to front and call disembark (reuses all checks there)
    list[1], list[idx] = list[idx], list[1]
    return self:disembark(unit)
end

-- Deploys all onboard groups in sequence (multi-group "Unload All").
-- @param unit DCS Unit
function CTLDTroopManager:disembarkAll(unit)
    if not self:hasTroops(unit:getName()) then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("No troops onboard."), 10)
        return false
    end
    while self:hasTroops(unit:getName()) do
        if not self:disembark(unit) then break end
    end
    return true
end

-- ============================================================
-- returnToBase (TRZ pickup zone: troops returned to zone stock)
-- ============================================================

-- Returns troops to the pickup zone the unit is currently in.
-- Increments zone.limit and updates the DCS flag.
-- @param unit  DCS Unit object
-- @param zone  CtldZone (zoneType == "pickup")
-- @return bool
function CTLDTroopManager:returnToTroopZone(unit, zone)
    local unitName  = unit:getName()
    local list      = self._inTransit[unitName]

    if not list or #list == 0 then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("No troops onboard."), 10)
        return false
    end

    local jm          = CTLDJTACManager.getInstance()
    local totalTroops = 0
    for _, group in ipairs(list) do
        -- Restore pickup stock (TRZ native API; no-op for unlimited zones)
        zone:restoreStock(CTLDTroopZone.stockCost(zone, group.unitTotal))
        totalTroops = totalTroops + group.unitTotal
        for jtacName, _ in pairs(group._jtacUnits or {}) do
            jm:deregisterJTAC(jtacName)
            ctld.utils.log("INFO", "returnToTroopZone: deregisterJTAC('%s')", jtacName)
        end
        ctld.utils.log("INFO", "returnToBase: '%s' returned [%s] to TRZ '%s'",
            unitName, group.templateName, zone.zoneName)
    end

    self._inTransit[unitName] = nil
    local _wok, _werr = pcall(self._updateWeight, self, unitName)
    if not _wok then ctld.utils.log("WARN", "CTLDTroopManager: _updateWeight failed for '%s': %s", unitName, tostring(_werr)) end

    local _pObj = CTLDPlayerManager.getInstance():getPlayer(unitName)
    if _pObj then self:refreshMenuSection(_pObj) end

    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
        ctld.tr("Troops returned to base."), 10)

    -- One event per group handed back.
    for _, group in ipairs(list) do
        self:_publishGesture("OnTroopsReturned", unit, group, { zone = zone.zoneName })
    end
    return true
end

--- Records a live group, so that it can be put on the ground again as it is: a group CTLD did not build from a
--- template (Mission Editor group, third-party spawn), or one that lost soldiers since it was put down. A march is
--- undone: a carried mortar comes back before its servant, a stand-in as the type it replaced.
--- Each call registers its own descriptor.
--- @param dcsGroup     DCS Group, still alive
--- @param groupName    string
--- @param templateName string|nil  the template the group was built from
--- @return string  CTLDObjectRegistry key
function CTLDTroopManager:_registerLiveGroup(dcsGroup, groupName, templateName)
    local march = (self._marches or {})[groupName] or {}
    local standIns, carried = march.standIns or {}, march.carried or {}
    local units, added = {}, {}

    local function add(name, unitType)
        local role = name:match("^([%u%d_]+)%-") or (name:match("^JTAC") and "JTAC")
            or (_isServantUnitName(name) and "SVNT") or "INF"
        units[#units + 1] = { namePrefix = role, svntOf = role == "SVNT" or nil, unitType = unitType }
    end

    local function addCarried(servant)
        for i, c in ipairs(carried) do
            if not added[i] and (not servant or c.servant == servant) then
                added[i] = true
                add(c.name, c.type)
            end
        end
    end

    for _, u in ipairs(dcsGroup:getUnits()) do
        if u and u:isExist() then
            local name = u:getName()
            addCarried(name)
            add(name, standIns[name] or u:getTypeName())
        end
    end
    addCarried() -- its servant died on the way

    local key = "troop_live_" .. _sanitizeKey(groupName) .. "_" .. ctld.utils.getNextUniqId()
    CTLDObjectRegistry._db[key] = {
        groupType  = "GROUND",
        namePrefix = _troopGroupPrefix(templateName or groupName),
        task       = "Ground Nothing",
        category   = Unit.Category.GROUND_UNIT,
        formation  = { type = "circle" },
        units      = units,
    }
    return key
end

-- ============================================================
-- embarkFromField
-- ============================================================

-- Extracts the nearest friendly dropped troop group (unit must be on the ground).
-- JTAC units are deregistered BEFORE group destruction to avoid spurious killJTAC
-- from the S_EVENT_DEAD that DCS fires on group:destroy().
-- @param unit  DCS Unit object
-- @return bool
function CTLDTroopManager:embarkFromField(unit, wanted)
    local unitName  = unit:getName()
    local coalition = unit:getCoalition()
    local typeName  = unit:getTypeName()

    if self:_isInAir(unit) then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("You must land to extract troops."), 10)
        return false
    end

    local nearest = wanted or self:_findNearestDropped(unit, coalition)
    if not nearest then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
            ctld.tr("No extractable troops nearby!"), 10)
        return false
    end

    local groupSize = #nearest.group:getUnits()
    local country  = nearest.group:getUnit(1):getCountry()
    local stored   = self._droppedTemplates[nearest.groupName] or {}
    local skill    = self._groupSkills[nearest.groupName]

    -- Logical troop count: live survivors, excluding mortar servants (SVNT_*) so they never
    -- inflate the capacity check (Bug 2) — and so combat losses are reflected on re-embark
    -- (FIX-FIELD-EXTRACT-CASUALTIES), matching the legacy monolith's live-count behavior.
    local logicalCount = self:_countLogicalUnits(nearest.group)

    -- Weight: proportional to surviving logical units using original avg weight (BUG-07)
    local avgWeight = (stored.weight and stored.total and stored.total > 0)
                      and (stored.weight / stored.total) or ctld.gs("fieldExtractTroopWeight")
    local weight    = math.floor(avgWeight * logicalCount)

    -- Capacity check: always use _canEmbark (cumulative); multi-group flag controls UI only.
    local ok, reason = self:_canEmbark(typeName, unitName, logicalCount, weight)
    if not ok then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit), reason, 10)
        return false
    end

    -- Sync _aliveUnits / _jtacUnits from current DCS group before destroy.
    -- JTAC units identified by "JTAC" prefix — exclusive to jtac-role units (BUG-03 / BUG-05).
    local _aliveUnits = {}
    local _jtacUnits  = {}
    local dcsUnits = nearest.group:getUnits()
    for i = 1, #dcsUnits do
        local dcsUnit = dcsUnits[i]
        if dcsUnit and dcsUnit:isExist() then
            local name = dcsUnit:getName()
            _aliveUnits[name] = dcsUnit
            if name:match("^JTAC") then
                _jtacUnits[name] = true
            end
        end
    end

    -- Deregister JTACs BEFORE group:destroy() to avoid spurious killJTAC from S_EVENT_DEAD
    local jm = CTLDJTACManager.getInstance()
    for jtacName, _ in pairs(_jtacUnits) do
        jm:deregisterJTAC(jtacName)
        ctld.utils.log("INFO", "embarkFromField: deregisterJTAC('%s') called before group destroy", jtacName)
    end

    -- The template only stands for the group while nobody is missing: after losses the survivors are recorded.
    local templateKey = stored.key
    if not templateKey or (stored.total and logicalCount < stored.total) then
        templateKey = self:_registerLiveGroup(nearest.group, nearest.groupName, stored.name)
    end

    local extractedGroup = CTLDTroopGroup:new({
        templateKey    = templateKey,
        templateName   = stored.name or nearest.groupName,  -- restore original template name (BUG-06)
        unitTotal      = logicalCount,   -- logical count (no mortar servants) for capacity/stock
        weight         = weight,
        coalitionId    = coalition,
        countryId      = country,
        state          = CTLDTroopGroup.STATE.FIELD_LOADED,
        _aliveUnits    = _aliveUnits,
        _jtacUnits     = _jtacUnits,
        dropOrder      = stored.dropOrder,
        skill          = skill,
    })
    self:_board(unit, extractedGroup)

    self:_removeFromDropped(coalition, nearest.groupName)
    self._marches[nearest.groupName] = nil   -- its carried mortar went aboard with it (counted above)
    nearest.group:destroy()

    local _wok, _werr = pcall(self._updateWeight, self, unitName)
    if not _wok then ctld.utils.log("WARN", "CTLDTroopManager: _updateWeight failed for '%s': %s", unitName, tostring(_werr)) end

    local _pObj = CTLDPlayerManager.getInstance():getPlayer(unitName)
    if _pObj then self:refreshMenuSection(_pObj) end

    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
        ctld.tr("Extracted [%1] (%2 troops).", nearest.groupName, logicalCount), 10)

    ctld.utils.log("INFO", "extract: '%s' extracted group '%s' (%d logical troops, %d DCS units)",
        unitName, nearest.groupName, logicalCount, groupSize)

    self:_publishGesture("OnTroopsExtracted", unit, extractedGroup)
    return true
end

-- ============================================================
-- Polling / cleanup (called by CTLDCore)
-- ============================================================

-- Removes dead/empty groups from _droppedGroups.
function CTLDTroopManager:cleanupDeadGroups()
    for coa = 1, 2 do
        local alive = {}
        for _, name in ipairs(self._droppedGroups[coa]) do
            local g = Group.getByName(name)
            if g and g:isExist() and #g:getUnits() > 0 then
                table.insert(alive, name)
            else
                -- Also purge from _droppedTemplates to avoid stale entries (BUG-08)
                self._droppedTemplates[name] = nil
                self._groupSkills[name] = nil
            end
        end
        self._droppedGroups[coa] = alive
    end
end

-- Removes entries for destroyed transports from _inTransit.
-- JTAC lifecycle: multi-JTAC per group (JTAC units identified by name prefix "JTAC")
-- JTAC managers keep one entry per JTAC unit, not per group.
-- When the last JTAC of a group dies, the whole group is considered "non-JTAC".

--- Finds a CTLDTroopGroup that has a live unit matching `unitName`.
-- Used by `onUnitDead` to locate the owning group after a unit is destroyed.
-- @param unitName string  DCS unit name
-- @return CTLDTroopGroup|nil
function CTLDTroopManager:_findGroupByAliveUnit(unitName)
    for _, list in pairs(self._inTransit) do
        for _, grp in ipairs(list) do
            if grp._aliveUnits and grp._aliveUnits[unitName] then
                return grp
            end
        end
    end
    for coa = 1, 2 do
        for _, gname in ipairs(self._droppedGroups[coa]) do
            local g = Group.getByName(gname)
            if g and g:isExist() then
                local units = g:getUnits()
                for i = 1, #units do
                    if units[i]:isExist() and units[i]:getName() == unitName then
                        local stored  = self._droppedTemplates[gname] or {}
                        local aliveUnits = {}
                        local jtacUnits = {}
                        for j = 1, #units do
                            local u = units[j]
                            if u:isExist() then
                                local uname = u:getName()
                                aliveUnits[uname] = u
                                if uname:match("^JTAC") then
                                    jtacUnits[uname] = true
                                end
                            end
                        end
                        local grp = CTLDTroopGroup:new({
                            templateKey  = stored.key,
                            templateName = stored.name or gname,
                            unitTotal = 0,
                            weight = 0,
                            coalitionId = coa,
                            countryId = g:getUnit(1):getCountry(),
                            state = CTLDTroopGroup.STATE.DEPLOYED,
                            _aliveUnits = aliveUnits,
                            _jtacUnits = jtacUnits,
                        })
                        grp.dcsGroup = g
                        return grp
                    end
                end
            end
        end
    end
    return nil
end

--- Called from CTLDDCSEventBridge on S_EVENT_DEAD.
-- Removes the dead unit from _aliveUnits and _jtacUnits of the owning group.
-- Deregisters the JTAC from CTLDJTACManager if the dead unit was a JTAC.
-- If the death leaves a deployed group with zero real troops but some DCS units still standing
-- (a mortar servant orphaned by its operator's death), the residual group is despawned and
-- purged (FIX-FIELD-EXTRACT-CASUALTIES).
-- NOTE: wasJtac is captured BEFORE _removeDeadUnit clears _jtacUnits[unitName].
-- @param event table  DCS S_EVENT_DEAD event (event.initiator = the dead Unit)
function CTLDTroopManager:onUnitDead(event)
    local initiator = event and event.initiator
    if not initiator then
        ctld.utils.log("DEBUG", "onUnitDead: event has no initiator — skipping")
        return
    end
    local ok, unitName = pcall(function() return initiator:getName() end)
    if not ok or not unitName then
        ctld.utils.log("DEBUG", "onUnitDead: initiator:getName() failed (%s) — skipping",
            tostring(unitName))
        return
    end

    -- A unit CTLD itself removed or replaced for a march (ADR 0031) is not a casualty.
    local until_ = self._marchIgnoreDeath[unitName]
    if until_ then
        self._marchIgnoreDeath[unitName] = nil
        if timer.getTime() <= until_ then
            ctld.utils.log("DEBUG", "onUnitDead: '%s' removed or replaced by its march — not a casualty", unitName)
            return
        end
    end

    -- An infantry JTAC's death is told from the JTAC registry: DCS no longer lists a dead unit in its group, so the
    -- search below misses the soldier of a disembarked group.
    local jm = CTLDJTACManager._instance   -- not created here: this handler hears every death of the mission
    local jtac = jm and jm.jtacs[unitName]
    if jtac and jtac.unitName == unitName then
        jm:killJTAC(unitName)
        ctld.utils.log("INFO", "onUnitDead: JTAC unit '%s' killed", unitName)
    end

    local grp = self:_findGroupByAliveUnit(unitName)
    if not grp then
        ctld.utils.log("DEBUG", "onUnitDead: no group found for unit '%s' — skipping", unitName)
        return
    end
    -- Capture JTAC status before _removeDeadUnit erases the entry
    local wasJtac = grp._jtacUnits ~= nil and grp._jtacUnits[unitName] ~= nil
    grp:_removeDeadUnit(unitName)
    ctld.utils.log("INFO", "onUnitDead: '%s' removed from group (aliveUnits=%d, jtacUnits=%d)",
        unitName, grp:getAliveCount(), grp:getJtacCount())
    if wasJtac then
        CTLDJTACManager.getInstance():deregisterJTAC(unitName)
        ctld.utils.log("INFO", "onUnitDead: JTAC unit '%s' deregistered", unitName)
    end

    -- Orphaned servant cleanup: deployed group, zero real troops left, servant(s) still standing.
    -- A carried mortar is still a troop (ADR 0031): its servant is not orphaned.
    if grp.dcsGroup and grp.state == CTLDTroopGroup.STATE.DEPLOYED
        and grp:getLogicalCount() + self:_carriedCount(grp.dcsGroup:getName()) == 0 and grp:getAliveCount() > 0 then
        local groupName = grp.dcsGroup:getName()
        grp.dcsGroup:destroy()
        self:_removeFromDropped(grp.coalitionId, groupName)
        ctld.utils.log("INFO",
            "onUnitDead: despawned orphaned servant-only residue for group '%s'", groupName)
    end
end

--- Returns the count of alive units (helper for onUnitDead logging).
-- @return number
function CTLDTroopGroup:getAliveCount()
    local n = 0
    for _ in pairs(self._aliveUnits) do n = n + 1 end
    return n
end

--- Returns the count of alive units that count as real troops (see _isServantUnitName).
-- Mirrors CTLDTroopManager:_countLogicalUnits, but reads the in-memory _aliveUnits
-- snapshot instead of re-querying the DCS group.
-- @return number
function CTLDTroopGroup:getLogicalCount()
    local n = 0
    for name in pairs(self._aliveUnits) do
        if not _isServantUnitName(name) then n = n + 1 end
    end
    return n
end

function CTLDTroopManager:cleanupDeadTransports()
    local names = {}
    for unitName in pairs(self._inTransit) do names[#names + 1] = unitName end
    table.sort(names)
    for _, unitName in ipairs(names) do
        local staying, gone = {}, {}
        for _, grp in ipairs(self._inTransit[unitName]) do
            local carrier = grp.carrier or Unit.getByName(unitName)
            if ctld.carrier.isGone(carrier, grp.carrierSnapshot) then
                gone[#gone + 1] = grp
            else
                self:_watchCarrier(grp, carrier)
                staying[#staying + 1] = grp
            end
        end
        if #gone > 0 then
            self._inTransit[unitName] = #staying > 0 and staying or nil
            for _, grp in ipairs(gone) do self:_abandonGroup(unitName, grp) end
            -- The slot may already be taken again: its menu was built before these troops left it.
            local playerObj = CTLDPlayerManager.getInstance():getPlayer(unitName)
            if playerObj then self:refreshMenuSection(playerObj) end
        end
    end
end

--- Records a group as aboard `unit`, with what is needed to deal with it if that aircraft is abandoned.
function CTLDTroopManager:_board(unit, group)
    local unitName = unit:getName()
    if not self._inTransit[unitName] then self._inTransit[unitName] = {} end
    table.insert(self._inTransit[unitName], group)
    group.carrier, group.carrierSnapshot = unit, nil
    self:_watchCarrier(group, unit)
end

--- Remembers where the aircraft of a group is: nothing can be read once it is gone (#390).
function CTLDTroopManager:_watchCarrier(group, carrier)
    local snapshot = ctld.carrier.snapshot(carrier)
    if not snapshot then return end
    local ok, zone = pcall(function()
        return CTLDZoneManager.getInstance():isUnitInZone(snapshot.name, "extract")
    end)
    snapshot.extractZone = ok and zone or nil
    group.carrier, group.carrierSnapshot = carrier, snapshot
end

--- A group whose aircraft is gone: lost with its JTACs, or disembarked where the aircraft was (#390).
function CTLDTroopManager:_abandonGroup(unitName, group)
    local snap = group.carrierSnapshot
    group.carrier, group.carrierSnapshot = nil, nil
    local kept = false
    if ctld.carrier.keeps(snap) then
        local zone = snap.extractZone
        if zone then
            if zone.objectiveFlag then
                local current = trigger.misc.getUserFlag(zone.objectiveFlag) or 0
                trigger.action.setUserFlag(zone.objectiveFlag, current + group.unitTotal)
            end
            group:deploy(nil)
            kept = true
        else
            local spread = ctld.gs("spawnDistanceInCircle")
            -- No closer than a normal disembark: the whole circle clear of the aircraft.
            local clearance = math.max(0, (snap.safe or 10) - snap.distance) + spread
            local pos = ctld.carrier.positions(snap, { 2 * spread }, clearance)[1]
            -- No order: they wait where they are put, to be picked up again.
            kept = self:_putOnGround(group, pos.x, pos.z, snap.heading)
        end
        if kept then
            self:_publishGesture("OnTroopsUnloaded", { getName = function() return unitName end }, group, {
                method      = "abandoned",
                destination = zone and { type = "extraction_zone", troopZone = zone.zoneName }
                                   or  { type = "combat", troopZone = nil },
            })
        end
    end
    if not kept then
        for jtacName in pairs(group._jtacUnits or {}) do
            CTLDJTACManager.getInstance():deregisterJTAC(jtacName)
        end
    end
    ctld.utils.log("INFO", "CTLDTroopManager: abandoned aircraft %s - troops [%s] %s", unitName,
        tostring(group.templateName), kept and "left where it was" or "destroyed")
end

--- Called from CTLDDCSEventBridge on S_EVENT_DEAD (transport aircraft).
-- Triggers immediate cleanup of any orphaned transit entries for the dead unit.
-- @param event DCS event object
function CTLDTroopManager:onTransportDead(event)
    local u = event and event.initiator
    if not u then return end
    local ok, alive = pcall(u.isExist, u)
    if ok and alive then return end  -- unit still alive (group death event), skip
    self:cleanupDeadTransports()
end

-- ============================================================
-- Private helpers
-- ============================================================

-- Returns the maximum number of troops this aircraft type can carry.
function CTLDTroopManager:_transportLimit(typeName)
    local caps = (ctld.gs("capabilitiesByType") or {})[typeName]
    if caps and caps.maxTroopsOnboard then return caps.maxTroopsOnboard end
    return ctld.gs("numberOfTroops")
end

-- Returns the total number of troops currently onboard unitName (sum across all groups).
function CTLDTroopManager:_currentTroopCount(unitName)
    local list = self._inTransit[unitName]
    if not list then return 0 end
    local total = 0
    for _, grp in ipairs(list) do total = total + grp.unitTotal end
    return total
end

-- Returns true if newTotal troops (and optionally newWeight kg) can be added to unitName.
-- Checks per-aircraft troop count limit and optional maxTransportWeight.
-- @param typeName  string  aircraft type name
-- @param unitName  string  transport unit name
-- @param newTotal  number  troop count to add
-- @param newWeight number|nil  weight to add (kg); omit to skip weight check
-- @return bool, string|nil  (ok, errorMessage)
function CTLDTroopManager:_canEmbark(typeName, unitName, newTotal, newWeight)
    local limit   = self:_transportLimit(typeName)
    local current = self:_currentTroopCount(unitName)
    if current + newTotal > limit then
        return false, ctld.tr("Group too large for this aircraft (%1/%2 troops).", current, limit)
    end
    if newWeight and newWeight > 0 then
        local maxW = ctld.gs("maxTransportWeight")
        if maxW > 0 then
            local currentW = self:getWeight(unitName)
            if currentW + newWeight > maxW then
                return false, ctld.tr("Transport weight limit exceeded (%1 kg max).", maxW)
            end
        end
    end
    return true
end

-- Returns true if unit is airborne (delegates to ctld.utils.inAir for consistent
-- high-chassis detection across all aircraft types).
function CTLDTroopManager:_isInAir(unit)
    return ctld.utils.inAir(unit)
end

-- Returns true if fast-rope conditions are met.
function CTLDTroopManager:_safeToFastRope(unit)
    if not ctld.gs("enableFastRopeInsertion") then return false end
    local maxH   = (ctld.gs("fastRopeMaximumHeight")) + 3.0
    local pt     = unit:getPoint()
    local gndH   = land.getHeight({ x = pt.x, y = pt.z })  -- vec2: y = world-Z
    local altAGL = pt.y - gndH
    local vel    = unit:getVelocity()
    local speed  = math.sqrt(vel.x^2 + vel.y^2 + vel.z^2)
    return altAGL <= maxH and speed < 2.2
end

-- Returns total alive unit count for all dropped groups of given coalition.
function CTLDTroopManager:_countTroopsAboard(coalition)
    local count = 0
    for _, list in pairs(self._inTransit) do
        for _, group in ipairs(list) do
            if group.coalitionId == coalition then count = count + (group.unitTotal or 0) end
        end
    end
    return count
end

function CTLDTroopManager:_countDroppedTroops(coalition)
    local count = 0
    for _, name in ipairs(self._droppedGroups[coalition]) do
        local g = Group.getByName(name)
        if g and g:isExist() then
            count = count + #g:getUnits()
        end
    end
    return count
end

-- Returns the count of a live DCS group's units that count as real troops
-- (see _isServantUnitName). Mirrors CTLDTroopGroup:_syncFromDCSGroup's filter.
-- @param dcsGroup Group  live DCS group
-- @return number
function CTLDTroopManager:_countLogicalUnits(dcsGroup)
    local units = dcsGroup:getUnits() or {}
    local count = 0
    for i = 1, #units do
        local u = units[i]
        if u and u:isExist() and not _isServantUnitName(u:getName()) then
            count = count + 1
        end
    end
    -- A mortar its servant carries during a march still counts (ADR 0031).
    local okName, groupName = pcall(function() return dcsGroup:getName() end)
    if okName and groupName then count = count + self:_carriedCount(groupName) end
    return count
end

-- Returns { groupName, group, distM } for the nearest dropped group within maxExtractDistance, or
-- nil. Excludes a group with zero logical troops (e.g. only a mortar servant left standing).
function CTLDTroopManager:_findNearestDropped(unit, coalition)
    local pt      = unit:getPoint()
    local maxDist = ctld.gs("maxExtractDistance")
    local best, bestDist = nil, maxDist

    for _, name in ipairs(self._droppedGroups[coalition]) do
        local g = Group.getByName(name)
        if g and g:isExist() and #g:getUnits() > 0 and self:_countLogicalUnits(g) > 0 then
            local leader = g:getUnit(1)
            if leader then
                local gpt  = leader:getPoint()
                local dist = math.sqrt((pt.x - gpt.x)^2 + (pt.z - gpt.z)^2)
                if dist < bestDist then
                    bestDist = dist
                    best = { groupName = name, group = g, distM = dist }
                end
            end
        end
    end
    return best
end

-- Removes a group name from the coalition's dropped list.
function CTLDTroopManager:_removeFromDropped(coalition, groupName)
    local list = self._droppedGroups[coalition]
    for i, name in ipairs(list) do
        if name == groupName then
            table.remove(list, i)
            self._droppedTemplates[groupName] = nil
            self._groupSkills[groupName] = nil
            return
        end
    end
end

-- Returns a display name for the unit (player name or callsign).
function CTLDTroopManager:_callsign(unit)
    local player = unit:getPlayerName()
    return (player and player ~= "") and player or unit:getTypeName()
end

-- ============================================================
-- Menu action handlers
-- ============================================================

-- "Unload / Extract Troops" button:
--   On ground + nearest dropped group + no troops → embarkFromField
--   Has troops + in TRZ pickup-only               → returnToTroopZone
--   Has troops + in TRZ with objectiveFlag        → disembark (flag incremented)
--   Has troops + not in any TRZ                   → disembark to combat
function CTLDTroopManager:_menuUnloadOrExtract(unit)
    local unitName  = unit:getName()
    local coalition = unit:getCoalition()
    local zm        = CTLDZoneManager.getInstance()
    local inAir     = self:_isInAir(unit)

    -- Ground + extractable group nearby + no troops onboard → embarkFromField
    if not inAir and not self:hasTroops(unitName) then
        local nearest = self:_findNearestDropped(unit, coalition)
        if nearest then
            self:embarkFromField(unit)
            return
        end
    end

    -- Has troops: TRZ with objectiveFlag takes priority over pickup-only TRZ.
    -- Mixed TRZ (hasPickup + hasExtract) → disembark to increment objective flag.
    -- Pickup-only TRZ → returnToTroopZone to restore pickup stock.
    if self:hasTroops(unitName) then
        local exzZone = zm:isUnitInZone(unitName, "extract")
        if exzZone then
            self:disembark(unit)
        else
            local pkzZone = zm:isUnitInZone(unitName, "pickup")
            if pkzZone then
                self:returnToTroopZone(unit, pkzZone)
            else
                self:disembark(unit)
            end
        end
        return
    end

    -- In air, no troops: check if there are groups to extract nearby (hint to land)
    if inAir then
        local nearest = self:_findNearestDropped(unit, coalition)
        if nearest then
            trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
                ctld.tr("Land near troops to extract them (%1m away).", math.floor(nearest.distM)), 10)
            return
        end
    end

    -- No troops, on ground, no nearby group
    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
        ctld.tr("No troops onboard and no extractable troops nearby."), 10)
end

--- "Disembark Troops" button handler (pt1).
-- In TRZ pickup → returnToTroopZone; in EXZ → disembark to objective; elsewhere → combat drop.
-- @param unit DCS Unit
function CTLDTroopManager:_menuDisembark(unit)
    local unitName = unit:getName()
    if not self:hasTroops(unitName) then
        trigger.action.outTextForGroup(ctld.utils.getGroupId(unit), ctld.tr("No troops onboard."), 10)
        return
    end
    local zm      = CTLDZoneManager.getInstance()
    local exzZone = zm:isUnitInZone(unitName, "extract")
    if exzZone then
        self:disembark(unit)
    else
        local pkzZone = zm:isUnitInZone(unitName, "pickup")
        if pkzZone then
            self:returnToTroopZone(unit, pkzZone)
        else
            self:disembark(unit)
        end
    end
end

--- Returns all dropped groups within maxExtractDistance of unit, sorted by distance asc (pt3).
-- Excludes a group with zero logical troops (e.g. only a mortar servant left standing).
-- @param unit      DCS Unit
-- @param coalition number
-- @return table  array of { groupName, group, distM }
function CTLDTroopManager:_findAllNearbyDropped(unit, coalition)
    local pt      = unit:getPoint()
    local maxDist = ctld.gs("maxExtractDistance")
    local found   = {}
    for _, name in ipairs(self._droppedGroups[coalition]) do
        local g = Group.getByName(name)
        if g and g:isExist() and #g:getUnits() > 0 and self:_countLogicalUnits(g) > 0 then
            local leader = g:getUnit(1)
            if leader then
                local gpt  = leader:getPoint()
                local dist = math.sqrt((pt.x - gpt.x)^2 + (pt.z - gpt.z)^2)
                if dist <= maxDist then
                    table.insert(found, { groupName = name, group = g, distM = dist })
                end
            end
        end
    end
    table.sort(found, function(a, b) return a.distM < b.distM end)
    return found
end

--- Extract a specific dropped group by name (pt3).
--- @param unit      DCS Unit
--- @param groupName string  DCS group name to extract
--- @return bool  false when that group is no longer within reach
function CTLDTroopManager:embarkFromFieldByGroup(unit, groupName)
    for _, entry in ipairs(self:_findAllNearbyDropped(unit, unit:getCoalition())) do
        if entry.groupName == groupName then
            return self:embarkFromField(unit, entry)
        end
    end
    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit),
        ctld.tr("No extractable troops nearby!"), 10)
    return false
end

function CTLDTroopManager:_menuCheckCargo(unit)
    local unitName = unit:getName()
    local list     = self._inTransit[unitName]
    local msg
    if list and #list > 0 then
        if #list == 1 then
            local grp = list[1]
            msg = ctld.tr("Cargo: [%1] — %2 troops, %3 kg",
                grp.templateName, grp.unitTotal, math.floor(grp.weight))
        else
            local lines    = {}
            local totalT   = 0
            local totalW   = 0
            for i, grp in ipairs(list) do
                table.insert(lines, ctld.tr("[%1] %2 — %3 troops, %4 kg",
                    i, grp.templateName, grp.unitTotal, math.floor(grp.weight)))
                totalT = totalT + grp.unitTotal
                totalW = totalW + grp.weight
            end
            table.insert(lines, ctld.tr("TOTAL: %1 troops, %2 kg", totalT, math.floor(totalW)))
            msg = table.concat(lines, "\n")
        end
    else
        msg = ctld.tr("No troops onboard.")
    end
    trigger.action.outTextForGroup(ctld.utils.getGroupId(unit), msg, 10)
end

-- ============================================================
-- Feature A — Virtual parachute
-- ============================================================

-- ============================================================
-- Animated troop parachute (ADR 0030). What knows the ParaSimNative mod is in CTLDParaSim (CTLD_paraSim.lua);
-- this part is CTLD's: unit names, JTAC, hold, messages, events and the handling after landing.
-- ============================================================

--- Which of the units a parachute is about to create lase, as a set of positions in unitSpecs. A group boarded from
-- a zone names its JTACs by logical slot ("_u<idx>", mortar servants not counted); one picked up in the field names
-- them as DCS did, so they are taken by their role, as many as are alive.
local function _jtacPositions(troopGroup, unitSpecs)
    local slots, bySlot = {}, false
    for name in pairs(troopGroup._jtacUnits) do
        local idx = tonumber(name:match("_u(%d+)$"))
        if idx then slots[idx], bySlot = true, true end
    end
    local positions, slot, left = {}, 0, troopGroup:getJtacCount()
    for i, spec in ipairs(unitSpecs) do
        if not spec.svnt then
            slot = slot + 1
            if (bySlot and slots[slot]) or (not bySlot and left > 0 and spec.role == "JTAC") then
                positions[i], left = true, left - 1
            end
        end
    end
    return positions
end

--- Says once per mission why the virtual troops parachute is used instead of the animated one.
function CTLDTroopManager:_noteParaSimUnused(reason)
    if self._paraSimNoted then return end
    self._paraSimNoted = true
    ctld.utils.log("INFO", "CTLDTroopManager: animated troop parachute not used (%s): virtual troops parachute",
        tostring(reason))
end

--- The landing signal of a group handed to CTLDParaSim: the group stands where its soldiers landed, under its own
-- name (new DCS objects: its units are looked up by name). CTLD does what the virtual troops parachute does at
-- the landing: register the dropped group, lase with the JTAC, order the group, publish OnTroopsParachuteLanded.
-- @param result table  { group, units, points, lost, refused } (CTLDParaSim.parachuteGroup)
function CTLDTroopManager:_onAnimatedParachuteLanded(drop, result)
    if not (result and result.group) then
        ctld.utils.log("WARN", "parachuteTroops: no unit of '%s' reached the ground (lost %s, refused %s)",
            tostring(drop.groupName), tostring(result and result.lost), tostring(result and result.refused))
        trigger.action.outTextForGroup(drop.groupId, ctld.tr("Parachute drop failed: troops lost."), 10)
        return
    end
    local troopGroup = drop.troopGroup
    table.insert(self._droppedGroups[drop.coalition] or {}, drop.groupName)
    self._droppedTemplates[drop.groupName] = {
        key            = troopGroup.templateKey,
        name           = troopGroup.templateName,
        weight         = troopGroup.weight,
        total          = troopGroup.unitTotal,
        dropOrder      = troopGroup.dropOrder,
    }
    self._groupSkills[drop.groupName] = drop.skill
    local positions = {}
    for _, name in ipairs(result.units or {}) do
        local p = result.points and result.points[name]
        if p then positions[#positions + 1] = p end
        if drop.jtacNames[name] then
            local u = Unit.getByName(name)
            if u and u:isExist() then
                CTLDJTACManager.getInstance():startLaseTroopUnit(name)
                ctld.utils.log("INFO", "parachuteTroops: startLaseTroopUnit('%s')", name)
            end
        end
    end
    -- The template's drop order (FEAT-TROOP-DROP-ORDER)
    if positions[1] then
        self:_orderDropped(drop.groupName, positions[1], drop.coalition, troopGroup.dropOrder)
    end
    EventDispatcher.getInstance():publish("OnTroopsParachuteLanded", {
        troops        = troopGroup,
        spawnedGroup  = result.group,
        positions     = positions,
        transport     = drop.transportName,
        player        = drop.player,
        startAltitude = drop.altitude,
        timestamp     = timer.getAbsTime(),
    })
end

--- Hands the first troop group of the hold to the animated troop parachute (CTLDParaSim), as it was boarded.
-- @return true when ParaSim took it (the group has left the hold); false when CTLD must drop it virtually.
function CTLDTroopManager:_parachuteAnimated(transport, playerObj, troopGroup, groupName, unitSpecs, altAGL)
    local ready, why = CTLDParaSim.isReady()
    if not ready then
        self:_noteParaSimUnused(why)
        return false
    end
    local jtacPositions = _jtacPositions(troopGroup, unitSpecs)
    local units, jtacNames = {}, {}
    local skill = troopGroup.skill or self:_troopSkill()   -- handed per unit to ParaSimNative; Random passed as is
    for i, spec in ipairs(unitSpecs) do
        units[i] = { type = spec.type, name = spec.name, skill = skill, besidePrevious = spec.svnt or nil }
        if jtacPositions[i] then jtacNames[spec.name] = true end
    end
    local drop = {
        troopGroup = troopGroup, groupName = groupName, groupId = playerObj.groupId, jtacNames = jtacNames,
        coalition = playerObj.coalition or 2, transportName = transport:getName(), player = playerObj.unitName,
        altitude = altAGL, skill = skill,
    }
    local mgr = self
    local accepted, refusal = CTLDParaSim.parachuteGroup(transport:getName(),
        { name = groupName, countryId = troopGroup.countryId, units = units },
        function(landed) mgr:_onAnimatedParachuteLanded(drop, landed) end)
    if not accepted then
        self:_noteParaSimUnused(refusal)
        return false
    end

    local descentTime = altAGL / CTLDParaSim.descentRate()
    trigger.action.outTextForGroup(playerObj.groupId,
        ctld.tr("Parachuting %1 (%2 troops) — landing in ~%3s",
            troopGroup.templateName, troopGroup.unitTotal, math.floor(descentTime)), 10)
    local _list = self._inTransit[playerObj.unitName]
    table.remove(_list, 1)
    if #_list == 0 then self._inTransit[playerObj.unitName] = nil end
    local _pObj = CTLDPlayerManager.getInstance():getPlayer(playerObj.unitName)
    if _pObj then self:refreshMenuSection(_pObj) end
    EventDispatcher.getInstance():publish("OnTroopsDeployed", {
        troops          = troopGroup,
        carrierUnitName = transport:getName(),
        player          = playerObj.unitName,
        trigger         = "parachute",
        destination     = { type = "combat", troopZone = nil },
        timestamp       = timer.getAbsTime(),
    })
    ctld.utils.log("INFO", "parachuteTroops: '%s' handed to ParaSimNative (%d units)", groupName, #units)
    return true
end

--- Parachute troops currently loaded on a transport.
-- Altitude AGL is checked at call time. If below parachuteMinAltitudeTroops,
-- a message is sent to the group and nothing happens.
-- Each unit gets its own independent landing position; a mortar servant lands 1 m beside its mortar.
-- The DCS ground group is spawned with all unit positions after descentTime.
-- Publishes OnTroopsDeployed (trigger="parachute") immediately,
-- and OnTroopsParachuteLanded after descentTime.
-- @param transport  Unit    DCS transport unit
-- @param playerObj  table   CTLDPlayer-like {groupId, unitName}
-- @return boolean  true when a group left the hold, false otherwise (altitude too low, no troops)
function CTLDTroopManager:parachuteTroops(transport, playerObj)
    local dropPos     = transport:getPoint()
    local groundUnder = land.getHeight({ x = dropPos.x, y = dropPos.z })
    local altAGL      = dropPos.y - groundUnder
    local minAlt      = ctld.gs("parachuteMinAltitudeTroops")

    if altAGL < minAlt then
        trigger.action.outTextForGroup(playerObj.groupId,
            ctld.tr("Altitude too low for parachute drop. Minimum: %1m AGL (current: %2m AGL)",
                math.floor(minAlt), math.floor(altAGL)), 10)
        return false
    end

    local _list = self._inTransit[playerObj.unitName]
    local troopGroup = _list and _list[1]
    if not troopGroup then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No troops onboard."), 8)
        return false
    end

    local descentRate = ctld.gs("parachuteDescentRateTroops")
    local unitDefs    = {}
    local landPositions = {}
    local skill       = troopGroup.skill or self:_troopSkill()   -- an extracted group keeps its own

    -- Unit list from the template registry, resolved for the group's coalition as the landed
    -- unload does (CTLDObjectRegistry.spawnObject) — issue #322. Mortar servants (svntOf) are
    -- included, like on the ground, but do not count toward unitTotal. Generic infantry is the
    -- last fallback when the template or a unit type cannot be resolved.
    local template    = troopGroup.templateKey and CTLDObjectRegistry._db[troopGroup.templateKey]
    local unitCount   = troopGroup.unitTotal or 1
    local coalitionId = troopGroup.coalitionId or playerObj.coalition or 2
    local unitSpecs   = {}   -- { type, svnt, role }
    if template and template.units then
        local logical, keepServant = 0, false
        for _, uDesc in ipairs(template.units) do
            local include
            if uDesc.svntOf then
                include = keepServant
            else
                logical     = logical + 1
                include     = logical <= unitCount
                keepServant = include
            end
            if include then
                local uType = uDesc.unitType
                if type(uType) == "function" then uType = uType(coalitionId) end
                if type(uType) ~= "string" then
                    ctld.utils.log("WARN", "parachuteTroops: no unit type for '%s' (coalition %s), using 'Soldier AK'",
                        tostring(troopGroup.templateName), tostring(coalitionId))
                    uType = "Soldier AK"
                end
                table.insert(unitSpecs, { type = uType, svnt = uDesc.svntOf and true or false,
                                          role = uDesc.namePrefix })
            end
        end
    else
        ctld.utils.log("WARN", "parachuteTroops: template '%s' not found, landing %d 'Soldier AK'",
            tostring(troopGroup.templateKey), unitCount)
        for _ = 1, unitCount do table.insert(unitSpecs, { type = "Soldier AK", svnt = false, role = "INF" }) end
    end

    -- Named like the same group unloaded on the ground (issue #363): the group "TroopGrp_<sanitised template>-<id>",
    -- each unit "<ROLE>-<id>". The unique ids keep two groups of the same template from colliding
    -- (coalition.addGroup replaces a group spawned under the same name — FIX-PARACHUTE-GROUP-NAME-COLLISION), and
    -- a servant and a JTAC keep the "SVNT" / "JTAC" prefix a field pickup recognises them by (BUG-03/05).
    local groupName = _troopGroupPrefix(troopGroup.templateName) .. "-" .. ctld.utils.getNextUniqId()
    for _, spec in ipairs(unitSpecs) do
        spec.name = spec.role .. "-" .. ctld.utils.getNextUniqId()
    end

    -- The animated troop parachute when the ParaSimNative mod can take it (ADR 0030); else the virtual one below.
    if self:_parachuteAnimated(transport, playerObj, troopGroup, groupName, unitSpecs, altAGL) then return true end

    -- Compute one landing position per unit; a servant lands 1 m beside its mortar, as on the ground.
    local firstDescentTime = nil
    local lastLand = nil
    for i, spec in ipairs(unitSpecs) do
        local landPos, descentTime
        if spec.svnt and lastLand then
            landPos = { x = lastLand.x + 1, y = lastLand.y, z = lastLand.z }
        else
            landPos, descentTime = ctld.utils.calcDropPosition(transport, descentRate)
            lastLand = landPos
        end
        table.insert(landPositions, landPos)
        unitDefs[i] = {
            type    = spec.type,
            name    = spec.name,
            x       = landPos.x,
            y       = landPos.z,   -- DCS ground group: position.y = world Z axis
            heading = math.random(0, 360) * math.pi / 180,
            skill   = skill,
            playerCanDrive = ctld.utils.spawnedUnitsPlayerCanDrive(),
        }
        if not firstDescentTime then firstDescentTime = descentTime end
    end

    local descentTime = firstDescentTime or
        select(2, ctld.utils.calcDropPosition(transport, descentRate))

    -- Announce drop to the player group
    trigger.action.outTextForGroup(playerObj.groupId,
        ctld.tr("Parachuting %1 (%2 troops) — landing in ~%3s",
            troopGroup.templateName, troopGroup.unitTotal, math.floor(descentTime)), 10)

    -- Unload first group from transport cargo
    table.remove(_list, 1)
    if #_list == 0 then self._inTransit[playerObj.unitName] = nil end
    -- Rebuild menu immediately so remaining groups reflect the updated list.
    -- playerObj may be a raw arg table (from menu callback) — fetch the real CTLDPlayer.
    local _pObj = CTLDPlayerManager.getInstance():getPlayer(playerObj.unitName)
    if _pObj then self:refreshMenuSection(_pObj) end

    local dropData = {
        type          = "troop",
        unitName      = troopGroup.templateName,
        dropPosition  = dropPos,
        landPositions = landPositions,
        altitude      = altAGL,
        descentTime   = descentTime,
        transport     = transport,
        player        = playerObj.unitName,
    }
    self._parachuteEffect:onStart(dropData)

    EventDispatcher.getInstance():publish("OnTroopsDeployed", {
        troops          = troopGroup,
        carrierUnitName = transport:getName(),
        player          = playerObj.unitName,
        trigger         = "parachute",
        destination     = { type = "combat", troopZone = nil },
        timestamp       = timer.getAbsTime(),
    })

    -- Capture for timer closure
    local _troopGroup    = troopGroup
    local _groupName     = groupName
    local _unitDefs      = unitDefs
    local _landPositions = landPositions
    local _jtacAt        = _jtacPositions(troopGroup, unitSpecs)
    local _dropData      = dropData
    local _coalition     = playerObj.coalition or 2
    local _countryId     = troopGroup.countryId  -- captured here: the country the troops were loaded under

    ctld.scheduler.schedule(function()
        local ok, spawnedGroup = ctld.utils.spawnAs("GROUND", _countryId, {
            name  = _groupName,
            task  = "Ground Nothing",
            units = _unitDefs,
        })
        if not ok then
            -- The load was already consumed above: report the loss instead of staying silent,
            -- and never publish the pcall error string as a spawned group.
            ctld.utils.log("ERROR",
                "parachuteTroops: spawnAs failed for '%s' (country=%s): %s",
                _groupName, tostring(_countryId), tostring(spawnedGroup))
            trigger.action.outTextForGroup(playerObj.groupId,
                ctld.tr("Parachute drop failed: troops lost."), 10)
            self._parachuteEffect:onLanded(_dropData)
            return
        end

        local grp = Group.getByName(_groupName)
        if grp then
            table.insert(self._droppedGroups[_coalition] or {}, _groupName)
            -- Mirror _droppedTemplates so embarkFromField can restore template info
            self._droppedTemplates[_groupName] = {
                key            = _troopGroup.templateKey,
                name           = _troopGroup.templateName,
                weight         = _troopGroup.weight,
                total          = _troopGroup.unitTotal,
                dropOrder      = _troopGroup.dropOrder,
            }
            self._groupSkills[_groupName] = skill
            -- Register any JTAC units with CTLDJTACManager.
            if _troopGroup:hasAliveJtac() then
                local jm = CTLDJTACManager.getInstance()
                local spawnedUnits = grp:getUnits()
                for pos, u in ipairs(spawnedUnits) do
                    if _jtacAt[pos] and u:isExist() then
                        jm:startLaseTroopUnit(u:getName())
                        ctld.utils.log("INFO", "parachuteTroops: startLaseTroopUnit('%s') slot %d", u:getName(), pos)
                    end
                end
            end

            -- The template's drop order (FEAT-TROOP-DROP-ORDER)
            local _landPt = _landPositions and _landPositions[1]
            if _landPt then
                self:_orderDropped(_groupName, _landPt, _coalition, _troopGroup.dropOrder)
            end
        end

        self._parachuteEffect:onLanded(_dropData)

        EventDispatcher.getInstance():publish("OnTroopsParachuteLanded", {
            troops        = _troopGroup,
            spawnedGroup  = spawnedGroup,
            positions     = _landPositions,
            transport     = transport:getName(),
            player        = playerObj.unitName,
            startAltitude = altAGL,
            timestamp     = timer.getAbsTime(),
        })
    end, {}, timer.getTime() + descentTime)
    return true
end

-- Parachutes all onboard groups in sequence (multi-group "Parachute All").
-- Stops as soon as a group cannot leave the hold (altitude too low): the simulation does not
-- advance while this runs, so trying again would loop forever (#385).
-- @param transport Unit, playerObj table
function CTLDTroopManager:parachuteAll(transport, playerObj)
    if not self:hasTroops(playerObj.unitName) then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No troops onboard."), 8)
        return
    end
    while self:hasTroops(playerObj.unitName) do
        if not self:parachuteTroops(transport, playerObj) then break end
    end
end

-- Parachutes the group at 1-based index idx (multi-group submenu item).
-- @param transport Unit, playerObj table, idx number
function CTLDTroopManager:parachuteTroopsIndex(transport, playerObj, idx)
    idx = idx or 1
    if idx == 1 then return self:parachuteTroops(transport, playerObj) end
    local list = self._inTransit[playerObj.unitName]
    if not list or not list[idx] then
        trigger.action.outTextForGroup(playerObj.groupId, ctld.tr("No troops onboard."), 8)
        return
    end
    -- Swap target to front and parachute
    list[1], list[idx] = list[idx], list[1]
    return self:parachuteTroops(transport, playerObj)
end

-- ============================================================
-- F10 Menu section
-- ============================================================

--- Build the "Troop Commands" F10 submenu for a player (called once at spawn).
-- Creates the submenu container then delegates to refreshMenuSection for content.
-- @param playerObj CTLDPlayer
-- @param menu      ctld.Menu
function CTLDTroopManager:buildMenuSection(playerObj, menu)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.troopsEnabled) then return end

    local root     = CTLDPlayerManager.menuRoot(playerObj)
    local troopSub = ctld.tr("Troop Commands")
    -- Create the container node (idempotent). Content is populated by refreshMenuSection.
    menu:addSubMenu({ root }, troopSub, { order = 20 })
    self:refreshMenuSection(playerObj)
end

--- Rebuild the "Troop Commands" menu branch for playerObj.
-- Called on S_EVENT_LAND and S_EVENT_TAKEOFF to reflect the player's current
-- state (in air / on ground / zone membership).
-- @param playerObj CTLDPlayer
-- @param overrideInAir boolean|nil  true=force flight, false=force ground, nil=use
--        playerObj._isFlying / live inAir() check. Callers pass an explicit value
--        right after S_EVENT_TAKEOFF/LAND, since those fire before ctld.utils.inAir()'s
--        speed/AGL threshold settles (mirrors CTLDCrateManager:refreshCrateFlightSection).
function CTLDTroopManager:refreshMenuSection(playerObj, overrideInAir)
    local caps = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
    if not (playerObj.isTransport and caps and caps.troopsEnabled) then return end

    local mm   = ctld.MenuManager:getInstance()
    local menu = mm:getMenuByGroupId(playerObj.groupId)
    if not menu then return end

    local root     = CTLDPlayerManager.menuRoot(playerObj)
    local troopSub = ctld.tr("Troop Commands")

    -- Clear dynamic content; the "Troop Commands" submenu container is preserved.
    menu:clearBranch({ root, troopSub })

    local unit = Unit.getByName(playerObj.unitName)
    local inAir
    if overrideInAir ~= nil then
        inAir = overrideInAir
    elseif playerObj._isFlying ~= nil then
        inAir = playerObj._isFlying
    else
        inAir = not unit or self:_isInAir(unit)
    end

    local hasTroops = self:hasTroops(playerObj.unitName)

    if not inAir and unit then
        local pt            = unit:getPoint()
        local inTransitList = self._inTransit[playerObj.unitName]
        local nearbyGroups  = self:_findAllNearbyDropped(unit, playerObj.coalition)
        local limit         = self:_transportLimit(playerObj.typeName)

        -- ── Disembark Troops ─────────────────────────────────────────────────
        if hasTroops then
            if inTransitList and #inTransitList > 1 then
                -- Multi-group: one entry per group + "Disembark All"
                local disembarkSub = ctld.tr("Disembark Troops")
                menu:addSubMenu({ root, troopSub }, disembarkSub, { order = 10 })
                menu:addCommand({ root, troopSub, disembarkSub }, ctld.tr("Disembark All"),
                    function(arg)
                        local u = Unit.getByName(arg.unitName)
                        if not u then return end
                        CTLDTroopManager.getInstance():disembarkAll(u)
                    end,
                    { unitName = playerObj.unitName })
                for i, grp in ipairs(inTransitList) do
                    local capturedIdx = i
                    menu:addCommand({ root, troopSub, disembarkSub },
                        string.format("[%d] %s", i, grp.templateName),
                        function(arg)
                            local u = Unit.getByName(arg.unitName)
                            if not u then return end
                            CTLDTroopManager.getInstance():disembarkIndex(u, arg.idx)
                        end,
                        { unitName = playerObj.unitName, idx = capturedIdx })
                end
            else
                -- Single group
                menu:addCommand({ root, troopSub }, ctld.tr("Disembark Troops"),
                    function(arg)
                        local u = Unit.getByName(arg.unitName)
                        if not u then return end
                        CTLDTroopManager.getInstance():_menuDisembark(u)
                    end,
                    { unitName = playerObj.unitName }, { order = 10 })
            end
        end

        -- ── Embark / Extract Troops ───────────────────────────────────────────
        -- Container created first so its order is set before children are added.
        local embarkSub        = ctld.tr("Embark / Extract Troops")
        local hasEmbarkContent = false
        menu:addSubMenu({ root, troopSub }, embarkSub, { order = 20 })

        -- TRZ submenus (one per zone the player is physically inside)
        for _, zone in pairs(CTLDZoneManager.getInstance():getTroopZonesForCoalition(playerObj.coalition)) do
            if zone:hasPickup() and zone:isInZone(pt) then
                hasEmbarkContent = true
                local zKey      = zone:registryKey()   -- label and callback key: the full name
                local zoneSub   = ctld.tr("Load from %1", zKey)
                local zoneStock = (zone.pickMaxStock == 0) and math.huge or zone.pickCurrentStock
                menu:addSubMenu({ root, troopSub, embarkSub }, zoneSub)
                for _, tmpl in ipairs(self._templates) do
                    local sideOk  = (tmpl.side == nil or tmpl.side == playerObj.coalition)
                    local sizeOk  = (tmpl.total <= limit)
                    local stockOk = (CTLDTroopZone.stockCost(zone, tmpl.total) <= zoneStock)
                    if not tmpl.disabled and sideOk and sizeOk and stockOk then
                        local capturedTmpl  = tmpl
                        local capturedZKey  = zKey
                        menu:addCommand({ root, troopSub, embarkSub, zoneSub },
                            ctld.tr("Load ") .. tmpl.name,
                            function(arg)
                                local u = Unit.getByName(arg.unitName)
                                if not u then return end
                                local z = CTLDZoneManager.getInstance():getTroopZone(arg.zoneName)
                                if not z then
                                    trigger.action.outTextForGroup(ctld.utils.getGroupId(u),
                                        ctld.tr("Zone not found."), 10)
                                    return
                                end
                                CTLDTroopManager.getInstance():embarkFromTroopZone(u, z, arg.tmpl)
                            end,
                            { unitName = playerObj.unitName, zoneName = capturedZKey, tmpl = capturedTmpl })
                    end
                end
            end
        end

        -- Extract from field: shown when no troops onboard, or when there is still
        -- troop capacity available (field rescue is always allowed if capacity permits).
        local _canExtract = not hasTroops
            or self:_currentTroopCount(playerObj.unitName) < limit
        if _canExtract and #nearbyGroups > 0 then
            hasEmbarkContent = true
            if #nearbyGroups == 1 then
                -- Single nearby group: direct button
                local capturedName = nearbyGroups[1].groupName
                local capturedCount = self:_countLogicalUnits(nearbyGroups[1].group)
                menu:addCommand({ root, troopSub, embarkSub },
                    ctld.tr("Extract: %1 (%2 troops)", capturedName, capturedCount),
                    function(arg)
                        local u = Unit.getByName(arg.unitName)
                        if not u then return end
                        CTLDTroopManager.getInstance():embarkFromFieldByGroup(u, arg.groupName)
                    end,
                    { unitName = playerObj.unitName, groupName = capturedName })
            else
                -- Multiple nearby groups: submenu with distance hints
                local extractSub = ctld.tr("Extract from field")
                menu:addSubMenu({ root, troopSub, embarkSub }, extractSub)
                for _, entry in ipairs(nearbyGroups) do
                    local capturedName = entry.groupName
                    local capturedCount = self:_countLogicalUnits(entry.group)
                    menu:addCommand({ root, troopSub, embarkSub, extractSub },
                        ctld.tr("%1 (%2 troops, %3m)", entry.groupName, capturedCount, math.floor(entry.distM)),
                        function(arg)
                            local u = Unit.getByName(arg.unitName)
                            if not u then return end
                            CTLDTroopManager.getInstance():embarkFromFieldByGroup(u, arg.groupName)
                        end,
                        { unitName = playerObj.unitName, groupName = capturedName })
                end
            end
        end

        -- Hide the container if nothing to show inside
        if not hasEmbarkContent then
            menu:setBranchEnabled({ root, troopSub, embarkSub }, false)
        end

        -- ── Check Cargo ───────────────────────────────────────────────────────
        menu:addCommand({ root, troopSub }, ctld.tr("Check Cargo"),
            function(arg)
                local u = Unit.getByName(arg.unitName)
                if not u then return end
                CTLDTroopManager.getInstance():_menuCheckCargo(u)
            end,
            { unitName = playerObj.unitName }, { order = 30 })

    end

    -- "Disembark Troops" — in-flight fast-rope, if feature enabled and troops onboard
    if unit and inAir and hasTroops and ctld.gs("enableFastRopeInsertion") then
        local inTransitList = self._inTransit[playerObj.unitName]
        if inTransitList and #inTransitList > 1 then
            local disembarkSub = ctld.tr("Disembark Troops")
            menu:addSubMenu({ root, troopSub }, disembarkSub, { order = 10 })
            menu:addCommand({ root, troopSub, disembarkSub }, ctld.tr("Disembark All"),
                function(arg)
                    local u = Unit.getByName(arg.unitName)
                    if not u then return end
                    CTLDTroopManager.getInstance():disembarkAll(u)
                end,
                { unitName = playerObj.unitName })
            for i, grp in ipairs(inTransitList) do
                local capturedIdx = i
                menu:addCommand({ root, troopSub, disembarkSub },
                    string.format("[%d] %s", i, grp.templateName),
                    function(arg)
                        local u = Unit.getByName(arg.unitName)
                        if not u then return end
                        CTLDTroopManager.getInstance():disembarkIndex(u, arg.idx)
                    end,
                    { unitName = playerObj.unitName, idx = capturedIdx })
            end
        else
            menu:addCommand({ root, troopSub }, ctld.tr("Disembark Troops"),
                function(arg)
                    local u = Unit.getByName(arg.unitName)
                    if not u then return end
                    CTLDTroopManager.getInstance():_menuDisembark(u)
                end,
                { unitName = playerObj.unitName }, { order = 10 })
        end
    end

    -- "Parachute Troops" — in-flight only, if capable and troops onboard
    if unit and inAir then
        local caps2 = (ctld.gs("capabilitiesByType") or {})[playerObj.typeName]
        if caps2 and caps2.canParachuteDrop and ctld.gs("enableParachuteDrop") and hasTroops then
            local inTransitList = self._inTransit[playerObj.unitName]
            if inTransitList and #inTransitList > 1 then
                -- Multi-group: submenu per group + "Parachute All"
                local parachuteSub = ctld.tr("Parachute Troops")
                menu:addSubMenu({ root, troopSub }, parachuteSub)
                menu:addCommand({ root, troopSub, parachuteSub }, ctld.tr("Parachute All"),
                    function(arg)
                        local transport = Unit.getByName(arg.unitName)
                        if not transport then return end
                        CTLDTroopManager.getInstance():parachuteAll(transport, arg)
                    end,
                    { unitName = playerObj.unitName, groupId = playerObj.groupId,
                      coalition = playerObj.coalition })
                for i, grp in ipairs(inTransitList) do
                    local capturedIdx = i
                    menu:addCommand({ root, troopSub, parachuteSub },
                        string.format("[%d] %s", i, grp.templateName),
                        function(arg)
                            local transport = Unit.getByName(arg.unitName)
                            if not transport then return end
                            CTLDTroopManager.getInstance():parachuteTroopsIndex(transport, arg, arg.idx)
                        end,
                        { unitName = playerObj.unitName, groupId = playerObj.groupId,
                          coalition = playerObj.coalition, idx = capturedIdx })
                end
            else
                menu:addCommand({ root, troopSub }, ctld.tr("Parachute Troops"),
                    function(arg)
                        local transport = Unit.getByName(arg.unitName)
                        if not transport then return end
                        CTLDTroopManager.getInstance():parachuteTroops(transport, arg)
                    end,
                    { unitName = playerObj.unitName, groupId = playerObj.groupId,
                      coalition = playerObj.coalition })
            end
        end
    end

    menu:refresh()
    ctld.utils.log("INFO", "CTLDTroopManager:refreshMenuSection — unit=%s inAir=%s",
        playerObj.unitName, tostring(inAir))
end

-- ============================================================
-- Public ctld.* API — LoadableGroup wrappers
-- ============================================================

--- Create a custom loadable group template.
-- @param config table  { name, composition={inf,mg,at,aa,mortar,jtac}, side }
-- @return boolean, string|nil
function ctld.createLoadableGroup(config)
    return CTLDTroopManager.getInstance():createLoadableGroup(config)
end

--- Remove a loadable group template (standard or custom).
-- @param name string
-- @return boolean, string|nil
function ctld.removeLoadableGroup(name)
    return CTLDTroopManager.getInstance():removeLoadableGroup(name)
end

--- Edit a custom loadable group template.
-- Standard templates are refused.
-- @param name   string
-- @param config table  { composition={...}, side }
-- @return boolean, string|nil
function ctld.editLoadableGroup(name, config)
    return CTLDTroopManager.getInstance():editLoadableGroup(name, config)
end

--- Hide a template from the F10 menu.
-- @param name string
-- @return boolean, string|nil
function ctld.disableLoadableGroup(name)
    return CTLDTroopManager.getInstance():disableLoadableGroup(name)
end

--- Restore a disabled template in the F10 menu.
-- @param name string
-- @return boolean, string|nil
function ctld.enableLoadableGroup(name)
    return CTLDTroopManager.getInstance():enableLoadableGroup(name)
end

-- ============================================================
-- Legacy-compatible public API (called by compat/legacy_api.lua)
-- ============================================================

--- The troops a v1 script asked for, as a template (#452).
-- A table is the composition as it stands; a number is shared out as v1's ctld.generateTroopTypes did with its
-- default settings: two machine gunners, two anti-tank, then riflemen (no MANPADS). A template of the side with
-- exactly that composition is used, with its drop order; else one is registered for spawning only: it is not in
-- `self._templates`, so it never shows in a menu.
-- @param coalitionId  number
-- @param number       number|table  troop count or composition
-- @return table|nil  nil when no soldier is asked for
function CTLDTroopManager:_resolveTemplateForLegacy(coalitionId, number)
    local roles = {}
    if type(number) == "table" then
        for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
            local n = math.floor(tonumber(number[role]) or 0)
            if n > 0 then roles[role] = n end
        end
    else
        local n = math.floor(tonumber(number) or 1)
        local mg = math.min(math.max(n, 0), 2)
        local at = math.min(math.max(n - 2, 0), 2)
        if mg > 0 then roles.mg = mg end
        if at > 0 then roles.at = at end
        if n - mg - at > 0 then roles.inf = n - mg - at end
    end

    local parts = {}
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        if roles[role] then parts[#parts + 1] = roles[role] .. " " .. role end
    end
    if #parts == 0 then return nil end

    for _, known in ipairs(self._templates) do
        if not known.disabled and (known.side == nil or known.side == coalitionId) and not known.componentTypes then
            local same = true
            for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
                if (known[role] or 0) ~= (roles[role] or 0) then same = false break end
            end
            if same then return known end
        end
    end

    local tmpl = { name = "Script group " .. table.concat(parts, " ") }
    for role, n in pairs(roles) do tmpl[role] = n end
    self:_registerOneTemplate(tmpl)
    return tmpl
end

--- Spawn a deployable troop group at a DCS trigger zone (MM DO SCRIPT).
-- @param side        string         "red" | "blue"
-- @param number      number|table   troop count or composition {inf=N,mg=N,...}
-- @param triggerName string         DCS trigger zone name
-- @param radius      number         random spread radius in metres (0 = at center)
-- @param searchDistance number|nil  enemy search distance of the spawned group (nil: maximumSearchDistance; 0 looks
--                                   for none, and the group walks at random). The deprecated ctld.spawnGroupAt*
--                                   functions pass their last argument here, as v1 read it (issue #309).
-- @return boolean
function CTLDTroopManager:spawnGroupAtTrigger(side, number, triggerName, radius, searchDistance)
    local trig = trigger.misc.getZone(triggerName)
    if not trig then
        ctld.utils.log("ERROR", "CTLDTroopManager:spawnGroupAtTrigger — zone not found: %s", tostring(triggerName))
        return false
    end
    local p2 = { x = trig.point.x, y = trig.point.z }
    local pt = { x = p2.x, y = land.getHeight(p2), z = p2.y }
    return self:spawnGroupAtPoint(side, number, pt, radius, searchDistance)
end

--- Spawn a deployable troop group at a Vec3 point (MM DO SCRIPT).
-- The closest template by unit count is used; group is registered as droppable. It is a dropped group: it acts on
-- its own (its template's drop order).
-- @param side    string         "red" | "blue"
-- @param number  number|table   troop count or composition table
-- @param point   table          vec3 {x, y, z}
-- @param radius  number         random spread radius in metres
-- @param searchDistance number|nil  enemy search distance (nil: maximumSearchDistance; 0 looks for none)
-- @return boolean
function CTLDTroopManager:spawnGroupAtPoint(side, number, point, radius, searchDistance)
    local coalitionId = ctld.utils.sideOf(side)
    local countryId   = ctld.utils.resolveCountryId(coalitionId)
    radius = math.max(0, radius or 0)

    local tmpl = self:_resolveTemplateForLegacy(coalitionId, number)
    if not tmpl then
        ctld.utils.log("ERROR", "CTLDTroopManager:spawnGroupAtPoint — no template available")
        return false
    end

    local skill = self:_troopSkill()
    local dcsGroup = CTLDObjectRegistry.spawnObject(
        tmpl._dbKey, coalitionId, countryId,
        point.x, point.z, 0,
        { circleRadius = radius, skill = skill }
    )
    if not dcsGroup then
        ctld.utils.log("ERROR", "CTLDTroopManager:spawnGroupAtPoint — spawnObject failed for key '%s'", tostring(tmpl._dbKey))
        return false
    end
    table.insert(self._droppedGroups[coalitionId], dcsGroup:getName())
    self._droppedTemplates[dcsGroup:getName()] = {
        key       = tmpl._dbKey,
        name      = tmpl.name,
        weight    = self:_weightForGroup(tmpl),
        total     = tmpl.total,
        dropOrder = self:_dropOrderOf(tmpl),
    }
    self._groupSkills[dcsGroup:getName()] = skill
    ctld.utils.log("INFO", "CTLDTroopManager:spawnGroupAtPoint — '%s' spawned (%s, %d units)",
        dcsGroup:getName(), side, tmpl.total)
    self:_orderDropped(dcsGroup:getName(), point, coalitionId, self:_dropOrderOf(tmpl), searchDistance)
    return true
end

--- Pre-load a named transport: troops (replacing those aboard) with the number or composition asked for, as v1 did,
-- or vehicles, created aboard without any zone.
-- @param unitName string         DCS unit name of the transport
-- @param number   number|table   troop count or composition, or a list of DCS vehicle types
-- @param troops   boolean        false: load vehicles (the aircraft's first types unless `number` lists them)
-- @return boolean
function CTLDTroopManager:preLoadTransport(unitName, number, troops)
    local unit = Unit.getByName(unitName)
    if not unit or not unit:isExist() then
        ctld.utils.log("WARN", "CTLDTroopManager:preLoadTransport — unit not found: %s", tostring(unitName))
        return false
    end
    local coalitionId = unit:getCoalition()
    local vehicleTypes = type(number) == "table" and type(number[1]) == "string" and number or nil
    if vehicleTypes or troops == false then
        local function always() return true end
        return CTLDVehicleSpawner.getInstance():loadForScript(unit, vehicleTypes, always, false) > 0
    end
    -- Without a number or a composition, v1 loaded the aircraft's troop limit.
    if type(number) ~= "number" and type(number) ~= "table" then number = self:_transportLimit(unit:getTypeName()) end
    local tmpl = self:_resolveTemplateForLegacy(coalitionId, number)
    if not tmpl then
        ctld.utils.log("ERROR", "CTLDTroopManager:preLoadTransport — no template for '%s'", unitName)
        return false
    end
    local weight = self:_weightForGroup(tmpl)

    local _aliveUnits = {}
    local _jtacUnits  = {}
    local idx = 0
    for _, role in ipairs(CTLDTroopManager._ROLE_ORDER) do
        local n = tmpl[role] or 0
        for i = 1, n do
            idx = idx + 1
            local slotName = string.format("%s_u%d", tmpl.name, idx)
            _aliveUnits[slotName] = idx
            if role == "jtac" then
                _jtacUnits[slotName] = true
            end
        end
    end

    self._inTransit[unitName] = nil
    self:_board(unit, CTLDTroopGroup:new({
        templateKey  = tmpl._dbKey,
        templateName = tmpl.name,
        unitTotal    = tmpl.total,
        weight       = weight,
        coalitionId  = coalitionId,
        countryId    = unit:getCountry(),
        state        = CTLDTroopGroup.STATE.TRZ_LOADED,
        _aliveUnits  = _aliveUnits,
        _jtacUnits   = _jtacUnits,
        dropOrder    = self:_dropOrderOf(tmpl),
    }))
    self:_updateWeight(unitName)
    ctld.utils.log("INFO", "CTLDTroopManager:preLoadTransport — '%s' loaded [%s]", unitName, tmpl.name)
    return true
end

--- Unload a named transport from a script, with the v1 rules: troops, then vehicles. Standing in a pickup zone,
-- what is unloaded goes back to the base; anywhere else it is set down (vehicles only on the ground). For troops an
-- extraction zone takes priority over a pickup zone, as for the "Disembark" menu entry.
-- @param unitName     string     DCS unit name
-- @param vehicleTypes table|nil  vehicles to unload, one per item (nil: all of them). Troops are not filtered.
-- @return boolean  true if anything was unloaded
function CTLDTroopManager:unloadTransport(unitName, vehicleTypes)
    local unit = Unit.getByName(unitName)
    if not unit or not unit:isExist() then
        ctld.utils.log("WARN", "CTLDTroopManager:unloadTransport — unit not found: %s", tostring(unitName))
        return false
    end
    local zm         = CTLDZoneManager.getInstance()
    local pickupZone = zm:isUnitInZone(unitName, "pickup")

    local troops = false
    if self:hasTroops(unitName) then
        if pickupZone and not zm:isUnitInZone(unitName, "extract") then
            troops = self:returnToTroopZone(unit, pickupZone)
        else
            troops = self:disembarkAll(unit)
        end
    end

    local inAir    = self:_isInAir(unit)
    local vehicles = CTLDVehicleSpawner.getInstance():unloadForScript(unit, vehicleTypes,
        not inAir and pickupZone or nil, inAir)
    vehicles = vehicles + CTLDCoreManager.getInstance():unloadAIStock(unit, vehicleTypes,
        not inAir and pickupZone ~= nil, inAir)
    return troops == true or vehicles > 0
end

--- Load a transport from a script, as v1 did: troops, then vehicles. For each, what stands nearby is taken first,
-- else it is created from the stock of the pickup zone the aircraft stands in.
-- The troops are the first template enabled for the aircraft's side.
-- @param unitName     string     DCS unit name
-- @param vehicleTypes table|nil  DCS types to load (nil: the first types of the aircraft's list)
-- @return boolean  true if anything was loaded
function CTLDTroopManager:loadTransport(unitName, vehicleTypes)
    local unit = Unit.getByName(unitName)
    if not unit or not unit:isExist() then
        ctld.utils.log("WARN", "CTLDTroopManager:loadTransport — unit not found: %s", tostring(unitName))
        return false
    end
    if self:_isInAir(unit) then
        ctld.utils.log("WARN", "CTLDTroopManager:loadTransport — '%s' is in the air", unitName)
        return false
    end
    local side = unit:getCoalition()
    local zone = CTLDZoneManager.getInstance():getTroopZoneForUnit(unitName)
    local pickup = zone and zone:hasPickup() and zone.active and (zone.coalition == 0 or zone.coalition == side)
        and zone or nil

    local troops = false
    if self:_findNearestDropped(unit, side) then
        troops = self:embarkFromField(unit) == true
    elseif pickup then
        for _, tmpl in ipairs(self._templates) do
            if not tmpl.disabled and (tmpl.side == nil or tmpl.side == side) then
                troops = self:embarkFromTroopZone(unit, pickup, tmpl)
                break
            end
        end
    else
        ctld.utils.log("WARN", "CTLDTroopManager:loadTransport — no troops nearby and no pickup zone for '%s'",
            unitName)
    end

    -- One stock of a zone counting groups pays for the whole load of vehicles, as in v1; a zone counting soldiers
    -- only has to have stock left.
    local function fromZone()
        if not pickup then return false end
        if pickup.countsGroups then return pickup:consumeStock(1) end
        return pickup.pickMaxStock == 0 or pickup.pickCurrentStock > 0
    end
    local vehicles = CTLDVehicleSpawner.getInstance():loadForScript(unit, vehicleTypes, fromZone, true)
    return troops or vehicles > 0
end

--- Unload a named AI transport (troops, else vehicles) when an enemy is detected within distance.
-- No-op for player-controlled units. Requires CTLDJTACDetector (LOS check).
-- @param unitName string  DCS unit name
-- @param distance number  detection radius in metres
-- @return boolean  true if troops were unloaded
function CTLDTroopManager:unloadInProximityToEnemy(unitName, distance)
    local unit = Unit.getByName(unitName)
    if not unit or not unit:isExist() then return false end
    local player = unit:getPlayerName()
    if player and player ~= "" then return false end  -- AI only
    local vs = CTLDVehicleSpawner.getInstance()
    local hasTroops = self:hasTroops(unitName)
    local core      = CTLDCoreManager.getInstance()
    if not hasTroops and #vs:findVirtualCarryVehicles(unit) == 0 and not core._aiTransportVehicle[unitName] then
        return false
    end
    local enemy = CTLDJTACDetector.findNearestVisibleEnemy(unit, "all", distance)
    if not enemy then return false end
    -- As in v1: the troops; the vehicles only when no troops are aboard.
    if hasTroops then return self:disembarkAll(unit) end
    local inAir = self:_isInAir(unit)
    local down  = vs:unloadForScript(unit, nil, nil, inAir)
    return down + core:unloadAIStock(unit, nil, false, inAir, true) > 0
end

--- Start a recurring watcher counting dropped groups in a zone, writing DCS flags.
-- Reschedules every 5 seconds. Call once from a DO SCRIPT trigger.
-- @param zoneName string          DCS trigger zone name
-- @param blueFlag number|string   flag for BLUE group count (nil = skip)
-- @param redFlag  number|string   flag for RED group count (nil = skip)
function CTLDTroopManager:startGroupCountWatcher(zoneName, blueFlag, redFlag)
    local trig = trigger.misc.getZone(zoneName)
    if not trig then
        ctld.utils.log("ERROR", "CTLDTroopManager:startGroupCountWatcher — zone not found: %s", tostring(zoneName))
        return
    end
    local center = { x = trig.point.x, y = trig.point.y, z = trig.point.z }
    local radius = trig.radius
    local self_ref = self
    local function _tick()
        local blueCount, redCount = 0, 0
        for _, name in ipairs(self_ref._droppedGroups[coalition.side.BLUE] or {}) do
            local g = Group.getByName(name)
            if g and g:isExist() and #g:getUnits() > 0 then
                local u = g:getUnit(1)
                if u and ctld.utils.getDistance("groupWatcher", u:getPoint(), center) <= radius then
                    blueCount = blueCount + 1
                end
            end
        end
        for _, name in ipairs(self_ref._droppedGroups[coalition.side.RED] or {}) do
            local g = Group.getByName(name)
            if g and g:isExist() and #g:getUnits() > 0 then
                local u = g:getUnit(1)
                if u and ctld.utils.getDistance("groupWatcher", u:getPoint(), center) <= radius then
                    redCount = redCount + 1
                end
            end
        end
        if blueFlag then trigger.action.setUserFlag(blueFlag, blueCount) end
        if redFlag  then trigger.action.setUserFlag(redFlag,  redCount)  end
        ctld.scheduler.schedule(function()
            self_ref:startGroupCountWatcher(zoneName, blueFlag, redFlag)
        end, nil, timer.getTime() + 5)
    end
    _tick()
end

--- Start a recurring watcher counting dropped units in a zone, writing DCS flags.
-- @param zoneName string          DCS trigger zone name
-- @param blueFlag number|string   flag for BLUE unit count (nil = skip)
-- @param redFlag  number|string   flag for RED unit count (nil = skip)
function CTLDTroopManager:startUnitCountWatcher(zoneName, blueFlag, redFlag)
    local trig = trigger.misc.getZone(zoneName)
    if not trig then
        ctld.utils.log("ERROR", "CTLDTroopManager:startUnitCountWatcher — zone not found: %s", tostring(zoneName))
        return
    end
    local center = { x = trig.point.x, y = trig.point.y, z = trig.point.z }
    local radius = trig.radius
    local self_ref = self
    local function _tick()
        local blueCount, redCount = 0, 0
        for _, name in ipairs(self_ref._droppedGroups[coalition.side.BLUE] or {}) do
            local g = Group.getByName(name)
            if g and g:isExist() then
                for _, u in ipairs(g:getUnits()) do
                    if u:isExist() and ctld.utils.getDistance("unitWatcher", u:getPoint(), center) <= radius then
                        blueCount = blueCount + 1
                    end
                end
            end
        end
        for _, name in ipairs(self_ref._droppedGroups[coalition.side.RED] or {}) do
            local g = Group.getByName(name)
            if g and g:isExist() then
                for _, u in ipairs(g:getUnits()) do
                    if u:isExist() and ctld.utils.getDistance("unitWatcher", u:getPoint(), center) <= radius then
                        redCount = redCount + 1
                    end
                end
            end
        end
        if blueFlag then trigger.action.setUserFlag(blueFlag, blueCount) end
        if redFlag  then trigger.action.setUserFlag(redFlag,  redCount)  end
        ctld.scheduler.schedule(function()
            self_ref:startUnitCountWatcher(zoneName, blueFlag, redFlag)
        end, nil, timer.getTime() + 5)
    end
    _tick()
end

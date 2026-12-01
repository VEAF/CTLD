---@diagnostic disable
-- CTLD_paraSim.lua
-- CTLDParaSim — the adapter to the ParaSimNative mod (ADR 0030), the animated troop parachute's provider. Everything
-- that knows the mod lives here: its global, its version, its readiness, the call that hands a group over, its descent
-- rate and its landing signal. The troop manager keeps everything that is CTLD's (unit names, JTAC, hold, messages,
-- events and the handling after landing). A change of ParaSim's contract changes only this module.
-- A concrete adapter, not a provider registry: there is one provider (REFACTOR-PARASIM-MODULE).
--
-- Contract: ParaSimNative 0.3.0, its docs/INTEGRATION.md.
-- ====================================================================================================

CTLDParaSim = {}

local MIN_VERSION = 3              -- major * 1000 + minor: 0.3
local DEFAULT_DESCENT_RATE = 4.3   -- m/s, fixed by DCS; used when the mod does not say

local function mod() return rawget(_G, "ParaSimNative") end

--- Forgets the positive readiness answer (tests and the live scenario).
function CTLDParaSim.reset()
    CTLDParaSim._ready = nil
end

--- True when ParaSimNative can take a drop: present, version 0.3 or more, and ready; else false and why.
-- Checked at drop time, never at load time: the mod's hook injects it at the end of the mission load, possibly after
-- CTLD started. A positive answer is kept for the mission; a negative one is not, so the next drop checks again.
-- @return boolean, string|nil
function CTLDParaSim.isReady()
    if CTLDParaSim._ready then return true end
    local P = mod()
    if not (P and P.dropGroup and P.ready) then return false, "ParaSimNative is not installed" end
    local major, minor = tostring(P.version):match("^(%d+)%.(%d+)")
    if not major or tonumber(major) * 1000 + tonumber(minor) < MIN_VERSION then
        return false, string.format("ParaSimNative %s found, 0.3 or later needed", tostring(P.version))
    end
    local ok, ready, why = pcall(P.ready)
    if not ok then return false, "ParaSimNative.ready() failed: " .. tostring(ready) end
    if not ready then return false, "ParaSimNative is not ready: " .. tostring(why) end
    CTLDParaSim._ready = true
    return true
end

--- The vertical speed under canopy, in m/s.
function CTLDParaSim.descentRate()
    local P = mod()
    return tonumber(P and P.DESCENT_RATE) or DEFAULT_DESCENT_RATE
end

--- Hands a group to ParaSimNative, which drops it from the aircraft and rebuilds it where its soldiers landed.
-- A mod that raises instead of answering is a refusal: it never stops the caller.
-- @param aircraftName  string
-- @param group         table  { name, countryId, units = { { type, name, besidePrevious }, ... } }
-- @param onGroupLanded function(landed), once, with landed = { group, units, points, lost, refused }: the rebuilt
--                      DCS group (nil if none), the names of its units, the landing point of each by unit name, and
--                      the numbers lost and refused
-- @return true, or false and the reason (as the mod gave it)
function CTLDParaSim.parachuteGroup(aircraftName, group, onGroupLanded)
    local P = mod()
    if not (P and P.dropGroup) then return false, "ParaSimNative is not installed" end
    local ok, handle, err = pcall(P.dropGroup, aircraftName, group, {
        onGroupLanded = function(result)
            result = result or {}
            onGroupLanded({
                group   = result.group,
                units   = result.units or {},
                points  = result.points or {},
                lost    = result.lost,
                refused = result.refused,
            })
        end,
    })
    if not ok then return false, handle end
    if not handle then return false, err end
    return true
end

---@diagnostic disable
-- @tier: auto
-- tests/dcs/noPlayer/scenario_aa_ai_zone_axis.lua
-- SCN-AA-AXIS — FEAT-AA-SYSTEM-TEMPLATES (maintainer, 2026-12-27): the defence axis of an AI drop-off zone.
--
-- Two drop-off zones, each with `aaAxis` in the CTLD configuration of the mission:
--   - one named by the ctld-tools naming convention (AIZ_<name>_<coa>_D_<mode>[_<axis>]), here AIZ_mt14_B_D_G, aaAxis 270;
--   - one with a free name, declared in ctld-tools only, here "LZ hawk east", aaAxis 90.
-- For each one the scenario delivers a HAWK the way an AI landing in the zone does (deliveryAxis, then spawnSystemAt)
-- and checks that the site faces the zone's axis: the first launcher (drawn at angle 0, heading 0) faces the map
-- heading of that magnetic axis, and the magnetic heading of the site is the zone's axis within 1 degree.
-- The engine never reads the zone name: both cases must behave the same.
--
-- Prerequisites (mission): the two DCS zones and their aiZones entries (isDropoff, aaAxis). ABORT otherwise.
-- The sites are spawned 1.5 km and 3 km north of each zone centre and destroyed at the end.

local TAG = "[SCN-AA-AXIS]"
local CASES = {
    { zone = "AIZ_mt14_B_D_G", axis = 270 },
    { zone = "LZ hawk east",   axis = 90  },
}

local pass, fail, reasons = 0, 0, {}
local function check(ok, what)
    if ok then pass = pass + 1 else fail = fail + 1; reasons[#reasons + 1] = what end
end
local function angleGap(a, b) return math.abs((a - b + 180) % 360 - 180) end

local result
local ok, err = pcall(function()
    if not (CTLDZoneManager and CTLDCrateAssemblyManager) then result = TAG .. " ABORT: CTLD not loaded" return end
    local zm  = CTLDZoneManager.getInstance()
    local aam = CTLDCrateAssemblyManager.getInstance()
    local spawned = {}

    for k, c in ipairs(CASES) do
        local zone = zm._troopZones[c.zone]
        if not zone then result = TAG .. " ABORT: zone '" .. c.zone .. "' not loaded" return end
        check(zone.aiAaAxis == c.axis, c.zone .. ": aiAaAxis " .. tostring(zone.aiAaAxis) .. " ~= " .. c.axis)

        local point = { x = zone.center.x + 1500 * k, y = 0, z = zone.center.z }
        point.y = land.getHeight({ x = point.x, y = point.z })
        local transport = { getPosition = function() return { x = { x = 1, y = 0, z = 0 }, p = point } end,
                            getPoint = function() return point end }
        local grid = CTLDCrateAssemblyManager.deliveryAxis(zone, transport, point)

        local before = {}
        for name in pairs(aam._completeSystems) do before[name] = true end
        check(aam:spawnSystemAt("HAWK AA System", point, coalition.side.BLUE, country.id.USA, grid) == true,
            c.zone .. ": spawnSystemAt failed")

        local group
        for name in pairs(aam._completeSystems) do
            if not before[name] then group = Group.getByName(name) end
        end
        check(group ~= nil, c.zone .. ": no new site")
        if group then
            spawned[#spawned + 1] = group
            local launcher
            for _, u in ipairs(group:getUnits()) do
                if u:getTypeName() == "Hawk ln" and not launcher then launcher = u end
            end
            check(launcher ~= nil, c.zone .. ": no launcher")
            if launcher then
                local pos = launcher:getPosition()
                local hdg = math.deg(math.atan2(pos.x.z, pos.x.x)) % 360
                check(angleGap(hdg, math.deg(grid)) < 2,
                    string.format("%s: launcher heading %.1f, expected map heading %.1f", c.zone, hdg, math.deg(grid)))
                local decl = ctld.utils.getMagneticDeclination(point)
                check(decl ~= nil, c.zone .. ": no magnetic declination")
                if decl then
                    local nc = ctld.utils.getNorthCorrectionInRadians("SCN-AA-AXIS", point)
                    local mag = math.deg(math.rad(hdg) + nc - decl) % 360
                    check(angleGap(mag, c.axis) < 1,
                        string.format("%s: magnetic heading %.1f, expected %d", c.zone, mag, c.axis))
                end
            end
        end
    end

    for _, g in ipairs(spawned) do
        aam._completeSystems[g:getName()] = nil
        g:destroy()
    end
end)

if not ok then result = TAG .. " FAIL: " .. tostring(err) end
if not result then
    result = fail == 0 and string.format("%s PASS %d/%d", TAG, pass, pass)
        or string.format("%s FAIL %d/%d: %s", TAG, fail, pass + fail, table.concat(reasons, "; "))
end
_SCN_AA_AXIS_RESULT = result
return result

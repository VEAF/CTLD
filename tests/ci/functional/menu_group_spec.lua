---@diagnostic disable
-- #430: F10 menus belong to the group. With several aircraft in one, each has its own root and its own commands.
describe("CTLD menu of a group with several aircraft", function()

    local pm, saved

    local function player(unitName)
        return { unitName = unitName, groupId = 7701, coalition = 2, isTransport = false }
    end

    local function rootOf(name)
        local menu = ctld.MenuManager:getInstance():getMenuByGroupId(7701)
        return menu and menu:_getNode({ name })
    end

    before_each(function()
        ctld.MenuManager._instance, CTLDPlayerManager._instance = nil, nil
        pm = CTLDPlayerManager.getInstance()
        saved = pm._menuSections
        pm._menuSections = { { key = "who", method = "build", order = 1, manager = {
            build = function(_, p, menu)
                menu:addCommand({ CTLDPlayerManager.menuRoot(p) }, "who", function() end, { unit = p.unitName })
            end } } }
    end)

    after_each(function()
        pm._menuSections = saved
        ctld.MenuManager._instance, CTLDPlayerManager._instance = nil, nil
    end)

    local function join(name)
        pm._players[name] = player(name)
        pm:buildMenu(pm._players[name])
    end

    it("keeps the plain root with one aircraft", function()
        join("Alpha")
        assert.is_not_nil(rootOf(ctld.tr("CTLD")))
    end)

    it("gives each aircraft its own root and commands, and goes back to one when the other leaves", function()
        join("Alpha")
        join("Bravo")
        local a, b = ctld.tr("CTLD") .. " - Alpha", ctld.tr("CTLD") .. " - Bravo"
        assert.is_not_nil(rootOf(a))
        assert.is_not_nil(rootOf(b))
        assert.is_nil(rootOf(ctld.tr("CTLD")))
        assert.equals("Alpha", rootOf(a).children[1].anyArgument.unit)
        assert.equals("Bravo", rootOf(b).children[1].anyArgument.unit)
        pm:_forgetPlayer("Bravo")
        assert.is_nil(rootOf(b))
        assert.equals("Alpha", rootOf(ctld.tr("CTLD")).children[1].anyArgument.unit)
    end)
end)

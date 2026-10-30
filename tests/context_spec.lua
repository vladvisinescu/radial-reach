local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Context = require "RadialReach/Context"
local player = F.player(0, {})
local worldObject = {}
F.prompts[0].available, F.prompts[0].objects = true, { worldObject }
local calls, builds, dispatch, menus = 0, 0, nil, {}
local function nativeAction(target, ...)
    calls = calls + 1
    dispatch = { target = target, count = select("#", ...), args = { ... } }
end
local function menu(options, children)
    local value = { options = options, instanceMap = children or {}, visible = true }
    function value:getSubMenu(index) return self.instanceMap[index] end
    function value:hideSelfAndChildren2()
        self.visible = false
        for _, child in pairs(self.instanceMap) do child:hideSelfAndChildren2() end
    end
    function value:removeFromUIManager() self.removed = true end
    return value
end
local function options()
    return {
        { name = "Inspect", onSelect = nativeAction, target = worldObject,
            param1 = "first", param3 = F.latest or "third", param10 = "tenth" },
        { name = "Locked", onSelect = nativeAction, notAvailable = true },
        { name = "Furniture", subOption = 1, notAvailable = F.parentDisabled },
        { name = "Native back", onSelect = nativeAction, isDefaultOption = true },
    }
end
ISContextMenu = {}
ISContextManager = { getInstance = function() return {
    createWorldMenu = function(playerNum, object, objects, x, y)
        assert(playerNum == 0 and object == nil and objects[1] == worldObject and x == 10 and y == 20)
        builds = builds + 1
        local current = F.options and F.options() or options()
        local child = menu({ { name = "Move", onSelect = nativeAction, target = worldObject } })
        local value = menu(current, { child })
        menus[#menus + 1] = value
        return value
    end,
} end }
setJoypadFocus = function() error("native-menu extraction must not take joypad focus") end

local entries = Context.entries(player)
assert(#entries == 3 and entries[1].label == "Inspect" and entries[2].enabled == false
    and entries[3].children[1].label == "Move", "native actions, disabled state and hierarchy must be preserved")
assert(entries[1].contextCommand == nativeAction and entries[1].contextTarget == "first",
    "context entries must retain callback identity for optional center-action ranking")
assert(calls == 0 and not menus[1].visible and menus[1].instanceMap[1].removed,
    "building the radial submenu must execute nothing and hide the native menus")
assert(not Context.prepare(player, entries[2]), "disabled native actions must fail revalidation")
F.latest = "updated"
assert(Context.prepare(player, entries[1]))
Context.execute(player, entries[1])
assert(calls == 1 and dispatch.target == worldObject and dispatch.count == 10
    and dispatch.args[1] == "first" and dispatch.args[2] == nil
    and dispatch.args[3] == "updated" and dispatch.args[10] == "tenth"
    and ISContextMenu.globalPlayerContext == 0,
    "native dispatch must use freshly rebuilt arguments, preserve nil positions and set player context")
Context.execute(player, entries[1])
assert(calls == 1, "a prepared native action must be consumed once")
assert(Context.prepare(player, entries[3].children[1]))
F.parentDisabled = true
assert(not Context.prepare(player, entries[3].children[1]),
    "a newly disabled ancestor must block an old nested selection")
F.parentDisabled = false
local before = builds
F.prompts[0].objects = { {} }
assert(not Context.prepare(player, entries[1]) and builds == before,
    "changing the nearby target must reject the old action before building or dispatching it")
F.prompts[0].objects = { worldObject }
F.options = function() return { { name = "Different action", onSelect = nativeAction } } end
assert(not Context.prepare(player, entries[1]), "reordered or replaced options must not dispatch the wrong action")
F.options = function()
    local result = {}
    for index = 1, 10 do result[index] = { name = "Action " .. index, onSelect = nativeAction, param1 = index } end
    return result
end
entries = Context.entries(player)
assert(#entries == 8 and entries[8].label == "More actions" and entries[8].navigation == "more"
    and #entries[8].children == 3,
    "large native menus must remain reachable through compact radial pages")
assert(Context.prepare(player, entries[8].children[1]))
Context.execute(player, entries[8].children[1])
assert(dispatch.args[1] == 8, "pagination must preserve the original native option path")
F.prompts[0].available = false
before = builds
assert(#Context.entries(player) == 0 and builds == before, "empty context must create no native popup")
print("[RadialReach test] native context submenus, disabled states, targets and callbacks passed")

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
        -- The real B42 builder clears placement state; capture must avoid it.
        if F.drag then F.drag[playerNum] = nil end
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
local cursor, otherCursor = {}, {}
F.drag = { [0] = cursor, [1] = otherCursor }
assert(#Context.entries(player) == 0 and not Context.prepare(player, entries[1])
    and builds == before and F.drag[0] == cursor and F.drag[1] == otherCursor,
    "collection and confirmation must preserve active placement cursors without building a native menu")
F.drag[0] = nil
assert(#Context.entries(player) > 0 and F.drag[1] == otherCursor,
    "another local player's cursor must not block collection or be cleared")
F.drag = nil
local replacementCalls = 0
F.options = function()
    local current = options()
    current[1].onSelect = function() replacementCalls = replacementCalls + 1 end
    return current
end
assert(not Context.prepare(player, entries[1]), "same-label callback substitution must fail")
Context.execute(player, entries[1])
assert(replacementCalls == 0, "failed revalidation must discard any prepared callback")
F.options = function()
    local current = options(); current[1].target = { identity = "replacement" }; return current
end
assert(not Context.prepare(player, entries[1]), "same-label receiver substitution must fail")
local objectArgument = assert(io.tmpfile()) -- actual Lua userdata, like an engine object
local originalArgument = objectArgument
F.options = function()
    local current = options(); current[1].param1 = objectArgument; return current
end
local objectEntry = Context.entries(player)[1]
objectArgument = assert(io.tmpfile())
assert(not Context.prepare(player, objectEntry), "same-label object-argument substitution must fail")
objectArgument:close(); originalArgument:close()
F.options = function()
    local current = options(); current[1].target = { player = player }
    current[1].param1 = { object = worldObject }; return current
end
local recordEntry = Context.entries(player)[1]
assert(Context.prepare(player, recordEntry), "equivalent rebuilt native Lua receiver/argument records must remain usable")
F.options = function()
    local current = options(); current[1].target = { player = player }
    current[1].param1 = { object = worldObject, replaced = true }; return current
end
assert(not Context.prepare(player, recordEntry), "changed Lua argument records must reject stale choices")
F.options = function()
    local current = options(); local record = { object = worldObject }; record.self = record
    current[1].param1 = record; return current
end
local cyclicEntry = Context.entries(player)[1]
assert(Context.prepare(player, cyclicEntry), "equivalent cyclic records must compare without recursing forever")
F.options = function()
    local current = options(); local record = {}; current[1].param1 = record
    for _ = 1, 12 do record.child = {}; record = record.child end
    return current
end
local deepEntry = Context.entries(player)[1]
assert(not Context.prepare(player, deepEntry), "unbounded argument records must fail closed")
F.options = nil
-- Preserve native stand-up dispatch while checking the wrapped action itself.
ISContextMenu.onGetUpAndThen = function(who, callback, receiver, ...)
    assert(who == player); return callback(receiver, ...)
end
local wrappedCommand, wrappedTarget = nativeAction, worldObject
F.options = function() return { { name = "Wrapped", onSelect = ISContextMenu.onGetUpAndThen,
    target = player, param1 = wrappedCommand, param2 = wrappedTarget, param3 = "wrapped" } } end
local wrapped = Context.entries(player)[1]
assert(Context.prepare(player, wrapped))
Context.execute(player, wrapped)
assert(dispatch.target == worldObject and dispatch.args[1] == "wrapped")
wrappedCommand = function() replacementCalls = replacementCalls + 1 end
assert(not Context.prepare(player, wrapped), "wrapped callback substitution must fail")
wrappedCommand, wrappedTarget = nativeAction, { identity = "replacement" }
assert(not Context.prepare(player, wrapped), "wrapped receiver substitution must fail")
F.options = nil
before = builds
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

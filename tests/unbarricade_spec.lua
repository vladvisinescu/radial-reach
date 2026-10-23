local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local player = F.player(0, {})
local CenterAction = require "RadialReach/CenterAction"
local Shortcuts = require "RadialReach/Shortcuts"
local Vehicle = require "RadialReach/Vehicle"
Vehicle.available = function() return false end

local function barricade(material)
    return { isMetal = function() return material == "metal" end,
        isMetalBar = function() return material == "bars" end,
        getNumPlanks = function(self) return self.empty and 0 or 2 end }
end
local function target(x)
    local square = { getX = function() return x end, getY = function() return 20 end,
        getZ = function() return 0 end }
    return { getSquare = function() return square end,
        getBarricadeForCharacter = function(self, who) assert(who == player); return self.barricade end }
end
local near, far = target(10), target(11)
near.barricade, far.barricade = barricade("wood"), barricade("wood")
F.prompts[0].available, F.prompts[0].objects = true, { near, far }
local calls, selected, nativeObjects = 0, near, { near, far }
local function native(worldobjects, object, playerNum)
    assert(worldobjects == nativeObjects and object == selected and playerNum == 0)
    calls = calls + 1
end
ISWorldObjectContextMenu.onUnbarricade = function(...) native(...) end
ISWorldObjectContextMenu.onUnbarricadeMetal = function(...) native(...) end
ISWorldObjectContextMenu.onUnbarricadeMetalBar = function(...) native(...) end
local command = ISWorldObjectContextMenu.onUnbarricade
local disabled, wrapped, extra = false, false, nil
ISContextMenu = { onGetUpAndThen = function(who, callback, receiver, ...)
    assert(who == player)
    callback(receiver, ...)
end }
ISContextManager = { getInstance = function() return {
    createWorldMenu = function()
        local option = { name = "Localized native label", onSelect = command, target = nativeObjects,
            param1 = selected, param2 = 0, notAvailable = disabled }
        if wrapped then
            option.onSelect, option.target = ISContextMenu.onGetUpAndThen, player
            option.param1, option.param2, option.param3, option.param4 = command, nativeObjects, selected, 0
        end
        local options = { option }
        if extra then options[#options + 1] = extra end
        return { options = options, hideSelfAndChildren2 = function() end }
    end,
} end }

local y, x = CenterAction.forOpening(player)
assert(y and y.kind == "unbarricade" and y.label == "Unbarricade" and y.hint == "Y: Confirm"
    and y.target == near and not x, "enabled native unbarricading belongs on the inner-circle Y shortcut")
assert(CenterAction.prepare(player, y))
CenterAction.execute(player, y)
CenterAction.execute(player, y)
assert(calls == 1, "Y must consume one freshly prepared native action")

disabled = true
assert(not CenterAction.forOpening(player), "native tool/eligibility failures must hide the Y action")
assert(not CenterAction.prepare(player, y), "losing native eligibility must block a stale Y action")
disabled = false
selected = far
assert(not CenterAction.prepare(player, y), "the same menu label must not retarget an old Y action")
selected = near
local original = near.barricade
near.barricade = nil
assert(not CenterAction.forOpening(player) and not CenterAction.prepare(player, y),
    "a missing player-facing barricade must hide the action and block stale dispatch")
near.barricade = barricade("wood")
assert(not CenterAction.prepare(player, y), "changing the facing side/barricade must invalidate the suggestion")
near.barricade = original
original.empty = true
assert(not CenterAction.forOpening(player) and not CenterAction.prepare(player, y),
    "a removed final plank must invalidate the suggestion")
original.empty = false
command = ISWorldObjectContextMenu.onUnbarricadeMetal
assert(not CenterAction.forOpening(player) and not CenterAction.prepare(player, y),
    "the native material callback must match the barricade")

for _, variant in ipairs({ { "metal", "onUnbarricadeMetal" }, { "bars", "onUnbarricadeMetalBar" },
    { "wood", "onUnbarricade" } }) do
    near.barricade, command, wrapped = barricade(variant[1]), ISWorldObjectContextMenu[variant[2]], true
    y = assert(CenterAction.forOpening(player))
    assert(y.kind == "unbarricade" and CenterAction.prepare(player, y))
    CenterAction.execute(player, y)
end
assert(calls == 4, "wood, metal sheets and bars must preserve native stand-up wrappers and arguments")
wrapped = false
extra = { name = "Far barricade", onSelect = command, target = nativeObjects, param1 = far, param2 = 0 }
y = assert(CenterAction.forOpening(player))
assert(y.target == near and not y.children, "unbarricading must use the nearest eligible native target")
extra.notAvailable = true
disabled = true
assert(not CenterAction.forOpening(player), "disabled nearby barricades must not qualify")
disabled, extra = false, nil

local window = target(10)
window.canClimbThrough = function() return true end
ISWorldObjectContextMenu.onClimbThroughWindow = function() end
extra = { name = "Climb", onSelect = ISWorldObjectContextMenu.onClimbThroughWindow,
    target = nativeObjects, param1 = window, param2 = 0 }
y = assert(CenterAction.forOpening(player))
assert(y.children and #y.children == 2 and y.hint == "Y: Choose action",
    "unbarricading must remain reachable beside other eligible Y actions")
near.barricade = nil
assert(Shortcuts.refresh(player, y) and #y.children == 1,
    "a stale barricade must disappear from a refreshed nearby-action chooser")
assert(calls == 4, "collecting and invalidating suggestions must not execute native actions")
print("[RadialReach test] Y unbarricade eligibility, materials, nearest targets and fresh native dispatch passed")

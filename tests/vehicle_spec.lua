local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local player = F.player(0, {})
local vehicle = {}
player.nearVehicle = vehicle
local menu = { slices = {}, sounds = {}, visible = false }
function menu:isReallyVisible() return self.visible end
function menu:clear() self.slices = {} end
function menu:addSlice(label, texture, callback, ...)
    self.slices[#self.slices + 1] = { text = label, texture = texture,
        command = { callback, ... } }
end
function menu:addToUIManager() self.shown = true end
getPlayerRadialMenu = function(index) assert(index == 0); return menu end
local realFocusCalls = 0
setJoypadFocus = function() realFocusCalls = realFocusCalls + 1 end
local nativeAdd = menu.addToUIManager
local nativeFocus = setJoypadFocus
local builds, calls, received = 0, 0, nil
local function action(target, first, second, third)
    calls = calls + 1
    received = { target = target, first = first, second = second, third = third }
end
ISVehicleMenu = {
    getVehicleToInteractWith = function(current) return current:getVehicle() or current.nearVehicle end,
    showRadialMenu = function(current)
        builds = builds + 1
        menu:clear()
        if F.failBuild then error("native build failed") end
        if F.many then
            for index = 1, 10 do menu:addSlice("Vehicle " .. index, nil, action, vehicle, index) end
        else
            menu:addSlice(F.label or "Start engine", nil, F.callback or action,
                vehicle, "fresh", nil, F.argument or "first")
            menu:addSlice("Unavailable", nil, nil, vehicle)
        end
        menu:addToUIManager()
        setJoypadFocus(current:getPlayerNum(), menu)
        menu.hideWhenButtonReleased = 99
        menu.sounds.undisplay = "VehicleClose"
    end,
}
local Vehicle = require "RadialReach/Vehicle"
assert(Vehicle.available(player))
local entries = Vehicle.entries(player)
assert(#entries == 2 and entries[1].enabled and not entries[2].enabled
    and entries[1].label == "Start engine" and not menu.shown and #menu.slices == 0,
    "native vehicle choices must appear inside our wheel without showing another radial")
assert(realFocusCalls == 0 and menu.addToUIManager == nativeAdd
    and setJoypadFocus == nativeFocus and menu.hideWhenButtonReleased == nil
    and menu.sounds.undisplay == nil,
    "native focus, UI and release hooks must be restored after capture")
assert(not Vehicle.prepare(player, entries[2]), "disabled native slices must not prepare")
F.argument = "updated"
assert(Vehicle.prepare(player, entries[1]))
Vehicle.execute(entries[1])
assert(calls == 1 and received.target == vehicle and received.first == "fresh"
    and received.second == nil and received.third == "updated",
    "vehicle dispatch must use the fresh native callback arguments")
Vehicle.execute(entries[1])
assert(calls == 1, "prepared vehicle actions must be consumed once")
player.nearVehicle = {}
local before = builds
assert(not Vehicle.prepare(player, entries[1]) and builds == before,
    "changing nearby vehicles must reject the stale action before rebuilding")
player.nearVehicle = vehicle
F.label = "Shut off"
assert(not Vehicle.prepare(player, entries[1]), "changed native choice labels must be rejected")
F.label = nil
F.callback = function() error("wrong action") end
assert(not Vehicle.prepare(player, entries[1]), "changed native callbacks must be rejected")
F.callback = nil
F.many = true
entries = Vehicle.entries(player)
assert(#entries == 8 and entries[8].label == "More vehicle actions"
    and #entries[8].children == 3 and entries[8].children[1].vehicleIndex == 8,
    "large vehicle radials must stay reachable through compact pages")
assert(Vehicle.prepare(player, entries[8].children[1]))
Vehicle.execute(entries[8].children[1])
assert(received.first == 8, "pagination must retain the original native slice index")
F.many = false
F.failBuild = true
local nativePrint, buildError = print, nil
print = function(message) buildError = message end
local failedEntries = Vehicle.entries(player)
print = nativePrint
assert(#failedEntries == 0 and menu.addToUIManager == nativeAdd
    and setJoypadFocus == nativeFocus and not menu.shown,
    "a native build error must restore the global and pooled menu hooks")
assert(buildError and buildError:find("Vehicle menu build failed", 1, true),
    "native build errors must be logged for diagnosis")
F.failBuild = false
player.nearVehicle = nil
assert(not Vehicle.available(player) and #Vehicle.entries(player) == 0,
    "Vehicle must disappear when no native target is available")
print("[RadialReach test] native vehicle choices, revalidation and focus passed")

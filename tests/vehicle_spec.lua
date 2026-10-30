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
            for index = 1, F.manyCount or 10 do menu:addSlice("Vehicle " .. index, nil, action, vehicle, index) end
        else
            menu:addSlice(F.label or "Start engine", nil, F.callback or action,
                vehicle, "fresh", nil, F.argument or "first")
            menu:addSlice("Unavailable", nil, nil, vehicle)
        end
        if F.includeHeadlights then menu:addSlice("Headlights", nil, ISVehicleMenu.onToggleHeadlights, current) end
        if F.includeShutOff then menu:addSlice("Turn off engine", nil, ISVehicleMenu.onShutOff, current) end
        if F.includeExit then menu:addSlice("Exit vehicle", nil, ISVehicleMenu.onExit, current) end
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
for _, count in ipairs({8, 9, 15, 16}) do
    F.manyCount = count
    local page, seen = Vehicle.entries(player), 0
    while page do
        assert(#page <= 8, "vehicle page limits must remain unchanged")
        local more
        for _, entry in ipairs(page) do
            if entry.children then
                assert(entry.navigation == "more", "every generated vehicle overflow must be explicitly marked")
                more = entry.children
            else
                seen = seen + 1
                assert(entry.vehicleIndex == seen, "overflow preserves the order and identity of native actions")
            end
        end
        if seen < count then assert(more, "overflow is required above the page limit") end
        page = more
    end
    assert(seen == count, "pagination must preserve every native choice at each boundary")
end
F.manyCount = nil
local exitCalls = 0
ISVehicleMenu.onExit = function(current) assert(current == player); exitCalls = exitCalls + 1 end
F.includeExit = true
player.vehicle = vehicle
entries = Vehicle.entries(player)
assert(entries[1].vehicleCommand == ISVehicleMenu.onExit and entries[1].vehicleIndex == 11,
    "Exit must occupy the top sector of the first page even when vanilla supplies it last")
local Session = require "RadialReach/Session"
local session = Session.new(entries, 0, 0)
Session.sample(session, 0, -1)
assert(Session.highlighted(session) == entries[1], "straight up must select Exit")
assert(Vehicle.prepare(player, entries[1]))
Vehicle.execute(entries[1])
assert(exitCalls == 1, "pinned Exit must retain the fresh native callback and player argument")
assert(entries[2].vehicleIndex == 1 and entries[8].children[1].vehicleIndex == 7,
    "pinning Exit must preserve the other native actions and their dispatch indices")
local shutOffCalls = 0
ISVehicleMenu.onShutOff = function(current) assert(current == player); shutOffCalls = shutOffCalls + 1 end
F.includeShutOff = true
entries = Vehicle.entries(player)
assert(entries[1].vehicleCommand == ISVehicleMenu.onExit
    and entries[2].vehicleCommand == ISVehicleMenu.onShutOff and entries[2].vehicleIndex == 11,
    "native engine shutoff must occupy the second clockwise slot after Exit before pagination")
session = Session.new(entries, 0, 0)
local angle = -math.pi / 2 + 2 * math.pi / #entries
Session.sample(session, math.cos(angle), math.sin(angle))
assert(Session.highlighted(session) == entries[2], "the sector clockwise from top must select shutoff")
assert(Vehicle.prepare(player, entries[2]))
Vehicle.execute(entries[2])
assert(shutOffCalls == 1, "pinned shutoff must dispatch vanilla with the fresh player argument")
local headlightsCalls = 0
ISVehicleMenu.onToggleHeadlights = function(current) assert(current == player); headlightsCalls = headlightsCalls + 1 end
F.includeHeadlights = true
entries = Vehicle.entries(player)
assert(entries[1].vehicleCommand == ISVehicleMenu.onExit
    and entries[2].vehicleCommand == ISVehicleMenu.onShutOff
    and entries[3].vehicleCommand == ISVehicleMenu.onToggleHeadlights,
    "the first three clockwise sectors must be Exit, Shut Off and headlights")
assert(Vehicle.prepare(player, entries[3]))
Vehicle.execute(entries[3])
assert(headlightsCalls == 1, "pinned headlights must retain vanilla's toggle callback")
CamperVanUIAPI = {
    hasCapability = function(name) return name == "dashboard.open" end,
    canOpenDashboard = function(current, target) return current == player and target == vehicle end,
    openDashboard = function() return true end,
}
local camperPage = Vehicle.entries(player)
assert(camperPage[4].action == "camperDashboard" and #camperPage == 8
    and camperPage[1].vehicleCommand == ISVehicleMenu.onExit
    and camperPage[2].vehicleCommand == ISVehicleMenu.onShutOff
    and camperPage[3].vehicleCommand == ISVehicleMenu.onToggleHeadlights,
    "dashboard must stay on page one after native anchors even with overflow")
local nativeCount = 0
local function checkNative(page)
    for _, entry in ipairs(page) do
        if entry.action == "vehicleOption" then
            assert(Vehicle.prepare(player, entry), "inserting the dashboard must preserve native dispatch indices")
            nativeCount = nativeCount + 1
        elseif entry.children then checkNative(entry.children) end
    end
end
checkNative(camperPage)
assert(nativeCount == 13, "all native vehicle choices remain reachable across pages")
CamperVanUIAPI = nil
F.includeHeadlights = false
assert(not Vehicle.prepare(player, entries[3]), "removed headlights must fail revalidation")
F.includeShutOff = false
assert(not Vehicle.prepare(player, entries[2]), "an engine state change removing shutoff must reject dispatch")
assert(Vehicle.entries(player)[2].vehicleIndex == 1,
    "no engine-off action should be fabricated when vanilla does not offer it")
F.includeExit = false
assert(not Vehicle.prepare(player, entries[1]), "a removed Exit action must never dispatch stale data")
player.vehicle = nil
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
vehicle.getScript = function() return {} end
local nameBuilds = builds
ISVehicleMenu.getVehicleDisplayName = function(target)
    assert(target == vehicle, "the hovered name must come from the native interact target")
    return F.vehicleName
end
F.vehicleName = "Chevalier Cossette"
assert(Vehicle.displayName(player) == F.vehicleName and builds == nameBuilds,
    "localized vehicle names must not build or display the native action radial")
F.vehicleName = "  "
assert(Vehicle.displayName(player) == nil, "empty names must retain the generic Vehicle label")
F.vehicleName = "Chevalier Cossette"
player.nearVehicle = nil
assert(not Vehicle.available(player) and #Vehicle.entries(player) == 0,
    "Vehicle must disappear when no native target is available")
assert(Vehicle.displayName(player) == nil, "a lost interact target must not retain a stale car name")
print("[RadialReach test] native vehicle choices, revalidation and focus passed")

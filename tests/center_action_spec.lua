local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local player = F.player(0, {})
local Context = require "RadialReach/Context"
local Vehicle = require "RadialReach/Vehicle"
local Providers = require "RadialReach/Providers"
local CenterAction = require "RadialReach/CenterAction"

local contextEntries, vehicleEntries = {}, {}
Context.entries = function() return contextEntries end
Vehicle.entries = function() return vehicleEntries end
Vehicle.available = function() return player.nearVehicle ~= nil end
ISVehicleMenu.showRadialMenu = function() end
local pryCommand = function() end
STA_PryOpen_ISContextMenu = { onPrySelect = pryCommand }
local door = {}
local pryEntry = { label = "Pry building door", action = "contextOption", enabled = true,
    contextCommand = pryCommand, contextKind = "World", contextCategory = "Building",
    contextTarget = door }
contextEntries = { { label = "Door", children = { pryEntry } } }
local candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "pryDoor" and candidate.target == door,
    "an enabled optional mod action on a locked door should become the center action")
local prepared, executed = 0, 0
local attachEntry
Providers.available = function(_, entry)
    prepared = prepared + 1
    return entry == pryEntry or entry == attachEntry
end
Providers.execute = function(_, entry)
    assert(entry == pryEntry or entry == attachEntry)
    executed = executed + 1
end
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(prepared == 1 and executed == 1, "pry must use the captured native option callback")
pryEntry.enabled = false
assert(not CenterAction.prepare(player, candidate), "a disabled pry option must fail revalidation")
pryEntry.enabled = true
STA_PryOpen_ISContextMenu = nil
assert(not CenterAction.pick(player), "no pry suggestion should remain when the optional mod is absent")
STA_PryOpen_ISContextMenu = { onPrySelect = pryCommand }
contextEntries = {}

local vehicle = { getBestSeat = function() return 0 end }
player.nearVehicle = vehicle
ISVehicleMenu.getVehicleToInteractWith = function() return player.nearVehicle end
local enterCalls = 0
ISVehicleMenu.onEnter = function(_, target, seat)
    assert(target == vehicle and seat == 0)
    enterCalls = enterCalls + 1
end
candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "enterVehicle", "a free seat should suggest direct car entry")
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(enterCalls == 1, "car entry should use vanilla's direct enter callback")
player.nearVehicle = nil
assert(not CenterAction.prepare(player, candidate), "moving away must invalidate a car entry")

player.nearVehicle = vehicle
ISVehicleMenu.onAttachTrailer = function() end
attachEntry = { label = "Attach trailer", action = "vehicleOption", enabled = true,
    vehicleCommand = ISVehicleMenu.onAttachTrailer, vehicleTarget = vehicle }
vehicleEntries = { attachEntry }
candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "attachTrailer" and candidate.entry == attachEntry,
    "a native towing option should outrank ordinary car entry")
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(executed == 2, "towing should dispatch through the native vehicle provider")
vehicleEntries = { attachEntry, { label = "Attach another trailer", action = "vehicleOption",
    enabled = true, vehicleCommand = ISVehicleMenu.onAttachTrailer, vehicleTarget = vehicle } }
assert(CenterAction.pick(player).kind == "enterVehicle",
    "multiple native towing choices must not be guessed by the center")
vehicleEntries = {}
player.nearVehicle = nil

local oven = { kind = "IsoStove", active = true, index = 1,
    getObjectIndex = function(self) return self.index end,
    getContainerCount = function() return 1 end,
    getContainerByIndex = function() return { isPowered = function() return true end } end,
    Activated = function(self) return self.active end }
F.prompts[0].available = true
F.prompts[0].objects = { oven }
candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "ovenOff", "an active nearby oven should suggest switching it off")
ISWorldObjectContextMenu = { onToggleStove = function(_, target, index)
    assert(target == oven and index == 0)
    oven.active = not oven.active
end }
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(not oven.active, "oven toggling should use the game's callback")
assert(not CenterAction.prepare(player, candidate), "an oven that changed state must invalidate the old label")

F.prompts[0].objects = {}
local square = { isOutside = function() return true end, getLightLevel = function() return 0.2 end }
player.getCurrentSquare = function() return square end
local flashlight = { canBeActivated = function() return true end,
    canEmitLight = function() return true end, isActivated = function() return false end,
    getLightStrength = function() return 0.8 end }
player.secondary = flashlight
candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "lightOn" and candidate.target == flashlight,
    "dark outdoors with an equipped inactive light should suggest switching it on")
local toggles = 0
ISDPadWheels = { onToggleLight = function(_, item) assert(item == flashlight); toggles = toggles + 1 end }
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(toggles == 1, "the native light action should perform the toggle")
square.getLightLevel = function() return 0.9 end
assert(not CenterAction.prepare(player, candidate), "daylight must invalidate the darkness suggestion")
print("[RadialReach test] center suggestions and native dispatch passed")

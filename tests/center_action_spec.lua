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

local driverDoor = { installed = true, locked = false, open = false }
function driverDoor:getInventoryItem() return self.installed end
function driverDoor:getDoor() return self end
function driverDoor:isOpen() return self.open end
function driverDoor:isLocked() return self.locked end
local passengerDoor = setmetatable({}, { __index = driverDoor })
local vehicle = { part = driverDoor, bestSeat = 0 }
function vehicle:getBestSeat() return self.bestSeat end
function vehicle:getUseablePart() return self.part end
function vehicle:getMaxPassengers() return 2 end
function vehicle:getPassengerDoor(seat) return seat == 0 and driverDoor or passengerDoor end
function vehicle:getPassengerDoor2(seat) return seat == 0 and self.secondaryDoor or nil end
function vehicle:isPassengerUseDoor2() return self.useSecondDoor or false end
function vehicle:isSeatInstalled(seat) return self.missingSeat ~= seat end
function vehicle:isSeatOccupied(seat) return self.occupiedSeat == seat end
function vehicle:isEnterBlocked() return self.blocked or false end
function vehicle:isEnterBlocked2() return self.blockedSecond or false end
function vehicle:canUnlockDoor() return self.unlockable or false end
function vehicle:isKeyIsOnDoor() return self.keyOnDoor or false end
player.nearVehicle = vehicle
ISVehicleMenu.getVehicleToInteractWith = function() return player.nearVehicle end
local enterCalls = 0
ISVehicleMenu.onEnter = function(_, target, seat)
    assert(target == vehicle and seat == 0)
    enterCalls = enterCalls + 1
end
candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "enterVehicle" and candidate.seat == 0
    and candidate.hint == "Y: Driver seat", "an accessible driver door should suggest direct driver-seat entry")
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(enterCalls == 1, "car entry should use vanilla's direct enter callback")
-- Availability is checked on open and again on confirm, without changing world state.
vehicle.bestSeat = 1
assert(CenterAction.pick(player).seat == 0,
    "the actual driver door must determine the seat rather than a different best-seat fallback")
vehicle.occupiedSeat = 0
assert(not CenterAction.pick(player) and not CenterAction.prepare(player, candidate),
    "an occupied driver seat must never silently substitute a passenger seat")
vehicle.bestSeat = 0
vehicle.occupiedSeat, vehicle.missingSeat = nil, 0
assert(not CenterAction.pick(player), "a removed driver seat must not be suggested")
vehicle.missingSeat, vehicle.blocked = nil, true
assert(not CenterAction.pick(player), "a blocked driver entrance must not be suggested")
vehicle.blocked, player.blockedMovement = false, true
assert(not CenterAction.pick(player), "movement restrictions must suppress car entry")
player.blockedMovement = false
driverDoor.locked = true
assert(not CenterAction.pick(player) and not CenterAction.prepare(player, candidate),
    "a newly locked door without a native unlock route must fail revalidation")
vehicle.unlockable = true
assert(CenterAction.pick(player).seat == 0 and CenterAction.prepare(player, candidate),
    "a closed locked door that vanilla can unlock remains enterable")
vehicle.unlockable, vehicle.keyOnDoor = false, true
assert(CenterAction.pick(player).seat == 0, "vanilla's key-in-door route must remain available")
vehicle.keyOnDoor, driverDoor.open = false, true
assert(CenterAction.pick(player).seat == 0, "an open door need not be unlocked to enter")
driverDoor.open, driverDoor.installed = false, false
assert(CenterAction.pick(player).seat == 0, "a removed door must not impose a stale lock restriction")
driverDoor.installed, driverDoor.locked = true, false
vehicle.part = {}
assert(not CenterAction.pick(player), "standing at a trunk must not offer driver-seat entry")
vehicle.part = driverDoor
vehicle.secondaryDoor = setmetatable({}, {__index = driverDoor})
vehicle.part, vehicle.useSecondDoor = vehicle.secondaryDoor, true
assert(CenterAction.pick(player).seat == 0)
vehicle.blockedSecond = true
assert(not CenterAction.pick(player), "secondary door entry must use its native blocked check")
vehicle.part, vehicle.useSecondDoor, vehicle.blockedSecond = driverDoor, false, false
local usableVehicle = player.getUseableVehicle
player.getUseableVehicle = function() return nil end
assert(not CenterAction.pick(player), "a merely nearby vehicle is insufficient without native usable access")
player.getUseableVehicle = usableVehicle
player.vehicle = vehicle
assert(not CenterAction.pick(player), "already seated players must not receive an enter suggestion")
player.vehicle = nil
assert(enterCalls == 1, "availability checks must not queue any entry actions")
player.nearVehicle = nil
assert(not CenterAction.prepare(player, candidate), "moving away must invalidate a car entry")

player.nearVehicle = vehicle
vehicle.part, vehicle.bestSeat = passengerDoor, 1
ISVehicleMenu.onAttachTrailer = function() end
attachEntry = { label = "Attach trailer", action = "vehicleOption", enabled = true,
    vehicleCommand = ISVehicleMenu.onAttachTrailer, vehicleTarget = vehicle }
vehicleEntries = { attachEntry }
candidate = CenterAction.pick(player)
assert(candidate and candidate.kind == "attachTrailer" and candidate.entry == attachEntry,
    "a native towing option should retain priority over ordinary passenger entry")
assert(CenterAction.prepare(player, candidate))
CenterAction.execute(player, candidate)
assert(executed == 2, "towing should dispatch through the native vehicle provider")
vehicle.part, vehicle.bestSeat = driverDoor, 0
assert(CenterAction.pick(player).kind == "enterVehicle" and CenterAction.pick(player).seat == 0,
    "an available driver door must prioritize entry over the general towing suggestion")
vehicle.part, vehicle.bestSeat = passengerDoor, 1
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

-- Both hints share one native collection per opening. Confirmation validates
-- only the chosen entry. Count providers rather than elapsed mock time.
STA_PryOpen_ISContextMenu = nil
player.secondary, player.nearVehicle = nil, vehicle
vehicle.part = {} -- no usable passenger door to override the nearby choices
local nearbySquare = { getX = function() return 10 end, getY = function() return 20 end,
    getZ = function() return 0 end }
player.getCurrentSquare = function() return nearbySquare end
local light = { getSquare = function() return nearbySquare end,
    canSwitchLight = function() return true end,
    isActivated = function(self) return self.active or false end }
local lightCommand, dismantleCommand = function() end, function() end
ISWorldObjectContextMenu.onToggleLight = lightCommand
ISDisassembleMenu = { disassemble = dismantleCommand }
Perks = { Electricity = 1, Woodwork = 2 }
ISMoveableDefinitions = { getInstance = function() return {
    getScrapDefinition = function() return { perk = Perks.Electricity } end } end }
local scrap = { object = { getSquare = function() return nearbySquare end },
    moveProps = { material = "Electronics", scrapUseTool = true },
    resultScrap = { canScrap = true, haveTool = true, haveTool2 = true } }
contextEntries = {
    { label = "Light", action = "contextOption", contextDescription = {
        command = lightCommand, args = { light } } },
    { label = "Radio", action = "contextOption", contextDescription = {
        command = dismantleCommand, args = { scrap } } },
}
local contextBuilds, vehicleBuilds = 0, 0
Context.entries = function(_, surrounding)
    assert(surrounding)
    contextBuilds = contextBuilds + 1
    return contextEntries
end
Vehicle.entries = function() vehicleBuilds = vehicleBuilds + 1; return {} end
local y, x = CenterAction.forOpening(player)
assert(y and y.kind == "toggleLight" and x and x.kind == "dismantle",
    "sharing collection must retain independent Y and X choices")
assert(contextBuilds == 1 and vehicleBuilds == 1,
    "opening must build nearby context and vehicle choices only once for both hints")
local validations = 0
Providers.available = function(_, entry)
    validations = validations + 1
    return entry.contextValidate(entry.contextDescription)
end
light.active = true
assert(not CenterAction.prepare(player, y) and contextBuilds == 1 and vehicleBuilds == 1
    and validations == 1,
    "confirmation must validate the chosen toggle without recollecting other choices")
contextEntries = {}
y, x = CenterAction.forOpening(player)
assert(not y and not x and contextBuilds == 2 and vehicleBuilds == 2,
    "another opening must refresh, reusing its vehicle capture even without shortcuts")
player.vehicle = vehicle
y, x = CenterAction.forOpening(player)
assert(not y and not x and contextBuilds == 2 and vehicleBuilds == 2,
    "seated opening must not build native menus for unavailable on-foot suggestions")
player.vehicle = nil
print("[RadialReach test] center suggestions and native dispatch passed")

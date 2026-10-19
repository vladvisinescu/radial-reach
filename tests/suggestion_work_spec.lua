local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local player = F.player(0, {})
local Vehicle = require "RadialReach/Vehicle"
local nativeVehicleEntries = Vehicle.entries
local CenterAction = require "RadialReach/CenterAction"
local square = player:getCurrentSquare()
local light = { getSquare = function() return square end,
    canSwitchLight = function() return true end,
    isActivated = function(self) return self.active or false end }
F.prompts[0].available, F.prompts[0].objects = true, { light }
local worldBuilds, vehicleBuilds, calls, received = 0, 0, 0, nil
local function toggle(_, target, argument)
    assert(target == light)
    calls, received = calls + 1, argument
end
ISWorldObjectContextMenu.onToggleLight = toggle
local pryCommand = function() calls = calls + 1 end
local pryMode, disabled, replaced, argument = false, false, false, "opening"
ISContextMenu = {}
ISContextManager = { getInstance = function() return {
    createWorldMenu = function()
        worldBuilds = worldBuilds + 1
        local option = { name = pryMode and "Pry door" or "Toggle light",
            onSelect = replaced and function() error("wrong callback") end or (pryMode and pryCommand or toggle),
            target = player, param1 = light, param2 = pryMode and "Building" or argument,
            param3 = pryMode and "World" or nil, notAvailable = disabled }
        return { options = { option }, hideSelfAndChildren2 = function() end }
    end,
} end }
ISVehicleMenu.showRadialMenu = function() end
Vehicle.available = function() return true end
Vehicle.entries = function() vehicleBuilds = vehicleBuilds + 1; return {} end
local y = CenterAction.forOpening(player)
assert(y and y.kind == "toggleLight" and worldBuilds == 1 and vehicleBuilds == 1)
argument = "confirmation"
assert(CenterAction.prepare(player, y))
assert(worldBuilds == 2 and vehicleBuilds == 1,
    "a single world shortcut must rebuild only its native menu once on confirmation")
CenterAction.execute(player, y)
CenterAction.execute(player, y)
assert(calls == 1 and received == "confirmation", "dispatch must consume fresh native arguments once")
light.active = true
assert(not CenterAction.prepare(player, y), "changed toggle intent must still reject the old suggestion")
light.active, disabled = false, true
assert(not CenterAction.prepare(player, y), "a newly unavailable native option must remain blocked")
disabled = false
local before = worldBuilds
F.prompts[0].objects = { {} }
assert(not CenterAction.prepare(player, y) and worldBuilds == before,
    "changed nearby objects must reject stale actions before rebuilding")
F.prompts[0].objects = { light }
player.dead = true
assert(not CenterAction.prepare(player, y), "dead players must not dispatch shortcuts")
player.dead = false

-- With no optional eligibility helper, reuse the already captured native pry option.
pryMode = true
STA_PryOpen_ISContextMenu = { onPrySelect = pryCommand }
STA_PryOpen_Utils = nil
before = worldBuilds
local vehicleBefore = vehicleBuilds
y = CenterAction.forOpening(player)
assert(y and y.kind == "pryDoor" and worldBuilds == before + 1 and vehicleBuilds == vehicleBefore + 1,
    "fallback pry classification must reuse the opening's world and vehicle collections")
before, vehicleBefore = worldBuilds, vehicleBuilds
assert(CenterAction.prepare(player, y) and worldBuilds == before + 1 and vehicleBuilds == vehicleBefore,
    "fallback pry confirmation must validate only the selected native world option")
replaced = true
assert(not CenterAction.prepare(player, y), "a replacement callback under the same label must not dispatch")
replaced = false
local oldLight = light
light = { getSquare = function() return square end }
assert(not CenterAction.prepare(player, y), "a changed pry target under the same label must not dispatch")
light = oldLight
-- Direct suggestions recheck their own world state without collecting menus.
STA_PryOpen_ISContextMenu = nil
local oven = { kind = "IsoStove", active = true,
    getObjectIndex = function() return 1 end, getContainerCount = function() return 1 end,
    getContainerByIndex = function() return { isPowered = function() return true end } end,
    Activated = function(self) return self.active end }
F.prompts[0].objects = { oven }
local ovenChoice = { kind = "ovenOff", target = oven }
before, vehicleBefore = worldBuilds, vehicleBuilds
assert(CenterAction.prepare(player, ovenChoice))
oven.active = false
assert(not CenterAction.prepare(player, ovenChoice))
assert(worldBuilds == before and vehicleBuilds == vehicleBefore,
    "oven confirmation must check current state without building any menus")
local flashlight = { canBeActivated = function() return true end,
    canEmitLight = function() return true end, isActivated = function() return false end,
    getLightStrength = function() return 1 end }
player.getCurrentSquare = function() return {
    isOutside = function() return true end, getLightLevel = function() return 0.1 end } end
player.secondary = flashlight
local lightChoice = { kind = "lightOn", target = flashlight }
assert(CenterAction.prepare(player, lightChoice))
player.secondary = nil
assert(not CenterAction.prepare(player, lightChoice), "a dropped light must invalidate the suggestion")
assert(worldBuilds == before and vehicleBuilds == vehicleBefore,
    "held-light confirmation must not build any menus")
-- A vehicle shortcut also confirms with one native capture and no world scan.
player.getCurrentSquare = function() return square end
F.prompts[0].objects = {}
local car = { getSquare = function() return square end }
local part = { getVehicle = function() return car end }
player.nearVehicle = car
local fuelCalls = 0
local function siphon(who, chosen)
    assert(who == player and chosen == part)
    fuelCalls = fuelCalls + 1
end
ISVehiclePartMenu = { onTakeGasoline = siphon }
local radial = { slices = {}, isReallyVisible = function() return false end,
    addToUIManager = function() end, clear = function(self) self.slices = {} end }
getPlayerRadialMenu = function() return radial end
ISVehicleMenu.showRadialMenu = function()
    vehicleBuilds = vehicleBuilds + 1
    radial.slices = { { text = "Siphon", command = { siphon, player, part } } }
end
Vehicle.entries = nativeVehicleEntries
before, vehicleBefore = worldBuilds, vehicleBuilds
y = CenterAction.forOpening(player)
assert(y and y.kind == "siphonGas" and vehicleBuilds == vehicleBefore + 1)
assert(CenterAction.prepare(player, y) and worldBuilds == before
    and vehicleBuilds == vehicleBefore + 2,
    "a vehicle shortcut must confirm with one native capture and no world collection")
CenterAction.execute(player, y)
assert(fuelCalls == 1)
player.nearVehicle = {}
vehicleBefore = vehicleBuilds
assert(not CenterAction.prepare(player, y) and vehicleBuilds == vehicleBefore,
    "a changed vehicle target must reject the old suggestion before native capture")
print("[RadialReach test] bounded suggestion menu builds and fresh native validation passed")

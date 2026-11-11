local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local player = F.player(0, {})
local Context = require "RadialReach/Context"
local Vehicle = require "RadialReach/Vehicle"
local Inventory = require "RadialReach/Inventory"
local Shortcuts = require "RadialReach/Shortcuts"
local function object(x)
    local square = { getX = function() return x or 10 end,
        getY = function() return 20 end, getZ = function() return 0 end }
    return { getSquare = function() return square end }
end
local function callback() return function() end end
ISWorldObjectContextMenu = { onClimbThroughWindow = callback(), onToggleLight = callback(),
    onActivateGenerator = callback(), onTakeWater = callback() }
ISDisassembleMenu = { disassemble = callback() }
ISVehiclePartMenu = { onTakeFuelNew = callback(), onTakeGasoline = callback(), onPumpGasoline = callback() }
Perks = { Electricity = 1, Woodwork = 2, MetalWelding = 3 }
ISMoveableDefinitions = { getInstance = function() return {
    getScrapDefinition = function(material) return { perk = material } end } end }
local entries = {}
Context.entries = function(_, surrounding) assert(surrounding); return entries end
Vehicle.available = function() return false end
local function entry(name, command, receiver, ...)
    return { label = name, enabled = true, action = "contextOption",
        contextDescription = { command = command, receiver = receiver, args = { ... } } }
end
local function scrap(name, perk, x, tools)
    local data = { object = object(x), moveProps = { material = perk, scrapUseTool = true },
        resultScrap = { canScrap = tools ~= false, haveTool = tools ~= false, haveTool2 = tools ~= false } }
    return entry(name, ISDisassembleMenu.disassemble, player, data), data
end
local fridge, fridgeData = scrap("Fridge", Perks.Electricity, 10)
local chair, chairData = scrap("Chair", Perks.Woodwork, 11)
fridgeData.moveProps.spriteName = "appliances_refrigeration_01_2"
function fridgeData.moveProps:getFaces()
    return { N = self.spriteName, E = "appliances_refrigeration_01_1", S = "appliances_refrigeration_01_0" }
end
chairData.moveProps.spriteName = "furniture_seating_indoor_01_0"
local nativeChairIcon = { path = "native-chair-icon" }
chair.texture = nativeChairIcon
local metal = scrap("Metal fence", Perks.MetalWelding, 10)
local missing = scrap("Missing saw", Perks.Woodwork, 10, false)
local disabled = scrap("Disabled parent", Perks.Woodwork, 10)
entries = { fridge, chair, metal, missing, { enabled = false, children = { disabled } } }
local collected = Shortcuts.collect(player)
assert(#collected == 2, "only enabled, tool-ready electrical and carpentry objects qualify")
assert(not Shortcuts.pick(player), "dismantling must never leak onto Y")
local x = Shortcuts.pick(player, nil, true)
assert(x.children and #x.children == 2 and x.hint == "X: Choose item")
assert(x.children[1].label == "Fridge" and x.children[2].label == "Chair")
assert(x.children[1].texture.path == "appliances_refrigeration_01_1",
    "a north-facing fridge uses the east-facing sprite in the wheel")
assert(fridgeData.moveProps.spriteName == "appliances_refrigeration_01_2"
    and x.choices[1].target == fridgeData.object, "icon orientation only affects artwork")
assert(x.children[2].texture == nativeChairIcon, "a supplied icon takes precedence")
local originalGetTexture = getTexture
getTexture = function(path)
    if path ~= "appliances_refrigeration_01_1" then return originalGetTexture(path) end
end
entries[1] = entry("Fridge", ISDisassembleMenu.disassemble, player, fridgeData)
assert(Shortcuts.refresh(player, x) and x.children[1].texture.path == "appliances_refrigeration_01_0",
    "the south-facing sprite is used when east artwork is unavailable")
getTexture = originalGetTexture
fridgeData.resultScrap.haveTool2 = false
assert(not fridge.contextValidate(fridge.contextDescription), "losing a tool invalidates native dispatch")
entries = { fridge, entry("Chair", ISDisassembleMenu.disassemble, player, chairData) }
assert(Shortcuts.refresh(player, x) and #x.children == 1 and x.children[1].label == "Chair")
assert(x.children[1].texture.path == chairData.moveProps.spriteName,
    "rebuilt native entries retain target artwork")
getTexture = function() return nil end
entries[2].texture = nil
assert(Shortcuts.refresh(player, x) and not x.children[1].texture and x.children[1].displayLabel == "Chair",
    "a missing sprite leaves the target selectable by its name")
getTexture = originalGetTexture
chairData.resultScrap.canScrap = false
assert(not Shortcuts.refresh(player, x), "no stale dismantle choices remain")

local couch, couchData = scrap("Red Comfy Couch", Perks.Woodwork, 10)
local northCouch, eastCouch, eastCouchEnd =
    "furniture_seating_indoor_01_6", "furniture_seating_indoor_01_3", "furniture_seating_indoor_01_2"
local couchGrid = {
    getWidth = function() return 1 end,
    getHeight = function() return 2 end,
    getLevels = function() return 1 end,
    getSprite = function(_, x, y, z)
        assert(x == 0 and z == 0)
        return { getName = function() return y == 0 and eastCouch or eastCouchEnd end }
    end,
}
couchData.moveProps.spriteName = northCouch
couchData.moveProps.sprite = { getSpriteGrid = function() return {} end }
function couchData.moveProps:getFaces() return { E = eastCouch } end
getSprite = function(name)
    assert(name == eastCouch)
    return { getName = function() return name end, getSpriteGrid = function() return couchGrid end }
end
IsoUtils = {
    XToScreen = function(x, y) return (x - y) * 64 end,
    YToScreen = function(x, y) return (x + y) * 32 end,
}
getTexture = function(path)
    return { path = path,
        getOffsetX = function() return 10 end, getOffsetY = function() return 100 end,
        getWidth = function() return 100 end, getHeight = function() return 80 end }
end
entries = { couch }
local single = Shortcuts.pick(player, nil, true)
local preview = single.entry.dismantlePreview
assert(single.target == couchData.object and #preview.parts == 2
    and preview.parts[1].texture.path == eastCouch and preview.parts[2].texture.path == eastCouchEnd,
    "a north-facing world couch uses both tiles from the east-facing grid")
assert(preview.width == 164 and preview.height == 112, "tile offsets contribute to the combined bounds")
getTexture = originalGetTexture

local near, far = object(10), object(11)
for _, light in ipairs({ near, far }) do
    light.canSwitchLight = function(self) return not self.unavailable end
    light.isActivated = function(self) return self.active or false end
end
entries = { entry("Far light", ISWorldObjectContextMenu.onToggleLight, {}, far, 0),
    entry("Near light", ISWorldObjectContextMenu.onToggleLight, {}, near, 0) }
local y = Shortcuts.pick(player)
assert(y.target == near and not y.children, "Y chooses the nearest eligible light")
local window = object(10)
window.canClimbThrough = function(self, who) assert(who == player); return self.open end
entries = { entry("Window", ISWorldObjectContextMenu.onClimbThroughWindow, {}, window, 0) }
assert(not Shortcuts.pick(player))
window.open = true
assert(Shortcuts.pick(player).kind == "climbWindow")
window.open = false
assert(not entries[1].contextValidate(entries[1].contextDescription))
local generator = object(10)
generator.isActivated = function() return false end
generator.getFuel = function(self) return self.fuel or 0 end
generator.getCondition = function() return 100 end
generator.isConnected = function(self) return self.connected end
entries = { entry("Generator", ISWorldObjectContextMenu.onActivateGenerator, {}, true, generator, 0) }
assert(not Shortcuts.pick(player))
generator.fuel, generator.connected = 30, true
assert(Shortcuts.pick(player).kind == "toggleGenerator")
generator.connected = false
assert(not Shortcuts.pick(player))

local carried = {}
Inventory.get = function() return { items = carried } end
local function vessel(category)
    local fluid = { getFreeCapacity = function(self) return self.full and 0 or 1 end,
        isInputLocked = function(self) return self.locked end,
        isEmpty = function(self) return not self.nonempty end,
        isWaterOnlySource = function(self) return self.water end }
    local item = { getDisplayCategory = function() return category end,
        getFluidContainer = function() return fluid end, getDisplayName = function() return category end }
    carried[item] = true
    return item, fluid
end
local bottle, fluid = vessel("Water")
local canteen = vessel("WaterContainer")
local pot = vessel("Cooking")
local source = object(10)
entries = {}
for _, item in ipairs({ bottle, canteen, pot }) do
    entries[#entries + 1] = entry("Fill " .. item:getDisplayName(), ISWorldObjectContextMenu.onTakeWater, {}, source, nil, item, 0)
end
entries[#entries + 1] = entry("Fill All", ISWorldObjectContextMenu.onTakeWater, {}, source, { bottle, pot }, nil, 0)
assert(#Shortcuts.collect(player) == 2, "only individual dedicated water containers qualify")
fluid.nonempty = true
assert(#Shortcuts.collect(player) == 1, "mixed or nonwater contents are excluded")
fluid.nonempty, fluid.locked = false, true
assert(#Shortcuts.collect(player) == 1)
fluid.locked, fluid.full = false, true
assert(#Shortcuts.collect(player) == 1)
carried[canteen] = nil
assert(not Shortcuts.pick(player), "containers must still be carried")

local car, pump = object(10), object(11)
pump.getPipedFuelAmount = function(self) return self.empty and 0 or 30 end
local part = { getVehicle = function() return car end }
ISVehiclePartMenu.getNearbyFuelPump = function() return pump end
entries = { entry("Pump", ISVehiclePartMenu.onPumpGasoline, player, part) }
assert(Shortcuts.pick(player).kind == "refuelPump")
pump.empty = true
assert(not Shortcuts.pick(player))
entries = { entry("Siphon", ISVehiclePartMenu.onTakeGasoline, player, part) }
assert(Shortcuts.pick(player).kind == "siphonGas")
entries[1].enabled = false
assert(not Shortcuts.pick(player), "native missing hose, container, power or engine checks cannot be bypassed")

STA_PryOpen_ISContextMenu = { onPrySelect = callback() }
STA_PryOpen_Utils = { getTargetCategory = function() return "Any supported category" end,
    isCategoryEnabled = function() return true end, findUsableCrowbar = function() return true end,
    meetsStrengthRequirement = function() return true end, isLockedWorldObject = function() return true end,
    isBarricadedForPlayer = function() return false end }
entries = { entry("Pry", STA_PryOpen_ISContextMenu.onPrySelect, { type = "world", obj = object(10), player = player }) }
assert(Shortcuts.pick(player).kind == "pry", "use the optional mod's categories without a hardcoded subset")
STA_PryOpen_Utils.meetsStrengthRequirement = function() return false end
assert(not Shortcuts.pick(player))
STA_PryOpen_ISContextMenu = nil
assert(not Shortcuts.pick(player))

ISContextMenu = { onGetUpAndThen = callback() }
local raw = { onSelect = ISContextMenu.onGetUpAndThen, target = {},
    param1 = ISWorldObjectContextMenu.onClimbThroughWindow, param2 = {}, param3 = window, param4 = 0 }
local decoded = Context.describe(raw)
assert(decoded.command == raw.param1 and decoded.receiver == raw.param2 and decoded.args[1] == window
    and decoded.args[2] == 0, "classify stand-up wrappers without changing native dispatch")
print("[RadialReach test] X dismantle filtering, Y targets, tools, water, fuel and optional pry eligibility passed")

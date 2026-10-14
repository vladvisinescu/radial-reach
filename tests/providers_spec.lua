local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Providers = require "RadialReach/Providers"
local rifle = F.item("Base.Rifle", "HandWeapon")
local pistol = F.item("Base.Pistol", "HandWeapon")
local hammer = F.item("Base.Hammer", "HandWeapon", "ToolWeapon")
local extra = F.item("Base.ExtraWeapon", "HandWeapon")
local apple = F.item("Base.Apple", "Food")
local player = F.player(0, { rifle, pistol, hammer, extra, apple })
local hotbar = F.hotbars[0]
hotbar.attachedItems = { [1] = rifle, [3] = pistol, [2] = hammer }
F.prompts[0].available = true
local entries = Providers.build(player, 100)
assert(entries[1].item == rifle and entries[3].item == pistol
    and entries[2].item == hammer and entries[11].enabled == false,
    "numbered hotbar slots must keep fixed positions with empty sectors left in place")
assert(entries[1].action == "equipment" and not entries[1].children
    and entries[2].action == "equipment" and not entries[2].children,
    "each hotbar item must expose its default action directly")
assert(entries[6].label == "Food" and entries[7].action == "context" and entries[7].enabled,
    "food and context gateways must occupy fixed lower sectors")
assert(entries[4].placeholder == "Slot 4" and entries[5].placeholder == "Slot 5"
    and entries[6].placeholder == "Food" and entries[7].placeholder == "Actions"
    and entries[8].placeholder == "Vehicle", "fixed sectors must explain empty positions")
local options = PZAPI.ModOptions.Dict.RadialReach
assert(options and #PZAPI.ModOptions.Data == 1
    and options.dict.FoodSector.value and options.dict.ContextSector.value
    and options.dict.VehicleSector.value,
    "Radial Reach must register three enabled native Mod Options")
for _, hidden in ipairs({ "FoodSector", "ContextSector", "VehicleSector" }) do
    options.dict[hidden]:setValue(false)
    local compact = Providers.build(player, 100)
    assert(#compact == 11 and compact[1].item == rifle
        and compact[9].placeholder == "Slot 8"
        and compact[10].placeholder == "Slot 7"
        and compact[11].placeholder == "Slot 6",
        "removing any one category must give its slice to the remaining sectors")
    for _, entry in ipairs(compact) do
        assert(entry.action ~= ({ FoodSector = "food", ContextSector = "context",
            VehicleSector = "vehicle" })[hidden]
            and entry.placeholder ~= ({ FoodSector = "Food", ContextSector = "Actions",
                VehicleSector = "Vehicle" })[hidden],
            "a hidden category must leave no reserved placeholder")
    end
    options.dict[hidden]:setValue(true)
end
options.dict.FoodSector:setValue(false)
options.dict.ContextSector:setValue(false)
options.dict.VehicleSector:setValue(false)
local equipmentOnly = Providers.build(player, 100)
assert(#equipmentOnly == 9 and equipmentOnly[1].item == rifle
    and equipmentOnly[6].placeholder == "Slot 9",
    "turning off all three categories must leave nine evenly spaced hotbar sectors")
options.dict.FoodSector:setValue(true)
options.dict.ContextSector:setValue(true)
options.dict.VehicleSector:setValue(true)
for _, entry in ipairs(entries) do
    assert(entry.item ~= extra and (not entry.children or not entry.children[1] or entry.children[1].item ~= extra),
        "unassigned equippable inventory must not populate the equipment wheel")
end
local equip = entries[3]
assert(Providers.available(player, equip, 100))
hotbar.allowed = false
assert(not Providers.available(player, equip, 100)
    and Providers.build(player, 100)[3].enabled ~= false,
    "native busy states must prevent equipping without freezing the saved shortcut")
Providers.execute(player, equip)
assert(hotbar.activations == 0, "the native busy gate must still reject action dispatch")
local busyEntry = Providers.build(player, 100)[3]
hotbar.allowed = true
assert(Providers.available(player, busyEntry, 101),
    "an equipment leaf built while busy must become available when the native action finishes")
Providers.execute(player, equip)
assert(hotbar.activations == 1 and hotbar.activatedSlot == 3
    and hotbar.equips == 1 and hotbar.equipped == pistol
    and hotbar.attachedItems[3] == pistol,
    "equipment confirmation must activate its native slot without altering assignments")
local flashlight = F.item("Base.Flashlight", "InventoryItem", "Light")
flashlight.activatable = true
table.insert(player.inventory.values, flashlight)
hotbar.attachedItems[4] = flashlight
local lightEntry = Providers.build(player, 110)[4]
assert(Providers.available(player, lightEntry, 110),
    "an attached activatable light must be available in its radial sector")
Providers.execute(player, lightEntry)
assert(flashlight.activated and hotbar.activatedSlot == 4 and hotbar.equips == 1,
    "the flashlight slot must toggle on without equipping the light")
Providers.execute(player, lightEntry)
assert(not flashlight.activated and hotbar.equips == 1,
    "the same radial sector must toggle the flashlight off")
hotbar.attachedItems[4] = nil
Providers.execute(player, lightEntry)
assert(hotbar.activations == 3 and not flashlight.activated,
    "dispatch must ignore a hotbar slot whose assignment changed")
hotbar.attachedItems[6] = extra
local extraEntries = Providers.build(player, 120)
assert(extraEntries[1].item == rifle and extraEntries[12].item == extra
    and not extraEntries[1].children and not extraEntries[12].children,
    "another weapon slot must have its own direct sector")
hotbar.attachedItems[10] = extra
extraEntries = Providers.build(player, 120)
assert(extraEntries[13].item == extra and not extraEntries[13].children,
    "additional modded hotbar slots must remain directly accessible")
hotbar.attachedItems[10] = nil
player.vehicle = {}
entries = Providers.build(player, 121)
assert(entries[1].enabled == false and entries[6].enabled == false
    and entries[7].enabled == false and entries[8].enabled,
    "a seated player must see only Vehicle as an active lower shortcut")
player.vehicle = nil
hotbar.attachedItems[6] = nil
hotbar.attachedItems[1] = nil
entries = Providers.build(player, 150)
assert(entries[3].item == pistol and entries[1].enabled == false,
    "removing a shortcut must not shift the other equipment sectors")
hotbar.attachedItems[3] = nil
assert(not Providers.available(player, equip, 150), "a stale or missing hotbar item must fail revalidation")
F.prompts[0].available = false
assert(not Providers.available(player, entries[7], 200), "context availability must be rechecked at confirmation")
local food = entries[6].children[1]
assert(food.action == "food" and food.item == apple and not food.children,
    "choosing a food item must execute directly without another submenu")
local eatCalls = {}
ISInventoryPaneContextMenu = { eatItem = function(item, portion, playerNum, recipe, percent)
    eatCalls[#eatCalls + 1] = { item, portion, playerNum, recipe, percent }
end }
setJoypadFocus = function() error("food must not open a menu") end
assert(Providers.available(player, food, 200))
Providers.execute(player, food)
assert(#eatCalls == 1 and eatCalls[1][1] == apple and eatCalls[1][2] == 1
    and eatCalls[1][3] == 0 and eatCalls[1][5] == 100,
    "food must use native full-portion dispatch for exactly the selected item")
Providers.execute(player, food, "mouse")
assert(#eatCalls == 2, "controller and mouse must use the same direct food action")
player.foodEaten = 3
assert(not Providers.available(player, food, 200), "too-full players must not eat")
Providers.execute(player, food)
assert(#eatCalls == 2, "direct dispatch must honor the too-full state")
player.foodEaten = 0
local canned = F.item("Base.CannedBeans", "Food")
canned.cantEat, canned.opening = true, "OpenCan"
table.insert(player.inventory.values, canned)
local openingRecipe = {}
getScriptManager = function()
    return { getCraftRecipe = function(_, name)
        assert(name == "OpenCan")
        return openingRecipe
    end }
end
local canOpen = true
HandcraftLogic = { new = function()
    return { setContainers = function() end, setRecipeFromContextClick = function() end,
        canPerformCurrentRecipe = function() return canOpen end }
end }
ISInventoryPaneContextMenu.getContainers = function() return {} end
local cannedEntry
for _, choice in ipairs(Providers.build(player, 210)[6].children) do
    if choice.item == canned then cannedEntry = choice end
end
assert(cannedEntry and Providers.available(player, cannedEntry, 210))
Providers.execute(player, cannedEntry)
assert(#eatCalls == 3 and eatCalls[3][1] == canned and eatCalls[3][4] == openingRecipe
    and eatCalls[3][5] == 100, "food needing an opening recipe must use the native full-portion path")
canOpen = false
assert(not Providers.available(player, cannedEntry, 220),
    "food that cannot currently be opened must not dispatch")
table.remove(player.inventory.values, 5)
assert(not Providers.available(player, food, 200), "consumed or dropped food must not remain actionable")
player.dead = true
assert(not Providers.available(player, food, 200))
print("[RadialReach test] curated shortcuts, stable sectors and native action dispatch passed")

local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Providers = require "RadialReach/Providers"
local Session = require "RadialReach/Session"
local rifle = F.item("Base.Rifle", "HandWeapon")
local pistol = F.item("Base.Pistol", "HandWeapon")
local hammer = F.item("Base.Hammer", "HandWeapon", "ToolWeapon")
local extra = F.item("Base.ExtraWeapon", "HandWeapon")
local apple = F.item("Base.Apple", "Food")
local player = F.player(0, { rifle, pistol, hammer, extra, apple })
local hotbar = F.hotbars[0]
hotbar.attachedItems = { [1] = rifle, [3] = pistol, [2] = hammer }
F.prompts[0].available = true
local function find(entries, predicate)
    for index, entry in ipairs(entries) do
        if predicate(entry) then return entry, index end
    end
end
local function bySlot(entries, slot)
    return find(entries, function(entry)
        return entry.slot == slot or entry.placeholder == "Slot " .. slot
    end)
end
local function byAction(entries, action)
    return find(entries, function(entry) return entry.action == action end)
end
local entries = Providers.build(player, 100)
assert(entries[1].item == rifle and entries[2].item == hammer
    and entries[#entries].item == pistol and bySlot(entries, 8).enabled == false,
    "only Weapon category attachments run counterclockwise; tool weapons stay right")
assert(entries[1].action == "equipment" and not entries[1].children
    and entries[2].action == "equipment" and not entries[2].children,
    "each hotbar item must expose its default action directly")
assert(entries[6].label == "Food" and entries[7].action == "context" and entries[7].enabled,
    "food must sit beside the reserved bottom-center context sector")
assert(entries[3].placeholder == "Slot 4" and entries[4].placeholder == "Slot 5"
    and entries[5].placeholder == "Slot 9"
    and entries[6].placeholder == "Food" and entries[7].placeholder == "Actions"
    and entries[8].placeholder == "Vehicle", "empty sectors must explain their positions")
assert(math.abs(Session.new(entries, 0, 0).pages[1].angles[7].center - math.pi / 2) < 0.0001,
    "context must be centered at six o'clock with weapon and tool attachments")
local screwdriver = F.item("Base.Screwdriver", "HandWeapon", "ToolWeapon")
table.insert(player.inventory.values, screwdriver)
hotbar.attachedItems[4] = screwdriver
local toolEntries = Providers.build(player, 100)
assert(toolEntries[1].item == rifle and toolEntries[2].item == hammer
    and toolEntries[3].item == screwdriver and toolEntries[#toolEntries].item == pistol,
    "screwdrivers and hammers must remain clockwise even though both are native weapons")
hotbar.attachedItems[4] = nil
local options = PZAPI.ModOptions.Dict.RadialReach
assert(options and #PZAPI.ModOptions.Data == 1
    and options.dict.FoodSector.value and options.dict.ContextSector.value
    and options.dict.VehicleSector.value,
    "Radial Reach must register three enabled native Mod Options")
for _, hidden in ipairs({ "FoodSector", "ContextSector", "VehicleSector" }) do
    options.dict[hidden]:setValue(false)
    local compact = Providers.build(player, 100)
    assert(#compact == 11 and compact[1].item == rifle
        and compact[2].item == hammer
        and compact[#compact].item == pistol,
        "removing any one category must give its slice to the remaining sectors")
    for _, entry in ipairs(compact) do
        assert(entry.action ~= ({ FoodSector = "food", ContextSector = "context",
            VehicleSector = "vehicle" })[hidden]
            and entry.placeholder ~= ({ FoodSector = "Food", ContextSector = "Actions",
                VehicleSector = "Vehicle" })[hidden],
            "a hidden category must leave no reserved placeholder")
    end
    if hidden ~= "ContextSector" then
        local _, index = byAction(compact, "context")
        assert(math.abs(Session.new(compact, 0, 0).pages[1].angles[index].center
            - math.pi / 2) < 0.0001,
            "the reserved context sector must remain bottom-center when other options hide")
    end
    options.dict[hidden]:setValue(true)
end
options.dict.FoodSector:setValue(false)
options.dict.ContextSector:setValue(false)
options.dict.VehicleSector:setValue(false)
local equipmentOnly = Providers.build(player, 100)
assert(#equipmentOnly == 9 and equipmentOnly[1].item == rifle
    and equipmentOnly[2].item == hammer
    and bySlot(equipmentOnly, 9).enabled == false,
    "turning off all three categories must leave nine evenly spaced hotbar sectors")
options.dict.FoodSector:setValue(true)
options.dict.ContextSector:setValue(true)
options.dict.VehicleSector:setValue(true)
for _, entry in ipairs(entries) do
    assert(entry.item ~= extra and (not entry.children or not entry.children[1] or entry.children[1].item ~= extra),
        "unassigned equippable inventory must not populate the equipment wheel")
end
local equip = bySlot(entries, 3)
assert(Providers.available(player, equip, 100))
hotbar.allowed = false
assert(not Providers.available(player, equip, 100)
    and bySlot(Providers.build(player, 100), 3).enabled ~= false,
    "native busy states must prevent equipping without freezing the saved shortcut")
Providers.execute(player, equip)
assert(hotbar.activations == 0, "the native busy gate must still reject action dispatch")
local busyEntry = bySlot(Providers.build(player, 100), 3)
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
local lightEntry = bySlot(Providers.build(player, 110), 4)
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
assert(extraEntries[1].item == rifle and bySlot(extraEntries, 6).item == extra
    and not extraEntries[1].children and not bySlot(extraEntries, 6).children,
    "another weapon slot must have its own direct sector")
hotbar.attachedItems[10] = extra
extraEntries = Providers.build(player, 120)
assert(bySlot(extraEntries, 10).item == extra and not bySlot(extraEntries, 10).children,
    "additional modded hotbar slots must remain directly accessible")
hotbar.attachedItems[10] = nil
player.vehicle = {}
entries = Providers.build(player, 121)
assert(entries[1].enabled == false
    and find(entries, function(entry) return entry.placeholder == "Food" end).enabled == false
    and byAction(entries, "context").enabled == false
    and byAction(entries, "vehicle").enabled,
    "a seated player must see only Vehicle as an active lower shortcut")
player.vehicle = nil
hotbar.attachedItems[6] = nil
hotbar.attachedItems[1] = nil
entries = Providers.build(player, 150)
assert(entries[1].item == pistol and bySlot(entries, 2).item == hammer
    and bySlot(entries, 1).enabled == false,
    "removing a shortcut must preserve its placeholder and weapon ordering")
hotbar.attachedItems[3] = nil
assert(not Providers.available(player, equip, 150), "a stale or missing hotbar item must fail revalidation")
F.prompts[0].available = false
assert(not Providers.available(player, byAction(entries, "context"), 200), "context availability must be rechecked at confirmation")
local food = find(entries, function(entry) return entry.placeholder == "Food" end).children[1]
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
for _, choice in ipairs(find(Providers.build(player, 210),
    function(entry) return entry.placeholder == "Food" end).children) do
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

-- One remembered non-hotbar tool shares the angular space of the first two weapons.
local saved = F.item("Base.Saved", "HandWeapon")
local other = F.item("Base.Other", "HandWeapon")
local recentTool = F.item("Base.Tool", "InventoryItem", "Tool")
local unrelated = F.item("Base.Radio", "InventoryItem", "Light")
local recentPlayer = F.player(1, { saved, other, recentTool, unrelated })
local recentHotbar = F.hotbars[1]
recentHotbar.attachedItems = { [1] = saved, [2] = other }
local original = Providers.build(recentPlayer, 300)
local originalAngles = Session.new(original, 0, 0).pages[1].angles
Providers.observeEquipped(recentPlayer, saved)
Providers.observeEquipped(recentPlayer, unrelated)
assert(#Providers.build(recentPlayer, 301) == #original,
    "hotbar items and unrelated equipped items must not create a recent sector")
Providers.observeEquipped(recentPlayer, recentTool)
local withRecent = Providers.build(recentPlayer, 302)
assert(#withRecent == #original + 1 and withRecent[#withRecent].item == recentTool
    and withRecent[#withRecent].action == "recentEquipment"
    and withRecent[1].item == saved and withRecent[#withRecent - 1].item == other,
    "the last equipped non-hotbar tool must enter its own root sector")
local nextTool = F.item("Base.NextTool", "HandWeapon", "ToolWeapon")
recentPlayer.inventory.values[#recentPlayer.inventory.values + 1] = nextTool
Providers.observeEquipped(recentPlayer, nextTool)
local replaced = Providers.build(recentPlayer, 302)
assert(replaced[#replaced].item == nextTool,
    "equipping another loose weapon must replace the single recent item")
Providers.observeEquipped(recentPlayer, recentTool)
withRecent = Providers.build(recentPlayer, 302)
local session = Session.new(withRecent, 0, 0)
local angles = session.pages[1].angles
local _, contextIndex = byAction(withRecent, "context")
assert(math.abs(angles[contextIndex].center - math.pi / 2) < 0.0001,
    "Recent must not move the reserved context sector away from six o'clock")
for _, index in ipairs({ 1, #withRecent - 1, #withRecent }) do
    assert(math.abs(angles[index].span - originalAngles[1].span * 2 / 3) < 0.0001,
        "three equipment sectors must share exactly two original sector widths")
    Session.sample(session, math.cos(angles[index].center), math.sin(angles[index].center))
    assert(session.selected == index, "mouse and stick selection must match squeezed sectors")
end
for index = 2, #withRecent - 2 do
    assert(math.abs(angles[index].center - originalAngles[index].center) < 0.0001
        and math.abs(angles[index].span - originalAngles[index].span) < 0.0001,
        "all other sectors must retain their original position and size")
end
local recentEntry = withRecent[#withRecent]
assert(Providers.available(recentPlayer, recentEntry, 302))
local nativeEquips, nativeUnequips = {}, {}
ISInventoryPaneContextMenu.equipWeapon = function(item, primary, both, playerNum)
    nativeEquips[#nativeEquips + 1] = { item, primary, both, playerNum }
end
ISInventoryPaneContextMenu.unequipItem = function(item, playerNum)
    nativeUnequips[#nativeUnequips + 1] = { item, playerNum }
end
Providers.execute(recentPlayer, recentEntry)
assert(#nativeEquips == 1 and nativeEquips[1][1] == recentTool
    and nativeEquips[1][2] == true and nativeEquips[1][4] == 1
    and recentHotbar.activations == 0,
    "a recent tool must use native timed equipping without changing hotbar assignments")
recentPlayer.primary = recentTool
Providers.execute(recentPlayer, recentEntry)
assert(#nativeUnequips == 1 and nativeUnequips[1][1] == recentTool,
    "selecting the held recent tool must queue native unequipping")
recentPlayer.primary = nil
table.remove(recentPlayer.inventory.values, 3)
assert(not Providers.available(recentPlayer, recentEntry, 303),
    "a dropped recent item must fail confirmation revalidation")
local restored = Providers.build(recentPlayer, 303)
local restoredAngles = Session.new(restored, 0, 0).pages[1].angles
assert(#restored == #original and restored[#restored].item == original[#original].item,
    "losing the recent item must remove its slot")
for index = 1, #restored do
    assert(math.abs(restoredAngles[index].center - originalAngles[index].center) < 0.0001,
        "removing the recent item must restore every original sector")
end
Providers.execute(recentPlayer, recentEntry)
assert(#nativeEquips == 1, "a stale recent entry must never dispatch")
recentPlayer.secondary = other
assert(#Providers.build(recentPlayer, 304) == #original,
    "a hotbar item in the secondary hand must not become recent")
recentPlayer.secondary = nextTool
local inSecondHand = Providers.build(recentPlayer, 305)
assert(inSecondHand[#inSecondHand].item == nextTool,
    "a loose tool already in the secondary hand must be remembered on opening")
recentHotbar.attachedItems[3] = nextTool
assert(#Providers.build(recentPlayer, 306) == #original,
    "attaching the recent item to the hotbar must remove its duplicate sector")

local firstGun = F.item("Base.FirstGun", "HandWeapon", "Weapon")
local secondGun = F.item("Base.SecondGun", "HandWeapon", "Weapon")
local oldRecent = F.item("Base.OldLooseTool", "HandWeapon", "ToolWeapon")
local newRecent = F.item("Base.NewLooseTool", "HandWeapon", "ToolWeapon")
local mixedPlayer = F.player(2,
    { firstGun, secondGun, hammer, screwdriver, oldRecent, newRecent })
F.hotbars[2].attachedItems = { [1] = firstGun, [2] = hammer,
    [3] = screwdriver, [4] = secondGun }
Providers.observeEquipped(mixedPlayer, oldRecent)
Providers.observeEquipped(mixedPlayer, newRecent)
local mixed = Providers.build(mixedPlayer, 400)
local recentCount = 0
for _, entry in ipairs(mixed) do
    if entry.action == "recentEquipment" then recentCount = recentCount + 1 end
end
assert(recentCount == 1 and mixed[#mixed].item == newRecent
    and mixed[1].item == firstGun and mixed[2].item == hammer
    and mixed[3].item == screwdriver and mixed[#mixed - 1].item == secondGun,
    "only one loose item is Recent; attached tool weapons stay clockwise")
local _, mixedContextIndex = byAction(mixed, "context")
assert(math.abs(Session.new(mixed, 0, 0).pages[1].angles[mixedContextIndex].center
    - math.pi / 2) < 0.0001,
    "context remains bottom-center with two guns, attached tools and Recent")
print("[RadialReach test] curated shortcuts, stable sectors and native action dispatch passed")

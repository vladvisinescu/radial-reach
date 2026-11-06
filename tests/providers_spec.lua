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
player.nearVehicle = {}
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
assert(entries[6].label == "Essentials" and entries[7].action == "context" and entries[7].enabled,
    "food must sit beside the reserved bottom-center context sector")
assert(entries[3].placeholder == "Slot 4" and entries[4].placeholder == "Slot 5"
    and entries[5].placeholder == "Slot 9"
    and entries[6].placeholder == "Essentials" and entries[7].placeholder == "Actions"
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
        assert(entry.action ~= ({ FoodSector = "essentials", ContextSector = "context",
            VehicleSector = "vehicle" })[hidden]
            and entry.placeholder ~= ({ FoodSector = "Essentials", ContextSector = "Actions",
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
    if entry.item == extra then
        assert(entry.fallback and entry.slot == 6,
            "a loose weapon must fill only an otherwise empty slot 6–8")
    end
end
assert(bySlot(entries, 6).item == extra)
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
    and not byAction(entries, "essentials")
    and byAction(entries, "context").enabled == false
    and byAction(entries, "vehicle").enabled,
    "a seated player must release Essentials and see only Vehicle as an active lower shortcut")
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
local function foodItems(rootEntries, now)
    local essentials = find(rootEntries, function(entry) return entry.action == "essentials" end)
    local page = Providers.menuEntries(player, essentials, now)
    assert(#page == 4 and page[1].action == "firstaid" and page[2].action == "reload"
        and page[3].action == "foodMenu" and page[4].action == "smoke",
        "Essentials must contain four stable choices on one page")
    return Providers.menuEntries(player, page[3], now)
end
local foodItem = foodItems(entries, 200)[1]
local portions = Providers.menuEntries(player, foodItem, 200)
local food = portions[1]
assert(foodItem.action == "foodPortions" and #portions == 3 and food.item == apple
    and food.portion == 1 and portions[2].portion == 0.5 and portions[3].portion == 0.25,
    "food items must open the native all, half and quarter portion choices")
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
for _, choice in ipairs(foodItems(Providers.build(player, 210), 210)) do
    if choice.item == canned then cannedEntry = Providers.menuEntries(player, choice, 210)[1] end
end
assert(cannedEntry and Providers.available(player, cannedEntry, 210))
Providers.execute(player, cannedEntry)
assert(#eatCalls == 3 and eatCalls[3][1] == canned and eatCalls[3][4] == openingRecipe
    and eatCalls[3][5] == 100, "food needing an opening recipe must use the native full-portion path")
canOpen = false
assert(not Providers.available(player, cannedEntry, 220),
    "food that cannot currently be opened must not dispatch")
for _, choice in ipairs(foodItems(Providers.build(player, 220), 220)) do
    assert(choice.item ~= canned, "food that cannot currently be opened must be hidden")
end
table.remove(player.inventory.values, 5)
assert(not Providers.available(player, food, 200), "consumed or dropped food must not remain actionable")
player.dead = true
assert(not Providers.available(player, food, 200))

-- Held or previously held loose items never add or resize equipment sectors.
local firstGun = F.item("Base.FirstGun", "HandWeapon", "Weapon")
local secondGun = F.item("Base.SecondGun", "HandWeapon", "Weapon")
local looseTool = F.item("Base.LooseTool", "InventoryItem", "Tool")
local looseWeapon = F.item("Base.LooseWeapon", "HandWeapon", "ToolWeapon")
local mixedPlayer = F.player(1,
    { firstGun, secondGun, hammer, screwdriver, looseTool, looseWeapon, apple })
mixedPlayer.nearVehicle = {}
local mixedHotbar = F.hotbars[1]
mixedHotbar.attachedItems = { [2] = hammer, [3] = screwdriver }
for weaponCount = 0, 2 do
    if weaponCount == 1 then mixedHotbar.attachedItems[1] = firstGun end
    if weaponCount == 2 then mixedHotbar.attachedItems[4] = secondGun end
    local original = Providers.build(mixedPlayer, 300)
    local originalAngles = Session.new(original, 0, 0).pages[1].angles
    for _, held in ipairs({
        { primary = looseTool, secondary = looseWeapon },
        { primary = looseWeapon, secondary = looseTool },
        {},
    }) do
        mixedPlayer.primary, mixedPlayer.secondary = held.primary, held.secondary
        local current = Providers.build(mixedPlayer, 301)
        local session = Session.new(current, 0, 0)
        assert(#current == #original and #current == 12,
            "loose items in either hand or put away must leave the sector count unchanged")
        for index, entry in ipairs(current) do
            local angle = session.pages[1].angles[index]
            assert(entry.item == original[index].item and entry.slot == original[index].slot
                and entry.action == original[index].action
                and math.abs(angle.center - originalAngles[index].center) < 0.0001
                and math.abs(angle.span - math.pi / 6) < 0.0001,
                "hand changes must preserve assignments, carried fallbacks and uniform spacing")
            Session.sample(session, math.cos(angle.center), math.sin(angle.center))
            assert(session.selected == index, "selection must match every drawn sector")
        end
    end
    local _, contextIndex = byAction(original, "context")
    assert(math.abs(originalAngles[contextIndex].center - math.pi / 2) < 0.0001,
        "context must stay bottom-center with zero, one or two attached weapons")
end
local mixed = Providers.build(mixedPlayer, 302)
assert(mixed[1].item == firstGun and mixed[2].item == hammer
    and mixed[3].item == screwdriver and mixed[#mixed].item == secondGun,
    "attached tool weapons stay clockwise while guns run counterclockwise")
mixedHotbar.attachedItems[5] = looseTool
local attached = Providers.build(mixedPlayer, 303)
assert(#attached == 12 and bySlot(attached, 5).item == looseTool,
    "attaching a loose tool must populate its saved slot without adding a sector")
mixedPlayer.nearVehicle = nil
local onFoot = Providers.build(mixedPlayer, 304)
assert(#onFoot == 11 and not byAction(onFoot, "vehicle"),
    "without a nearby vehicle its sector must be distributed among the remaining entries")
local _, contextIndex = byAction(onFoot, "context")
local onFootSession = Session.new(onFoot, 0, 0)
assert(math.abs(onFootSession.pages[1].angles[contextIndex].center - math.pi / 2) < 0.0001,
    "nearby actions must stay bottom-center when the vehicle sector disappears")
for position, entry in ipairs(onFoot) do
    local angle = onFootSession.pages[1].angles[position]
    assert(entry.placeholder ~= "Vehicle" and math.abs(angle.span - math.pi * 2 / 11) < 0.0001,
        "no vehicle placeholder or unused wedge may remain")
    if entry.action == "equipment" then
        assert(entry.fallback or mixedHotbar.attachedItems[entry.slot] == entry.item,
            "removing Vehicle must preserve saved equipment shortcuts and carried fallbacks")
    end
end
mixedPlayer.vehicle = {}
local seated = Providers.build(mixedPlayer, 305)
assert(#seated == 11 and byAction(seated, "vehicle").enabled and not byAction(seated, "essentials"),
    "being seated must retain Vehicle and release Essentials even without an outside target")
mixedPlayer.vehicle = nil
mixedPlayer.nearVehicle = {}
local nearby = Providers.build(mixedPlayer, 306)
local vehicleEntry = byAction(nearby, "vehicle")
assert(#nearby == 12 and vehicleEntry.enabled,
    "Vehicle must return on the next build when a native nearby target exists")
mixedPlayer.nearVehicle = nil
assert(not Providers.available(mixedPlayer, vehicleEntry, 307),
    "a stale vehicle sector must still recheck its target before confirmation")

local emptyPlayer = F.player(2, {})
emptyPlayer.nearVehicle = {}
F.prompts[2].available = true
local emptyRoot = Providers.build(emptyPlayer, 400)
assert(#emptyRoot == 11 and not byAction(emptyRoot, "essentials"),
    "an empty Essentials page must release its entire root sector")
local compactSession = Session.new(emptyRoot, 0, 0)
local _, compactContext = byAction(emptyRoot, "context")
assert(math.abs(compactSession.pages[1].angles[compactContext].center - math.pi / 2) < 0.0001,
    "Nearby actions must stay bottom-center when empty Essentials disappears")
for index, entry in ipairs(emptyRoot) do
    assert(entry.placeholder ~= "Essentials"
        and math.abs(compactSession.pages[1].angles[index].span - math.pi * 2 / 11) < 0.0001,
        "empty Essentials must leave no placeholder or unused wedge")
end
emptyPlayer.inventory.values = { apple }
local restored = Providers.build(emptyPlayer, 401)
assert(#restored == 12 and byAction(restored, "essentials").enabled,
    "available carried food must restore Essentials on the next build")
emptyPlayer.foodEaten = 3
assert(#Providers.build(emptyPlayer, 402) == 11,
    "losing the last available action must release the sector on the next build")
assert(next(F.hotbars[2].attachedItems) == nil,
    "hiding and restoring Essentials must not change saved hotbar assignments")
print("[RadialReach test] curated shortcuts, stable sectors and native action dispatch passed")

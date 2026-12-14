local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Providers = require "RadialReach/Providers"
local Session = require "RadialReach/Session"
local Inventory = require "RadialReach/Inventory"
local Fallback = require "RadialReach/EquipmentFallback"
local gun = F.item("Base.Gun", "HandWeapon")
local duplicateGun = F.item("Base.Gun", "HandWeapon")
local axe = F.item("Base.Axe", "HandWeapon")
local duplicateAxe = F.item("Base.Axe", "HandWeapon")
axe.id, duplicateAxe.id = 2, 1
local hammer = F.item("Base.Hammer", "HandWeapon", "ToolWeapon")
local tool = F.item("Base.Tool", "InventoryItem", "Tool")
local spare = F.item("Base.Wrench", "HandWeapon", "ToolWeapon")
local broken = F.item("Base.Broken", "HandWeapon")
broken.broken = true
local junk = F.item("Base.Junk", "InventoryItem", "Junk")
local bag = F.item("Base.Bag", "InventoryContainer", "Bag")
bag.inventory = F.container({ tool, duplicateAxe, hammer, spare, broken, junk })
local apple = F.item("Base.Apple", "Food")
local player = F.player(0, { gun, duplicateGun, axe, bag, apple }, { bag })
local hotbar = F.hotbars[0]
hotbar.attachedItems[1] = gun
F.prompts[0].available = true
local function slot(entries, value)
    for index, entry in ipairs(entries) do
        if entry.slot == value then return entry, index end
    end
end
local entries = Providers.build(player, 100)
assert(slot(entries, 5).item == duplicateAxe and slot(entries, 6).item == hammer
    and slot(entries, 7).item == tool and slot(entries, 8).item == spare,
    "empty 5–8 must include nested tools, skip broken/junk/represented types and deduplicate copies")
assert(slot(entries, 4).enabled == false and slot(entries, 9).enabled == false
    and hotbar.attachedItems[5] == nil
    and hotbar.attachedItems[6] == nil and hotbar.attachedItems[7] == nil
    and hotbar.attachedItems[8] == nil,
    "fallbacks must leave other empty slots and saved assignments untouched")
local angles = Session.new(entries, 0, 0).pages[1].angles
local originalOrder = Inventory.get(player, 100).orderedItems
assert(#originalOrder == 11, "nested worn bags must be indexed once")
-- Reordering carried objects or changing hands cannot move a fallback.
player.inventory.values = { bag, apple, axe, duplicateGun, gun }
player.primary, player.secondary = tool, hammer
local held = Providers.build(player, 101)
for index, entry in ipairs(entries) do
    assert(entry.item == held[index].item and entry.action == held[index].action
        and entry.slot == held[index].slot, "fallback order must be independent of inventory/hand order")
end
local toolEntry = slot(held, 7)
assert(Providers.available(player, toolEntry, 101))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1 and hotbar.equipped == tool and hotbar.activations == 0,
    "loose items must use native equipItem, never activate an unassigned slot")
hotbar.allowed = false
assert(not Providers.available(player, toolEntry, 102))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1, "busy native actions must block direct fallback dispatch")
hotbar.allowed = true
local axeEntry = slot(held, 5)
assert(Providers.available(player, axeEntry, 102))
hotbar.attachedItems[5] = spare
assert(not Providers.available(player, axeEntry, 103))
Providers.execute(player, axeEntry)
assert(hotbar.equips == 1, "a new assignment to slot 5 must invalidate its open shortcut")
local assigned = Providers.build(player, 104)
assert(slot(assigned, 5).item == spare and not slot(assigned, 5).fallback
    and slot(assigned, 6).item == duplicateAxe,
    "real slot assignments must take priority and shift loose items to the next blank")
hotbar.attachedItems[5] = tool
assert(not Providers.available(player, toolEntry, 105),
    "attaching the fallback in any other slot must invalidate its duplicate")
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1)
hotbar.attachedItems[5] = nil
tool.broken = true
assert(not Providers.available(player, toolEntry, 106))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1, "broken items must fail dispatch revalidation")
tool.broken = false
duplicateAxe.maxDamage = 0.4
assert(not Providers.available(player, axeEntry, 106),
    "low damage must also invalidate an existing fallback")
Providers.execute(player, axeEntry)
assert(hotbar.equips == 1, "an ineligible fallback must not dispatch")
duplicateAxe.maxDamage = nil
table.remove(bag.inventory.values, 1)
player.primary = nil
assert(not Providers.available(player, toolEntry, 107))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1, "a dropped item must not be retrieved from world storage")
bag.inventory.values[#bag.inventory.values + 1] = tool
for _, gate in ipairs({ "dead", "vehicle" }) do
    player[gate] = true
    assert(not Providers.available(player, toolEntry, 108))
    Providers.execute(player, toolEntry)
    assert(hotbar.equips == 1, "seated or dead players must not execute loose-item actions")
    player[gate] = nil
end
local rebuilt = Providers.build(player, 109)
local rebuiltAngles = Session.new(rebuilt, 0, 0).pages[1].angles
for index, angle in ipairs(angles) do
    assert(angle.center == rebuiltAngles[index].center and angle.span == rebuiltAngles[index].span,
        "fallback contents must not change sector geometry or the bottom context anchor")
end
-- Optional roots reserve their shortcuts before loose candidates borrow blanks.
local reserved = { { slot = 6, action = "extensionRoot" },
    { slot = 7, action = "zomboy" }, { slot = 8, enabled = false } }
Fallback.fill(reserved, player, Inventory.get(player, 109, true))
assert(#reserved == 3 and reserved[1].action == "extensionRoot"
    and reserved[2].action == "zomboy" and reserved[3].fallback,
    "fallbacks must preserve optional integration sectors and sector count")
local pen = F.item("Base.BluePen", "HandWeapon", "HouseholdWeapon")
local pencil = F.item("Base.Pencil", "HandWeapon", "HouseholdWeapon")
local fork = F.item("Base.Fork", "HandWeapon", "CookingWeapon")
local handFork = F.item("Base.HandFork", "HandWeapon", "ToolWeapon")
pen.maxDamage, pencil.maxDamage, fork.maxDamage, handFork.maxDamage = 0.1, 0.1, 0.1, 0.4
local empty = F.player(1, { junk, pen, pencil, fork, handFork })
local emptyEntries = Providers.build(empty, 110)
for value = 5, 8 do
    assert(slot(emptyEntries, value).enabled == false and not slot(emptyEntries, value).item,
        "low-damage carried items must leave slots 5–8 unassigned")
end
local screwdriver = F.item("Base.Screwdriver", "HandWeapon", "ToolWeapon")
screwdriver.maxDamage = 0.7
local mixed = F.player(1, { pen, pencil, fork, handFork, screwdriver })
F.hotbars[1].attachedItems[7] = pen
local mixedEntries = Providers.build(mixed, 111)
assert(slot(mixedEntries, 5).item == screwdriver and slot(mixedEntries, 5).fallback
    and slot(mixedEntries, 7).item == pen and not slot(mixedEntries, 7).fallback
    and not slot(mixedEntries, 6).item and not slot(mixedEntries, 8).item,
    "a useful carried tool must fill the first blank while saved low-damage gear stays accessible")
F.hotbars[1] = nil
assert(#Providers.build(empty, 112) == #emptyEntries,
    "missing native hotbars must leave placeholders intact")
print("[KnoxDeck test] carried equipment fallbacks, saved-slot priority, stable layout and stale dispatch passed")

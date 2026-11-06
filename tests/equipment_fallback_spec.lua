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
assert(slot(entries, 6).item == duplicateAxe and slot(entries, 7).item == hammer
    and slot(entries, 8).item == tool,
    "empty 6–8 must include nested tools, skip broken/junk/represented types and deduplicate copies")
assert(slot(entries, 9).enabled == false and not slot(entries, 9).item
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
local toolEntry = slot(held, 8)
assert(Providers.available(player, toolEntry, 101))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1 and hotbar.equipped == tool and hotbar.activations == 0,
    "loose items must use native equipItem, never activate an unassigned slot")
hotbar.allowed = false
assert(not Providers.available(player, toolEntry, 102))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1, "busy native actions must block direct fallback dispatch")
hotbar.allowed = true
hotbar.attachedItems[8] = spare
assert(not Providers.available(player, toolEntry, 103))
Providers.execute(player, toolEntry)
assert(hotbar.equips == 1, "a newly assigned saved slot must invalidate the old fallback")
local assigned = Providers.build(player, 104)
assert(slot(assigned, 8).item == spare and not slot(assigned, 8).fallback,
    "real slot assignments must take priority")
hotbar.attachedItems[8] = nil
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
local empty = F.player(1, { junk })
local emptyEntries = Providers.build(empty, 110)
for value = 6, 8 do
    assert(slot(emptyEntries, value).enabled == false and not slot(emptyEntries, value).item,
        "without eligible carried gear the original placeholder must remain")
end
F.hotbars[1] = nil
assert(#Providers.build(empty, 111) == #emptyEntries,
    "missing native hotbars must leave placeholders intact")
print("[KnoxDeck test] carried equipment fallbacks, saved-slot priority, stable layout and stale dispatch passed")

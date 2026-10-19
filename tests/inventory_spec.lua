local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Inventory = require "RadialReach/Inventory"
local nails = F.item("Base.Nails")
local otherNails = F.item("OtherMod.Nails")
local pouch = F.item("Base.Pouch", "InventoryContainer", "Bag")
pouch.inventory = F.container({ nails })
local backpack = F.item("Base.Backpack", "InventoryContainer", "Bag")
backpack.inventory = F.container({ pouch, otherNails })
local fanny = F.item("Base.FannyPack", "InventoryContainer", "Bag")
local apple = F.item("Base.Apple", "Food")
fanny.inventory = F.container({ apple })
local player = F.player(0, { backpack }, { backpack, fanny })
local worldNails = F.item("Base.WorldNails")
local world = F.container({ worldNails })
local index = Inventory.get(player, 100)
assert(index.types["Base.Nails"] == 1 and index.types["OtherMod.Nails"] == 1
    and index.items[apple] and not index.types["Base.WorldNails"],
    "carried bags, worn bags and nested containers must count exact full types without world storage")
assert(index.types["Base.Backpack"] == 1 and #index.food == 1,
    "bags reached through inventory and worn items must not be counted twice")
assert(index.locations["Base.Nails"]["Base.Backpack / Base.Pouch"] == 1
    and index.locations["Base.Apple"]["Base.FannyPack"] == 1,
    "location counts must follow nested bags without counting worn duplicates")
local scans = F.scans
for _ = 1, 200 do assert(Inventory.get(player, 200) == index) end
assert(F.scans == scans, "loot rows and frames must reuse the carried-type index")
local hammer = F.item("Base.Hammer", "HandWeapon", "ToolWeapon")
table.insert(pouch.inventory.values, hammer)
Inventory.invalidate()
assert(Inventory.get(player, 200).types["Base.Hammer"], "inventory events must refresh nested contents")
table.remove(pouch.inventory.values, 2)
assert(not Inventory.get(player, 1300).types["Base.Hammer"],
    "the bounded visible-UI fallback must catch mutations without a Lua inventory event")
-- Modded cyclic containers must terminate, and a new player in the same slot cannot inherit a cache.
table.insert(pouch.inventory.values, backpack)
assert(Inventory.get(player, 1400, true).types["Base.Nails"] == 1)
local replacement = F.player(0, {})
assert(not Inventory.get(replacement, 1400).types["Base.Nails"])
assert(world.values[1] == worldNails, "indexing must never change storage contents")
local burstPlayer=F.player(0,{nails})
Inventory.get(burstPlayer,2000,true)
local before=F.scans
for t=2001,2099 do Inventory.invalidate();Inventory.get(burstPlayer,t) end
assert(F.scans==before,"Transfer events must coalesce presentation rebuilds within 100ms")
Inventory.get(burstPlayer,2100);assert(F.scans>before)
before=F.scans;Inventory.invalidate();Inventory.get(burstPlayer,2101,true)
assert(F.scans>before,"Confirming an action must bypass the presentation throttle")
print("[RadialReach test] carried inventory cache passed")

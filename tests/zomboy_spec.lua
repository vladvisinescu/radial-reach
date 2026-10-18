local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Providers = require "RadialReach/Providers"
local Session = require "RadialReach/Session"
local player = F.player(0, {})
player.nearVehicle = {}
local hotbar = F.hotbars[0]
local active, opens = {}, 0
getActivatedMods = function() return F.list(active) end
ZomBoyUI = { open = function() opens = opens + 1 end }
F.prompts[0].available = true

local function shortcut(entries)
    for index, entry in ipairs(entries) do
        if entry.action == "zomboy" then return entry, index end
    end
end
local function sameLayout(left, right)
    assert(#left == #right and left.startOffset == right.startOffset)
    for index, entry in ipairs(left) do
        local other = right[index]
        assert(entry.slot == other.slot and entry.item == other.item
            and entry.action == other.action and entry.placeholder == other.placeholder
            and entry.enabled == other.enabled,
            "a disabled Zom-Boy must leave the original sector contents and ordering intact")
    end
end
local original = Providers.build(player, 100)
assert(not shortcut(original) and #original == 12,
    "an installed open command alone must not enable the optional shortcut")
active = { "OtherMod", "ZomBoy" }
local entries = Providers.build(player, 100)
local entry, index = shortcut(entries)
assert(entry and entry.enabled and #entries == #original
    and original[index].slot == 9 and hotbar.attachedItems[9] == nil,
    "Zom-Boy must borrow slot 9's empty sector without changing hotbar assignments")
assert(Providers.available(player, entry, 100))
local session = Session.new(entries, 0, 0)
local angle = session.pages[1].angles[index].center
Session.sample(session, math.cos(angle), math.sin(angle))
assert(Session.highlighted(session) == entry,
    "the optional shortcut must use normal right-stick sector selection")
for position, current in ipairs(entries) do
    if current.action == "context" then
        assert(math.abs(session.pages[1].angles[position].center - math.pi / 2) < 0.0001,
            "reserving Zom-Boy must preserve bottom-center nearby actions")
    end
end
Providers.execute(player, entry, "controller")
Providers.execute(player, entry, "mouse")
assert(opens == 2, "mouse and controller confirmation must use the same open command")
player.vehicle = {}
assert(shortcut(Providers.build(player, 101)).enabled
    and Providers.available(player, entry, 101), "Zom-Boy must remain accessible while seated")
player.vehicle = nil

active = {}
assert(not Providers.available(player, entry, 102))
Providers.execute(player, entry)
assert(opens == 2, "stale entries must recheck mod enablement before dispatch")
sameLayout(original, Providers.build(player, 102))
active = { "ZomBoy" }
ZomBoyUI = nil
assert(not Providers.available(player, entry, 103)
    and not shortcut(Providers.build(player, 103)).enabled,
    "a missing open command must leave a disabled, safe placeholder")
Providers.execute(player, entry)
assert(opens == 2)
ZomBoyUI = { open = function() opens = opens + 1 end }
player.dead = true
assert(not Providers.available(player, entry, 103))
Providers.execute(player, entry)
assert(opens == 2, "a dead player's stale shortcut must not dispatch")
player.dead = nil

-- Filling the preferred slot must preserve that equipment and borrow another
-- empty sector. A completely full hotbar must retain every native assignment.
for slot = 9, 1, -1 do
    local item = F.item("Base.Item" .. slot, "InventoryItem", "Tool")
    player.inventory.values[#player.inventory.values + 1] = item
    hotbar.attachedItems[slot] = item
    entries = Providers.build(player, 110 + slot)
    assert(shortcut(entries) and #entries == (slot == 1 and 13 or 12))
    for assigned, assignedItem in pairs(hotbar.attachedItems) do
        local found = false
        for _, current in ipairs(entries) do
            if current.slot == assigned and current.item == assignedItem then found = true end
        end
        assert(found, "optional UI access must never hide an assigned hotbar shortcut")
    end
end
active = {}
assert(#Providers.build(player, 130) == 12,
    "disabling Zom-Boy must remove its extra sector on a full hotbar")

local second = F.player(1, {})
local secondOriginal = Providers.build(second, 140)
active = { "ZomBoy" }
sameLayout(secondOriginal, Providers.build(second, 140))
assert(not Providers.available(second, entry, 140),
    "a secondary local player must never open the primary player's terminal")
getActivatedMods = nil
assert(not shortcut(Providers.build(player, 150)),
    "unavailable mod detection must safely preserve the original wheel")
print("[RadialReach test] optional Zom-Boy sector, fallback and guarded open dispatch passed")

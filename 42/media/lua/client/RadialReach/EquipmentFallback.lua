local Inventory = require "RadialReach/Inventory"
local EquipmentFallback = {}
local FIRST_SLOT, LAST_SLOT = 5, 8
local MIN_FALLBACK_MAX_DAMAGE = 0.5

local function usable(item)
    if item.isBroken and item:isBroken() then return false end
    -- Build 42 also treats weak improvised weapons such as pens as HandWeapons.
    if instanceof(item, "HandWeapon") then
        return item:getMaxDamage() >= MIN_FALLBACK_MAX_DAMAGE
    end
    local category = item.getDisplayCategory and item:getDisplayCategory()
    return category == "Tool" or category == "ToolWeapon"
end

local function assignedTypes(hotbar)
    local types = {}
    for _, item in pairs(hotbar.attachedItems) do
        if item then types[item:getFullType()] = true end
    end
    return types
end

function EquipmentFallback.fill(entries, player, state)
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    if not hotbar then return end
    local seen = assignedTypes(hotbar)
    for _, entry in ipairs(entries) do
        if entry.item then seen[entry.item:getFullType()] = true end
    end
    local candidates = {}
    for _, item in ipairs(state.orderedItems) do
        if not seen[item:getFullType()] and usable(item) then
            candidates[#candidates + 1] = item
        end
    end
    -- Item IDs break ties between copies without depending on hash-table order
    -- or which hand currently holds an item.
    table.sort(candidates, function(left, right)
        if left:getFullType() ~= right:getFullType() then
            return left:getFullType() < right:getFullType()
        end
        return left:getID() < right:getID()
    end)
    local nextCandidate = 1
    for slot = FIRST_SLOT, LAST_SLOT do
        for index, entry in ipairs(entries) do
            if entry.slot == slot and entry.enabled == false and not entry.action
                and not hotbar.attachedItems[slot] then
                while candidates[nextCandidate] and seen[candidates[nextCandidate]:getFullType()] do
                    nextCandidate = nextCandidate + 1
                end
                local item = candidates[nextCandidate]
                if item then
                    entries[index] = { label = item:getDisplayName(), action = "equipment",
                        item = item, slot = slot, fallback = true, texture = item:getTex(),
                        enabled = player:getVehicle() == nil }
                    seen[item:getFullType()] = true
                    nextCandidate = nextCandidate + 1
                end
                break
            end
        end
    end
end

function EquipmentFallback.available(player, entry, state)
    if not entry.fallback or entry.slot < FIRST_SLOT or entry.slot > LAST_SLOT
        or not state.items[entry.item] or not usable(entry.item) then return false end
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    return hotbar and not hotbar.attachedItems[entry.slot]
        and not assignedTypes(hotbar)[entry.item:getFullType()]
        and hotbar:isAllowedToActivateSlot() or false
end

function EquipmentFallback.execute(player, entry)
    if player:isDead() or player:getVehicle() then return end
    local state = Inventory.get(player, getTimestampMs(), true)
    if not EquipmentFallback.available(player, entry, state) then return end
    -- The native helper accepts loose items and queues bag transfers, equip or
    -- put-away actions. It does not write saved hotbar assignments.
    getPlayerHotbar(player:getPlayerNum()):equipItem(entry.item)
end

return EquipmentFallback

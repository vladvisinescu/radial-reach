require "ISUI/ISInventoryPaneContextMenu"
local Inventory = require "RadialReach/Inventory"
local EquipmentFallback = require "RadialReach/EquipmentFallback"
local Options = require "RadialReach/Options"
local Dismantle = require "RadialReach/Dismantle"
local Shortcuts = require "RadialReach/Shortcuts"
local Context = require "RadialReach/Context"
local Vehicle = require "RadialReach/Vehicle"
local CamperActions = require "RadialReach/CamperVan"
local ZomBoy = require "RadialReach/ZomBoy"
local Essentials = require "RadialReach/Essentials"
local Extensions = require "KnoxDeck_API"
local Providers = {}

local function equipped(player, item)
    return player:getPrimaryHandItem() == item or player:getSecondaryHandItem() == item
end

local function canEquip(player, item)
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    return hotbar and hotbar:isAllowedToActivateSlot()
        and (equipped(player, item) or not item.isBroken or not item:isBroken()) or false
end

local function equipmentEntry(item, slot)
    -- Hotbar items perform their native slot action directly.
    -- Eligibility is checked on confirm, including temporary busy states.
    return { label = item:getDisplayName(), action = "equipment", item = item,
        slot = slot, texture = item:getTex() }
end

local function sectorForSlot(slot)
    if slot <= 5 then return slot end
    if slot <= 9 then return 18 - slot end -- 6..9 => 12..9
    return slot + 3 -- Extra mod slots also remain direct sectors.
end

local function slotForSector(sector)
    if sector <= 5 then return sector end
    if sector >= 9 and sector <= 12 then return 18 - sector end
    if sector > 12 then return sector - 3 end
end

local function isEmptySlot(entry)
    return entry.enabled == false and entry.action == nil and entry.slot ~= nil
end

local function reserveContext(others, weaponCount)
    local current
    for index, entry in ipairs(others) do
        if entry.action == "context" then current = index; break end
    end
    if not current then return end
    local total = #others + weaponCount
    local target = math.floor(total / 2) + 1 - (weaponCount > 0 and 1 or 0)
    target = math.max(1, math.min(#others, target))
    while current < target do
        local from = current + 1
        for index = from, #others do
            if isEmptySlot(others[index]) then from = index; break end
        end
        local moved = table.remove(others, from)
        local before = current
        for index = 1, current - 1 do
            if others[index].placeholder == "Essentials" then before = index; break end
        end
        table.insert(others, before, moved)
        current = current + 1
    end
    while current > target do
        local from = current - 1
        for index = from, 1, -1 do
            if isEmptySlot(others[index]) then from = index; break end
        end
        local moved = table.remove(others, from)
        current = current - 1
        local after = current + 1
        if others[after] and others[after].action == "vehicle" then after = after + 1 end
        table.insert(others, after, moved)
    end
end

local function centerContext(visible)
    for index, entry in ipairs(visible) do
        if entry.action == "context" then
            visible.startOffset = #visible / 2 - (index - 1)
            return
        end
    end
end

function Providers.build(player, now)
    local entries = {}
    local showEssentials = Options.enabled("food")
    local showContext = Options.enabled("context")
    local showVehicle = Options.enabled("vehicle") and Vehicle.available(player)
    local inVehicle = player:getVehicle() ~= nil
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    local slots, maxSector = {}, 12
    if hotbar then
        for slot in pairs(hotbar.attachedItems) do
            if type(slot) == "number" and slot >= 1 and slot == math.floor(slot) then
                slots[#slots + 1] = slot
                maxSector = math.max(maxSector, sectorForSlot(slot))
            end
        end
        table.sort(slots)
    end
    for index = 1, maxSector do
        local slot = slotForSector(index)
        entries[index] = { label = "Unassigned", enabled = false, slot = slot,
            placeholder = slot and "Slot " .. tostring(slot) or nil }
    end
    local state = Inventory.get(player, now, true)
    showEssentials = showEssentials and Essentials.hasActions(player, now, state)
    if hotbar then
        for _, slot in ipairs(slots) do
            local item = hotbar.attachedItems[slot]
            if item and state.items[item] then
                local entry = equipmentEntry(item, slot)
                if inVehicle then entry.enabled = false end
                entries[sectorForSlot(slot)] = entry
            end
        end
    end
    if inVehicle then
        for index, entry in ipairs(entries) do
            if index ~= 6 and index ~= 7 and index ~= 8 then entry.enabled = false end
        end
    end

    if showEssentials then
        entries[6] = { label = "Essentials", category = "essentials", placeholder = "Essentials",
            action = "essentials", enabled = not inVehicle }
    end
    if showContext then
        local prompts = getButtonPrompts(player:getPlayerNum())
        local context = prompts and prompts:getInteractOptionsButtonObjects(nil) or nil
        entries[7] = { label = "Nearby actions", category = "context", placeholder = "Actions",
            action = "context", enabled = context ~= nil and not inVehicle }
    end
    if showVehicle then
        entries[8] = { label = "Vehicle", category = "vehicle", placeholder = "Vehicle",
            action = "vehicle", enabled = true }
    end
    -- The native Weapon display category excludes tool weapons such as
    -- hammers and screwdrivers, which belong in the clockwise area.
    local weapons, others = {}, {}
    for index = 1, maxSector do
        if (index ~= 6 or showEssentials) and (index ~= 7 or showContext)
            and (index ~= 8 or showVehicle) then
            local entry = entries[index]
            if entry.action == "equipment" and entry.item.getDisplayCategory
                and entry.item:getDisplayCategory() == "Weapon" then
                weapons[#weapons + 1] = entry
            else
                others[#others + 1] = entry
            end
        end
    end
    table.sort(weapons, function(left, right) return left.slot < right.slot end)
    reserveContext(others, #weapons)
    local visible = {}
    if #weapons > 0 then visible[#visible + 1] = weapons[1] end
    for _, entry in ipairs(others) do visible[#visible + 1] = entry end
    for index = #weapons, 2, -1 do visible[#visible + 1] = weapons[index] end
    ZomBoy.reserve(visible, player)
    Extensions._reserve(visible)
    EquipmentFallback.fill(visible, player, state)
    centerContext(visible)
    return visible
end

function Providers.available(player, entry, now)
    if not entry or entry.enabled == false or not entry.action or player:isDead() then
        return false
    end
    if entry.action == "extension" then return Extensions._prepare(player, entry) end
    if entry.action == "vehicle" then return Vehicle.available(player) end
    if entry.action == "vehicleOption" then return Vehicle.prepare(player, entry) end
    if entry.action == "camperDashboard" then return CamperActions.prepare(player, entry) end
    if entry.action == "zomboy" then return ZomBoy.available(player) end
    if player:getVehicle() then return false end
    if entry.action == "context" then
        local prompts = getButtonPrompts(player:getPlayerNum())
        return prompts and prompts:getInteractOptionsButtonObjects(nil) ~= nil or false
    end
    if entry.action == "dismantleAll" then
        return Dismantle.prepare(entry, Shortcuts.collect(player))
    end
    if entry.action == "contextOption" then return Context.prepare(player, entry) end
    if entry.action == "food" or entry.action == "smoke" or entry.action == "essentialsOption" then
        return Essentials.available(player, entry, now)
    end
    local state = Inventory.get(player, now, true)
    if entry.fallback then return EquipmentFallback.available(player, entry, state) end
    if not state.items[entry.item] then return false end
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    return hotbar and hotbar.attachedItems[entry.slot] == entry.item and canEquip(player, entry.item) or false
end

function Providers.contextEntries(player) return Context.entries(player) end
function Providers.vehicleEntries(player) return Vehicle.entries(player) end
function Providers.vehicleEngineEntry(player, entries) return Vehicle.engineEntry(player, entries) end
function Providers.vehicleDisplayName(player) return Vehicle.displayName(player) end
function Providers.isMenu(entry) return entry.action == "extensionRoot" or entry.action == "extensionMenu" or Essentials.isMenu(entry) end

-- Match confirmation semantics, including menus populated only after selection.
function Providers.opensMenu(entry)
    return entry ~= nil and (entry.action == "context" or entry.action == "vehicle"
        or Providers.isMenu(entry) or (entry.children ~= nil and not entry.action)) or false
end
function Providers.menuEntries(player, entry, now)
    if entry.action == "extensionRoot" then return Extensions._entries(player) end
    if entry.action == "extensionMenu" then
        return Extensions._prepare(player, entry) and entry.children or {}
    end
    return Essentials.entries(player, entry, now)
end

function Providers.execute(player, entry)
    local playerNum = player:getPlayerNum()
    if entry.action == "extension" then
        return Extensions._execute(player, entry)
    elseif entry.action == "zomboy" then
        ZomBoy.execute(player)
    elseif entry.action == "equipment" then
        if entry.fallback then return EquipmentFallback.execute(player, entry) end
        local hotbar = getPlayerHotbar(playerNum)
        if hotbar and hotbar:isAllowedToActivateSlot()
            and hotbar.attachedItems[entry.slot] == entry.item then
            hotbar:activateSlot(entry.slot)
        end
    elseif entry.action == "dismantleAll" then
        Dismantle.execute(player, entry)
    elseif entry.action == "contextOption" then
        Context.execute(player, entry)
    elseif entry.action == "vehicleOption" then
        Vehicle.execute(entry)
    elseif entry.action == "camperDashboard" then
        return CamperActions.execute(player, entry)
    elseif entry.action == "food" or entry.action == "smoke" or entry.action == "essentialsOption" then
        Essentials.execute(player, entry)
    end
end

return Providers

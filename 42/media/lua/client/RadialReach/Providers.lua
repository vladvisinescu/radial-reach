require "ISUI/ISInventoryPaneContextMenu"
local Inventory = require "RadialReach/Inventory"
local Options = require "RadialReach/Options"
local Context = require "RadialReach/Context"
local Vehicle = require "RadialReach/Vehicle"
local Providers = {}
local recentByPlayer = {}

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

local function isToolOrWeapon(item)
    return item and ((item.IsWeapon and item:IsWeapon())
        or (item.getDisplayCategory and item:getDisplayCategory() == "Tool"))
end

local function isHotbarItem(hotbar, item)
    if not hotbar then return false end
    for _, attached in pairs(hotbar.attachedItems or {}) do
        if attached == item then return true end
    end
    return false
end

function Providers.observeEquipped(player, item)
    if not player or not isToolOrWeapon(item) then return end
    if getSpecificPlayer(player:getPlayerNum()) ~= player then return end
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    if isHotbarItem(hotbar, item) then return end
    recentByPlayer[player:getPlayerNum()] = { player = player, item = item }
end

local function recentItem(player, hotbar, state)
    local playerNum = player:getPlayerNum()
    local saved = recentByPlayer[playerNum]
    if saved and saved.player == player and state.items[saved.item]
        and not isHotbarItem(hotbar, saved.item) then
        return saved.item
    end
    recentByPlayer[playerNum] = nil
    -- Cover a tool already in hand when the mod loads or a save is resumed.
    local hands = { player:getPrimaryHandItem(), player:getSecondaryHandItem() }
    for index = 1, 2 do
        local item = hands[index]
        if isToolOrWeapon(item) and state.items[item] and not isHotbarItem(hotbar, item) then
            Providers.observeEquipped(player, item)
            return item
        end
    end
    return nil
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
            if others[index].placeholder == "Food" then before = index; break end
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
    local total, before, weight = 0, nil, nil
    for _, entry in ipairs(visible) do
        local span = entry.weight or 1
        if entry.action == "context" then before, weight = total, span end
        total = total + span
    end
    if before then visible.startOffset = total / 2 - before - (weight - 1) / 2 end
end

local function pages(choices, title)
    if #choices <= 8 then return choices end
    local result = {}
    for index = 1, 7 do result[index] = choices[index] end
    local remaining = {}
    for index = 8, #choices do remaining[#remaining + 1] = choices[index] end
    result[8] = { label = "More " .. title, children = pages(remaining, title) }
    return result
end

local function foodOpeningRecipe(player, item)
    local name = item:getOpeningRecipe()
    if not name then return nil end
    local recipe = getScriptManager():getCraftRecipe(name)
    if not recipe then return nil end
    local logic = HandcraftLogic.new(player, nil, nil)
    logic:setContainers(ISInventoryPaneContextMenu.getContainers(player))
    logic:setRecipeFromContextClick(recipe, item)
    if logic:canPerformCurrentRecipe() then return recipe end
    return nil
end

local function canEatFood(player, item)
    if player:getMoodles():getMoodleLevel(MoodleType.FOOD_EATEN) >= 3 then return false end
    local script = item:getScriptItem()
    if not script:isCantEat() then return true end
    return foodOpeningRecipe(player, item) ~= nil
end

function Providers.build(player, now)
    local entries = {}
    local showFood = Options.enabled("food")
    local showContext = Options.enabled("context")
    local showVehicle = Options.enabled("vehicle")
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

    if showFood then
        local food = {}
        for _, item in ipairs(state.food) do
            food[#food + 1] = { label = item:getDisplayName(), texture = item:getTex(),
                action = "food", item = item }
        end
        table.sort(food, function(left, right)
            if left.label ~= right.label then return left.label < right.label end
            return tostring(left.item:getID()) < tostring(right.item:getID())
        end)
        entries[6] = { label = "Food", placeholder = "Food", children = pages(food, "food"),
            enabled = #food > 0 and not inVehicle,
            texture = state.food[1] and state.food[1]:getTex() or nil }
    end
    if showContext then
        local prompts = getButtonPrompts(player:getPlayerNum())
        local context = prompts and prompts:getInteractOptionsButtonObjects(nil) or nil
        entries[7] = { label = "Nearby actions", placeholder = "Actions",
            action = "context", enabled = context ~= nil and not inVehicle }
    end
    if showVehicle then
        entries[8] = { label = "Vehicle", placeholder = "Vehicle",
            action = "vehicle", enabled = Vehicle.available(player) }
    end
    -- The native Weapon display category excludes tool weapons such as
    -- hammers and screwdrivers, which belong in the clockwise area.
    local weapons, others = {}, {}
    for index = 1, maxSector do
        if (index ~= 6 or showFood) and (index ~= 7 or showContext)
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
    local recent = recentItem(player, hotbar, state)
    if recent then
        local entry = { label = recent:getDisplayName(), action = "recentEquipment",
            item = recent, texture = recent:getTex(), weight = 2 / 3 }
        if inVehicle then entry.enabled = false end
        if #weapons >= 2 then
            -- The first two attached weapons straddle the top seam. Squeeze
            -- Recent between them without shifting any other sector.
            visible[1].weight, visible[#visible].weight = 2 / 3, 2 / 3
            visible[#visible + 1] = entry
            visible.startOffset = 1 / 3
        else
            -- With fewer than two attached weapons, retain the original
            -- Recent layout beside the first two equipment positions.
            visible[1].weight, visible[2].weight = 2 / 3, 2 / 3
            table.insert(visible, 3, entry)
        end
    end
    centerContext(visible)
    return visible
end

function Providers.available(player, entry, now)
    if not entry or entry.enabled == false or not entry.action or player:isDead() then
        return false
    end
    if entry.action == "vehicle" then return Vehicle.available(player) end
    if entry.action == "vehicleOption" then return Vehicle.prepare(player, entry) end
    if player:getVehicle() then return false end
    if entry.action == "context" then
        local prompts = getButtonPrompts(player:getPlayerNum())
        return prompts and prompts:getInteractOptionsButtonObjects(nil) ~= nil or false
    end
    if entry.action == "contextOption" then return Context.prepare(player, entry) end
    local state = Inventory.get(player, now, true)
    if not state.items[entry.item] then return false end
    if entry.action == "food" then
        for _, item in ipairs(state.food) do
            if item == entry.item then return canEatFood(player, item) end
        end
        return false
    end
    local hotbar = getPlayerHotbar(player:getPlayerNum())
    if entry.action == "recentEquipment" then
        local saved = recentByPlayer[player:getPlayerNum()]
        return saved and saved.player == player and saved.item == entry.item
            and not isHotbarItem(hotbar, entry.item)
            and canEquip(player, entry.item) or false
    end
    return hotbar and hotbar.attachedItems[entry.slot] == entry.item and canEquip(player, entry.item) or false
end

function Providers.contextEntries(player) return Context.entries(player) end
function Providers.vehicleEntries(player) return Vehicle.entries(player) end

function Providers.execute(player, entry, inputMode)
    local playerNum = player:getPlayerNum()
    if entry.action == "equipment" then
        local hotbar = getPlayerHotbar(playerNum)
        if hotbar and hotbar:isAllowedToActivateSlot()
            and hotbar.attachedItems[entry.slot] == entry.item then
            hotbar:activateSlot(entry.slot)
        end
    elseif entry.action == "recentEquipment" then
        if not Providers.available(player, entry, getTimestampMs()) then return end
        if equipped(player, entry.item) then
            ISInventoryPaneContextMenu.unequipItem(entry.item, playerNum)
        else
            ISInventoryPaneContextMenu.equipWeapon(entry.item, true,
                entry.item.isTwoHandWeapon and entry.item:isTwoHandWeapon() or false, playerNum)
        end
    elseif entry.action == "contextOption" then
        Context.execute(player, entry)
    elseif entry.action == "vehicleOption" then
        Vehicle.execute(entry)
    elseif entry.action == "food" then
        -- Native Eat All dispatches one selected item at percentage 1.
        -- eatItem retains its transfer, mask, required-item and opening-recipe
        -- timed-action behavior without displaying the portion submenu.
        if not canEatFood(player, entry.item) then return end
        ISInventoryPaneContextMenu.eatItem(entry.item, 1, playerNum,
            foodOpeningRecipe(player, entry.item), 100)
    end
end

function Providers.install()
    Events.OnEquipPrimary.Add(Providers.observeEquipped)
    Events.OnEquipSecondary.Add(Providers.observeEquipped)
end

return Providers

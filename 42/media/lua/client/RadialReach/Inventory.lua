local Inventory = { states = {}, MAX_AGE_MS = 1000 }

local function each(list, visit)
    if not list then return end
    if list.size and list.get then
        for index = 0, list:size() - 1 do visit(list:get(index)) end
    else
        for _, value in ipairs(list) do visit(value) end
    end
end

function Inventory.invalidate()
    for _, state in pairs(Inventory.states) do state.dirty = true end
end

function Inventory.get(player, now, force)
    if not player then return nil end
    local playerNum = player:getPlayerNum()
    now = tonumber(now) or 0
    local state = Inventory.states[playerNum]
    if state and state.player == player and not force and not state.dirty
        and now >= state.updatedMs and now - state.updatedMs < Inventory.MAX_AGE_MS then
        return state
    end

    -- Local presentation only. Never inspect world storage or write item data.
    state = { player = player, updatedMs = now, dirty = false, types = {}, items = {}, food = {} }
    local containers, seenItems = {}, {}
    local visitContainer, visitItem
    visitItem = function(item)
        if not item or seenItems[item] then return end
        seenItems[item] = true
        state.items[item] = true
        local fullType = item:getFullType()
        state.types[fullType] = (state.types[fullType] or 0) + 1
        if instanceof(item, "Food") and item:getHungerChange() < 0 then
            local script = item:getScriptItem()
            if not script:isCantEat() or script:getOpeningRecipe() then
                state.food[#state.food + 1] = item
            end
        end
        if item.getInventory then visitContainer(item:getInventory()) end
    end
    visitContainer = function(container)
        if not container or containers[container] then return end
        containers[container] = true
        each(container:getItems(), visitItem)
    end
    visitContainer(player:getInventory())
    local worn = player:getWornItems()
    if worn then
        for index = 0, worn:size() - 1 do visitItem(worn:getItemByIndex(index)) end
    end
    visitItem(player:getPrimaryHandItem())
    visitItem(player:getSecondaryHandItem())
    Inventory.states[playerNum] = state
    return state
end

return Inventory

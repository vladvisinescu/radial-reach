local Light = {}

function Light.isFlashlight(item)
    -- Use capabilities rather than item IDs so alternate and modded torches work.
    return item and item.canBeActivated and item:canBeActivated()
        and item.getLightStrength and item:getLightStrength() > 0 or false
end

function Light.battery(item)
    if Light.isFlashlight(item) and instanceof(item, "DrainableComboItem") then
        return math.max(0, math.min(1, item:getCurrentUsesFloat()))
    end
end

function Light.canToggle(item)
    if not Light.isFlashlight(item) or not item:canEmitLight() then return false end
    local battery = Light.battery(item)
    return item:isActivated() or battery == nil or battery > 0
end

function Light.attached(player, excluded, other)
    local items = player.getAttachedItems and player:getAttachedItems()
    if not items then return nil end
    for i = 0, items:size() - 1 do
        local item = items:getItemByIndex(i)
        if item ~= excluded and item ~= other and Light.isFlashlight(item) then return item end
    end
end

function Light.isAttached(player, item)
    local items = player.getAttachedItems and player:getAttachedItems()
    if not items then return false end
    for i = 0, items:size() - 1 do
        if items:getItemByIndex(i) == item then return true end
    end
    return false
end

function Light.toggle(player, item)
    if not player or player:isDead() or isGamePaused()
        or (player:getPrimaryHandItem() ~= item and player:getSecondaryHandItem() ~= item
            and not Light.isAttached(player, item))
        or not Light.canToggle(item) then return false end
    -- Match Build 42's ISLightSourceRadialMenu:onToggle, including MP sync/sound.
    item:setActivated(not item:isActivated())
    syncItemActivated(player, item)
    item:playActivateDeactivateSound()
    return true
end

return Light

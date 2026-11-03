local Light = require "RadialReach/HeldLight"
local Data = {}
local MODES = { single = "Single", semiauto = "Single", auto = "Auto", fullauto = "Auto",
    burst = "Burst", safe = "Safe" }

local function fireMode(item)
    local mode = item.getFireMode and item:getFireMode()
    if type(mode) ~= "string" then return nil end
    -- Some weapon mods expose internal names such as RealSingle.
    return MODES[mode:lower():gsub("^real", "")]
end

function Data.snapshot(player, reuse)
    local primary, secondary = player:getPrimaryHandItem(), player:getSecondaryHandItem()
    local item = primary or secondary
    local state = reuse or {}
    for key in pairs(state) do state[key] = nil end
    state.item = item
    state.offhand = primary and secondary ~= primary and secondary or nil
    state.offhandBattery = Light.battery(state.offhand)
    state.attachedLight = Light.attached(player, primary, secondary)
    state.attachedBattery = Light.battery(state.attachedLight)
    state.name = item and item:getDisplayName() or "Unarmed"
    if not item then return state end
    state.texture = item:getTex()
    state.battery = Light.battery(item)
    if not Light.isFlashlight(item) and item.getCondition and item.getConditionMax then
        local maximum = item:getConditionMax()
        if maximum and maximum > 0 then
            state.condition = math.max(0, math.min(1, item:getCondition() / maximum))
        end
    end
    if item.isRanged and item:isRanged() and item.getMaxAmmo and item:getMaxAmmo() > 0 then
        local chamber = item:haveChamber()
        state.loaded = math.max(0, item:getCurrentAmmoCount())
            + (chamber and item:isRoundChambered() and 1 or 0)
        state.capacity = item:getMaxAmmo() + (chamber and 1 or 0)
        state.unlimited = player.isUnlimitedAmmo and player:isUnlimitedAmmo() or false
        state.jammed = item.isJammed and item:isJammed() or false
        state.mode = fireMode(item)
    end
    return state
end

return Data

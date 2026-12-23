-- Nomad Wheels still exposes RVInteriorAPI and owns entry/exit rules and server requests.
-- No RV state is persisted here; all targets live only while the wheel is open.
local Actions = {}
local MOD_NAME = "Nomad Wheels"

local function api()
    local provider = RVInteriorAPI
    if provider and provider.hasCapability and provider.hasCapability("transitions.request") then return provider end
end
local function interior(player)
    local provider = api()
    return provider and provider.getPlayerContext(player)
end

local function sameInterior(player, candidate)
    local current = interior(player)
    return current and current.vehicleName == candidate.vehicleName
        and current.interiorInstance == candidate.interiorInstance
end

local function roomSwitch(player, expected)
    local square = player:getCurrentSquare()
    local room = square and square.getRoom and square:getRoom()
    local switches = room and room:getLightSwitches()
    if not switches then return nil end
    local found, nearest
    -- Only the current loaded room's switches; never scan terrain or other interiors.
    for index = 0, switches:size() - 1 do
        local light = switches:get(index)
        local target = light and light:getSquare()
        if light and (not expected or light == expected) and target
            and light:getObjectIndex() ~= -1 and light:canSwitchLight()
            and target:getZ() == square:getZ() then
            local distance = (target:getX() - square:getX())^2 + (target:getY() - square:getY())^2
            if not nearest or distance < nearest then found, nearest = light, distance end
        end
    end
    return found
end

function Actions.forOpening(player, opening)
    if opening.rvChecked then return opening.rvPrimary, opening.rvSecondary end
    opening.rvChecked = true
    local rv = api()
    if not rv or not player or player:isDead() or player:getVehicle()
        or (player.isBlockMovement and player:isBlockMovement()) then return nil end
    local current = rv.getExitEligibility(player)
    if current then
        opening.rvPrimary = { kind = "rvExit", rvInteriorAction = true,
            label = MOD_NAME, hint = "Y: Exit RV", provider = rv,
            vehicleName = current.vehicleName, interiorInstance = current.interiorInstance }
        local light = roomSwitch(player)
        if light and ISWorldObjectContextMenu.onToggleLight then
            local active = light:isActivated()
            opening.rvSecondary = { kind = "rvRoomLight", rvInteriorAction = true,
                label = MOD_NAME, hint = active and "X: Light off" or "X: Light on",
                target = light, state = active, callback = ISWorldObjectContextMenu.onToggleLight,
                provider = rv, vehicleName = current.vehicleName, interiorInstance = current.interiorInstance }
        end
    else
        local target = rv.getEntryEligibility(player)
        if target then
            opening.rvPrimary = { kind = "rvEnter", rvInteriorAction = true,
                label = MOD_NAME, hint = "Y: Enter RV", provider = rv, target = target }
        end
    end
    return opening.rvPrimary, opening.rvSecondary
end

function Actions.prepare(player, candidate)
    local rv = api()
    if not rv or rv ~= candidate.provider then return false end
    if candidate.kind == "rvEnter" then
        local target = rv.getEntryEligibility(player)
        return target and target.vehicleId == candidate.target.vehicleId
            and target.scriptName == candidate.target.scriptName
            and target.interiorInstance == candidate.target.interiorInstance or false
    elseif candidate.kind == "rvExit" then
        return rv.getExitEligibility(player) ~= nil and sameInterior(player, candidate)
    elseif candidate.kind == "rvRoomLight" then
        return ISWorldObjectContextMenu.onToggleLight == candidate.callback
            and sameInterior(player, candidate) and roomSwitch(player, candidate.target) ~= nil
            and candidate.target:isActivated() == candidate.state
    end
    return false
end

function Actions.execute(player, candidate)
    if not Actions.prepare(player, candidate) then return false end
    if candidate.kind == "rvEnter" then
        return candidate.provider.requestEnter(player, candidate.target)
    elseif candidate.kind == "rvExit" then
        return candidate.provider.requestExit(player, candidate)
    elseif candidate.kind == "rvRoomLight" then
        -- Vanilla queues movement to the physical switch and its normal toggle action.
        candidate.callback(nil, candidate.target, player:getPlayerNum())
    end
end

return Actions

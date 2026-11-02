-- Optional dashboard integration; CamperVanUI owns access and window/focus behavior.
require "Vehicles/ISUI/ISVehicleMenu"
local Input = require "RadialReach/Input"
local Actions = {}

local function api()
    local provider = CamperVanUIAPI
    if provider and provider.hasCapability and provider.hasCapability("dashboard.open")
        and provider.canOpenDashboard and provider.openDashboard then return provider end
end

local function target(player)
    if not player or player:isDead()
        or (player.isBlockMovement and player:isBlockMovement()
            and not Input.ownsMovementBlock(player)) then return nil end
    return ISVehicleMenu.getVehicleToInteractWith(player)
end

function Actions.forOpening(player, opening)
    if opening.camperChecked then return opening.camperAction end
    opening.camperChecked = true
    local provider, vehicle = api(), target(player)
    if provider and vehicle and provider.canOpenDashboard(player, vehicle) then
        opening.camperAction = { kind = "camperDashboard", camperVanAction = true,
            texture = getTexture("media/textures/CamperVanUI/Menu/camper.png"),
            label = "Camper Van UI", hint = "Y: Open camper", provider = provider, target = vehicle }
    end
    return opening.camperAction
end

function Actions.prepare(player, candidate)
    local provider = api()
    return provider ~= nil and provider == candidate.provider
        and target(player) == candidate.target
        and provider.canOpenDashboard(player, candidate.target) == true
end

function Actions.execute(player, candidate)
    if not Actions.prepare(player, candidate) then return false end
    return candidate.provider.openDashboard(player, candidate.target)
end

return Actions

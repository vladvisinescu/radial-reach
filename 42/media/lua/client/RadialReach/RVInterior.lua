-- Optional integration: the RV mod owns entry/exit rules and server requests.
-- No RV state is persisted here; all targets live only while the wheel is open.
local Vehicle = require "RadialReach/Vehicle"
local Providers = require "RadialReach/Providers"
local Actions = {}

local function interior(player)
    local rv = RVInterior
    if not rv or not rv.calculatePlayerInteriorInstance or not rv.isInteriorMapSelected
        or not rv.isInteriorMapSelected() or player:getVehicle() then return nil end
    return rv.calculatePlayerInteriorInstance(player)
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

local function entryIn(entries, player, command, texture)
    for _, entry in ipairs(entries) do
        if entry.enabled ~= false then
            local args = entry.vehicleArguments
            if entry.vehicleCommand == command and entry.texture == texture
                and args and args[2] == player then return entry end
            if entry.children then
                local found = entryIn(entry.children, player, command, texture)
                if found then return found end
            end
        end
    end
end

function Actions.forOpening(player, opening)
    if opening.rvChecked then return opening.rvPrimary, opening.rvSecondary end
    opening.rvChecked = true
    local rv = RVInterior
    if not rv or not player or player:isDead() or player:getVehicle()
        or (player.isBlockMovement and player:isBlockMovement())
        or not rv.isInteriorMapSelected or not rv.isInteriorMapSelected() then return nil end
    local current = interior(player)
    if current and rv.exitInterior then
        opening.rvPrimary = { kind = "rvExit", rvInteriorAction = true,
            label = "RV interior", hint = "Y: Exit RV", callback = rv.exitInterior,
            vehicleName = current.vehicleName, interiorInstance = current.interiorInstance }
        local light = roomSwitch(player)
        if light and ISWorldObjectContextMenu.onToggleLight then
            local active = light:isActivated()
            opening.rvSecondary = { kind = "rvRoomLight", rvInteriorAction = true,
                label = "RV interior", hint = active and "X: Light off" or "X: Light on",
                target = light, state = active, callback = ISWorldObjectContextMenu.onToggleLight,
                vehicleName = current.vehicleName, interiorInstance = current.interiorInstance }
        end
    elseif not current and rv.enterInterior then
        if not opening.vehicleEntries then
            opening.vehicleEntries = Vehicle.available(player) and Vehicle.entries(player) or {}
        end
        local texture = getTexture("media/textures/rvInteriorEnter.png")
        if not texture then return nil end
        local entry = entryIn(opening.vehicleEntries, player, rv.enterInterior, texture)
        if entry then
            local command = rv.enterInterior
            -- Native radial reconstruction also refreshes locks, zombie danger and access rules.
            entry.vehicleValidate = function(args, slice)
                return RVInterior and RVInterior.enterInterior == command
                    and RVInterior.isInteriorMapSelected() and args[1] == command
                    and args[2] == player and slice and slice.texture == texture
            end
            opening.rvPrimary = { kind = "rvEnter", rvInteriorAction = true,
                label = "Enter RV interior", hint = "Y: Enter RV", entry = entry }
        end
    end
    return opening.rvPrimary, opening.rvSecondary
end

function Actions.prepare(player, candidate)
    local rv = RVInterior
    if not rv or not rv.isInteriorMapSelected or not rv.isInteriorMapSelected() then return false end
    if candidate.kind == "rvEnter" then
        return not interior(player) and Providers.available(player, candidate.entry, getTimestampMs())
    elseif candidate.kind == "rvExit" then
        return rv.exitInterior == candidate.callback and sameInterior(player, candidate)
    elseif candidate.kind == "rvRoomLight" then
        return ISWorldObjectContextMenu.onToggleLight == candidate.callback
            and sameInterior(player, candidate) and roomSwitch(player, candidate.target) ~= nil
            and candidate.target:isActivated() == candidate.state
    end
    return false
end

function Actions.execute(player, candidate)
    if candidate.kind == "rvEnter" then
        Providers.execute(player, candidate.entry)
    elseif candidate.kind == "rvExit" then
        candidate.callback(player)
    elseif candidate.kind == "rvRoomLight" then
        -- Vanilla queues movement to the physical switch and its normal toggle action.
        candidate.callback(nil, candidate.target, player:getPlayerNum())
    end
end

return Actions

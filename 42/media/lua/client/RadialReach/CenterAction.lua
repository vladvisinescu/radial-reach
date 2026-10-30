require "ISUI/ISWorldObjectContextMenu"
local Vehicle = require "RadialReach/Vehicle"
local Providers = require "RadialReach/Providers"
local Shortcuts = require "RadialReach/Shortcuts"
local Inventory = require "RadialReach/Inventory"
local RVActions = require "RadialReach/RVInterior"
local CamperActions = require "RadialReach/CamperVan"
local Extensions = require "KnoxDeck_API"
local CenterAction = {}

local function visit(entries, callback)
    for _, entry in ipairs(entries) do
        if callback(entry) then return entry end
        if entry.children then
            local found = visit(entry.children, callback)
            if found then return found end
        end
    end
end

local function nearbyObjects(player)
    local prompts = getButtonPrompts(player:getPlayerNum())
    local list = prompts and prompts:getInteractOptionsButtonObjects(nil)
    return list and list.items or nil
end

local function stove(player)
    local objects = nearbyObjects(player)
    if not objects then return nil end
    local found
    for _, object in ipairs(objects) do
        if instanceof(object, "IsoStove") and object:getObjectIndex() ~= -1
            and object:getContainerCount() > 0 then
            local container = object:getContainerByIndex(0)
            if container and container:isPowered()
                and (not ISWorldObjectContextMenu.isSomethingTo
                    or not ISWorldObjectContextMenu.isSomethingTo(object, player:getPlayerNum())) then
                if found and found ~= object then return nil end
                found = object
            end
        end
    end
    return found
end

local function darkOutside(player)
    local square = player:getCurrentSquare()
    return square and square.isOutside and square:isOutside()
        and square:getLightLevel(player:getPlayerNum()) < 0.43
end

local function inactiveLight(item)
    return item and item.canBeActivated and item:canBeActivated()
        and item:canEmitLight() and not item:isActivated()
        and item:getLightStrength() > 0
end

local function vehicleChoices(player)
    if not ISVehicleMenu.showRadialMenu or not Vehicle.available(player) then return {} end
    return Vehicle.entries(player)
end

local function choice(entries, command)
    if not command then return nil end
    local found, count = nil, 0
    local function scan(page)
        for _, entry in ipairs(page) do
            if entry.enabled ~= false and entry.vehicleCommand == command then
                found, count = entry, count + 1
            end
            if entry.children then scan(entry.children) end
        end
    end
    scan(entries)
    return count == 1 and found or nil
end

local function pryChoice(entries, kind)
    local mod = STA_PryOpen_ISContextMenu
    if not mod or not mod.onPrySelect then return nil end
    return visit(entries, function(entry)
        if entry.enabled == false or entry.contextCommand ~= mod.onPrySelect
            or entry.contextKind ~= kind then return false end
        return kind ~= "World" or entry.contextCategory == "Building"
            or entry.contextCategory == "Garage" or entry.contextCategory == "Secure"
    end)
end

function CenterAction.pick(player, opening)
    if not player or player:isDead() then return nil end
    opening = opening or {}
    local rvAction = RVActions.forOpening(player, opening)
    if rvAction then return rvAction end
    local camperAction = CamperActions.forOpening(player, opening)
    if camperAction then return camperAction end
    if player:getVehicle() then return nil end
    local extension = Extensions._suggestion(player)
    if extension then return extension end
    local inVehicle = player:getVehicle() ~= nil
    local enterTarget, enterSeat
    if not inVehicle then enterTarget, enterSeat = Vehicle.entrySeat(player) end
    if enterSeat == 0 then
        return { kind = "enterVehicle", label = "Enter car", hint = "Y: Driver seat",
            target = enterTarget, seat = enterSeat }
    end
    local nearbyStove = not inVehicle and stove(player) or nil
    if not inVehicle then
        if nearbyStove and nearbyStove:Activated() then
            return { kind = "ovenOff", label = "Turn off oven", target = nearbyStove }
        end

        if not opening.shortcuts then opening.shortcuts = Shortcuts.collect(player, opening) end
        local shortcut = Shortcuts.pick(player, opening.shortcuts)
        if shortcut then return shortcut end

        -- The optional mod owns all pry eligibility and execution. Its action
        -- must already be offered and enabled by the native context menu.
        if STA_PryOpen_ISContextMenu then
            local pry = pryChoice(opening.contextEntries or {}, "World")
            if pry then
                local command, target = pry.contextCommand, pry.contextTarget
                local category, kind = pry.contextCategory, pry.contextKind
                pry.contextValidate = function(fresh)
                    return fresh.command == command and fresh.args[1] == target
                        and fresh.args[2] == category and fresh.args[3] == kind
                end
                return { kind = "pryDoor", label = "Pry open door",
                    target = pry.contextTarget, entry = pry }
            end
        end
    end

    local vehicleEntries = opening and opening.vehicleEntries or vehicleChoices(player)
    if not inVehicle then
        local detach = choice(vehicleEntries, ISVehicleMenu.onDetachTrailer)
        if detach then
            return { kind = "detachTrailer", label = "Detach trailer",
                target = detach.vehicleTarget, entry = detach }
        end
        local attach = choice(vehicleEntries, ISVehicleMenu.onAttachTrailer)
        if attach then
            return { kind = "attachTrailer", label = "Attach trailer",
                target = attach.vehicleTarget, entry = attach }
        end
        local mod = STA_PryOpen_ISContextMenu
        local pry = mod and choice(vehicleEntries, mod.onPrySelect)
        if pry then
            return { kind = "pryVehicleDoor", label = "Pry vehicle door",
                target = pry.vehicleTarget, entry = pry }
        end

        if enterTarget then
            return { kind = "enterVehicle", label = "Enter car", hint = "Y: Passenger seat",
                target = enterTarget, seat = enterSeat }
        end
        if nearbyStove and not nearbyStove:Activated() then
            return { kind = "ovenOn", label = "Turn on oven", target = nearbyStove }
        end
        if darkOutside(player) then
            local light = player:getSecondaryHandItem()
            if not inactiveLight(light) then light = player:getPrimaryHandItem() end
            if inactiveLight(light) then
                return { kind = "lightOn", label = "Turn on light", target = light }
            end
        end
    end
    return nil
end

function CenterAction.dismantle(player, opening)
    if not player or player:isDead() then return nil end
    local primary, secondary = RVActions.forOpening(player, opening or {})
    if primary and primary.kind == "rvExit" then return secondary end
    return Shortcuts.pick(player, opening and opening.shortcuts, true)
end

-- Opening-local only: Y and X classify the same nearby choices once. Native
-- confirmation still rebuilds and revalidates, and closing keeps no cache.
function CenterAction.forOpening(player)
    local opening = {}
    if player and not player:isDead() then
        opening.shortcuts = Shortcuts.collect(player, opening)
    end
    return CenterAction.pick(player, opening), CenterAction.dismantle(player, opening)
end

function CenterAction.prepare(player, candidate)
    if not candidate or not player or player:isDead() then return false end
    if candidate.camperVanAction then return CamperActions.prepare(player, candidate) end
    if player.isBlockMovement and player:isBlockMovement() then return false end
    if player:getVehicle() then return false end
    if candidate.rvInteriorAction then return RVActions.prepare(player, candidate) end
    if candidate.shortcut then
        -- Lists need fresh membership. A single option already carries its
        -- target/intent validator; prepare its native menu once at dispatch.
        if candidate.children then return Shortcuts.refresh(player, candidate) end
        Inventory.get(player, getTimestampMs(), true)
        return Providers.available(player, candidate.entry, getTimestampMs())
    end
    if candidate.entry then
        if candidate.entry.enabled == false then return false end
        if candidate.kind == "pryDoor" then
            local mod = STA_PryOpen_ISContextMenu
            if not mod or candidate.entry.contextCommand ~= mod.onPrySelect then return false end
        end
        return Providers.available(player, candidate.entry, getTimestampMs())
    end
    -- Confirm the chosen action rather than ranking every nearby alternative.
    if candidate.kind == "enterVehicle" then
        local target, seat = Vehicle.entrySeat(player)
        return target == candidate.target and seat == candidate.seat
    elseif candidate.kind == "ovenOn" or candidate.kind == "ovenOff" then
        local target = stove(player)
        return target ~= nil and target == candidate.target
            and target:Activated() == (candidate.kind == "ovenOff")
    elseif candidate.kind == "lightOn" then
        return darkOutside(player) and inactiveLight(candidate.target)
            and (player:getPrimaryHandItem() == candidate.target
                or player:getSecondaryHandItem() == candidate.target)
    end
    return false
end

function CenterAction.execute(player, candidate)
    if candidate.camperVanAction then
        CamperActions.execute(player, candidate)
    elseif candidate.rvInteriorAction then
        RVActions.execute(player, candidate)
    elseif candidate.entry then
        Providers.execute(player, candidate.entry)
    elseif candidate.kind == "enterVehicle" then
        ISVehicleMenu.onEnter(player, candidate.target, candidate.seat)
    elseif candidate.kind == "ovenOff" or candidate.kind == "ovenOn" then
        ISWorldObjectContextMenu.onToggleStove(nil, candidate.target, player:getPlayerNum())
    elseif candidate.kind == "lightOn" then
        ISDPadWheels.onToggleLight(player, candidate.target)
    end
end

return CenterAction

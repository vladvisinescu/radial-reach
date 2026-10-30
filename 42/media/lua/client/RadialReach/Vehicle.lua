require "Vehicles/ISUI/ISVehicleMenu"
local CamperActions = require "RadialReach/CamperVan"
local Vehicle = {}

local function targetFor(player)
    return ISVehicleMenu.getVehicleToInteractWith(player)
end

local function capture(player)
    local target = targetFor(player)
    if not target then return nil, nil end
    local playerNum = player:getPlayerNum()
    local menu = getPlayerRadialMenu(playerNum)
    if not menu or menu:isReallyVisible() then return nil, target end

    -- Let vanilla assemble its current choices without showing a second radial
    -- or taking controller focus from ours. Restore both hooks even on error.
    local addToUIManager, focus = menu.addToUIManager, setJoypadFocus
    local hideWhenReleased = menu.hideWhenButtonReleased
    local closeSound = menu.sounds and menu.sounds.undisplay
    menu.addToUIManager = function() end
    setJoypadFocus = function(index, ui)
        if index == playerNum and ui == menu then return end
        return focus(index, ui)
    end
    local ok, errorMessage = pcall(ISVehicleMenu.showRadialMenu, player)
    menu.addToUIManager, setJoypadFocus = addToUIManager, focus

    local slices = {}
    if ok then
        for index, slice in ipairs(menu.slices) do
            slices[index] = { text = slice.text, texture = slice.texture, command = slice.command }
        end
    end
    menu:clear()
    menu.hideWhenButtonReleased = hideWhenReleased
    if menu.sounds then menu.sounds.undisplay = closeSound end
    if not ok then
        print("[RadialReach] Vehicle menu build failed: " .. tostring(errorMessage))
        return nil, target
    end
    if targetFor(player) ~= target then return nil, nil end
    return slices, target
end

local function pages(entries)
    if #entries <= 8 then return entries end
    local first, rest = {}, {}
    for index = 1, 7 do first[index] = entries[index] end
    for index = 8, #entries do rest[#rest + 1] = entries[index] end
    first[8] = { label = "More vehicle actions", navigation = "more", children = pages(rest) }
    return first
end

-- Transcontinental_client_trailer.lua adds its hitch with a new closure on
-- every menu build (only the player is passed explicitly). Recognize that
-- optional action's shape, rather than weakening callback checks for all mods.
local function transcontinentalHitch(player, target, slice)
    local hitch = TranscontinentalHitchAction
    local command = slice.command
    if not hitch or not hitch.new or player:getVehicle() or not target.getScript
        or not command or type(command[1]) ~= "function" or command[2] ~= player then return nil end
    for index = 3, 7 do if command[index] ~= nil then return nil end end
    local texture = getTexture("media/ui/ZoomIn.png")
    if not texture or slice.texture ~= texture then return nil end
    local script = target:getScript()
    if script and (script:getAttachmentById("TranscontinentalHitch")
        or script:getAttachmentById("trailerTruck")) then return hitch end
end

-- Match the native interact prompt's usable door/seat, then reject entry
-- paths that would only fail, move seat contents or switch through another seat.
function Vehicle.entrySeat(player)
    if not player or player:getVehicle() or not player.getUseableVehicle
        or (player.isBlockMovement and player:isBlockMovement()) then return nil end
    local vehicle = player:getUseableVehicle()
    if not vehicle or targetFor(player) ~= vehicle or not vehicle.getBestSeat
        or not vehicle.getUseablePart or not vehicle.getMaxPassengers
        or not vehicle.isSeatInstalled or not vehicle.isSeatOccupied
        or not vehicle.isEnterBlocked or not vehicle.getPassengerDoor then return nil end
    local part = vehicle:getUseablePart(player)
    local seat
    if part then
        for index = 0, vehicle:getMaxPassengers() - 1 do
            if vehicle:getPassengerDoor(index) == part
                or (vehicle.getPassengerDoor2 and vehicle:getPassengerDoor2(index) == part) then
                seat = index
                break
            end
        end
    else
        seat = vehicle:getBestSeat(player)
    end
    if not seat or seat < 0 or seat >= vehicle:getMaxPassengers()
        or not vehicle:isSeatInstalled(seat) or vehicle:isSeatOccupied(seat) then return nil end
    local secondDoor = vehicle.isPassengerUseDoor2 and vehicle:isPassengerUseDoor2(player, seat)
    if secondDoor then
        if not vehicle.isEnterBlocked2 or not vehicle.getPassengerDoor2
            or vehicle:isEnterBlocked2(player, seat) then return nil end
    elseif vehicle:isEnterBlocked(player, seat) then
        return nil
    end
    local doorPart = secondDoor and vehicle:getPassengerDoor2(seat) or vehicle:getPassengerDoor(seat)
    if doorPart and doorPart:getInventoryItem() then
        local door = doorPart:getDoor()
        if door and not door:isOpen() and door:isLocked()
            and not (vehicle.isKeyIsOnDoor and vehicle:isKeyIsOnDoor())
            and not (vehicle.canUnlockDoor and vehicle:canUnlockDoor(doorPart, player)) then
            return nil
        end
    end
    return vehicle, seat
end

function Vehicle.available(player)
    return targetFor(player) ~= nil
end

function Vehicle.displayName(player)
    local target = targetFor(player)
    if not target or not target.getScript or not target:getScript()
        or not ISVehicleMenu.getVehicleDisplayName then return nil end
    -- Vanilla handles localization, model overrides and burnt vehicle names.
    local name = ISVehicleMenu.getVehicleDisplayName(target)
    if type(name) == "string" and name:find("%S") then return name end
end

function Vehicle.entries(player)
    local slices, target = capture(player)
    if not slices then return {} end
    local entries = {}
    for index, slice in ipairs(slices) do
        local command = slice.command
        entries[#entries + 1] = { label = tostring(slice.text or ""), texture = slice.texture,
            enabled = command and command[1] ~= nil or false,
            action = "vehicleOption", vehicleTarget = target, vehicleIndex = index,
            vehicleCommand = command and command[1] or nil,
            vehicleArguments = command,
            transcontinentalHitch = transcontinentalHitch(player, target, slice) }
    end
    -- Pin native actions before pagination, retaining their original indices
    -- for revalidation: Exit, Shut Off, then headlights clockwise from top.
    local function pin(command, position)
        if not command then return false end
        for index, entry in ipairs(entries) do
            if entry.vehicleCommand == command then
                table.remove(entries, index)
                table.insert(entries, position, entry)
                return true
            end
        end
        return false
    end
    if pin(ISVehicleMenu.onExit, 1) then
        pin(ISVehicleMenu.onShutOff, 2)
        pin(ISVehicleMenu.onToggleHeadlights, math.min(3, #entries))
    end
    local camper = CamperActions.forOpening(player, {})
    if camper then
        camper.action = "camperDashboard"
        -- Keep the dashboard on the first page, after the three native anchors.
        table.insert(entries, math.min(4, #entries + 1), camper)
    end
    return pages(entries)
end

function Vehicle.prepare(player, entry)
    entry.preparedVehicleCommand = nil
    if not entry.vehicleTarget or targetFor(player) ~= entry.vehicleTarget then return false end
    local slices, target = capture(player)
    if not slices or target ~= entry.vehicleTarget then return false end
    local slice = slices[entry.vehicleIndex]
    local command = slice and slice.command
    if not slice or slice.text ~= entry.label or not command or not command[1] then return false end
    if entry.transcontinentalHitch then
        if transcontinentalHitch(player, target, slice) ~= entry.transcontinentalHitch then return false end
    elseif command[1] ~= entry.vehicleCommand then
        return false
    end
    if entry.vehicleValidate and not entry.vehicleValidate(command, slice) then return false end
    entry.preparedVehicleCommand = command
    return true
end

-- Reuse only an engine action actually offered by vanilla. Reading the current
-- state keeps the hint honest without rebuilding the native radial each frame.
function Vehicle.engineEntry(player, entries)
    local vehicle = player:getVehicle()
    if not vehicle or not vehicle:isDriver(player) then return nil end
    local command = vehicle:isEngineRunning() and ISVehicleMenu.onShutOff or ISVehicleMenu.onStartEngine
    if not command then return nil end
    for _, entry in ipairs(entries or {}) do
        if entry.enabled ~= false and entry.vehicleTarget == vehicle and entry.vehicleCommand == command then
            return entry, command == ISVehicleMenu.onShutOff and "Y: Stop engine" or "Y: Start engine"
        end
        if entry.children then
            local found, hint = Vehicle.engineEntry(player, entry.children)
            if found then return found, hint end
        end
    end
end

function Vehicle.execute(entry)
    local command = entry.preparedVehicleCommand
    entry.preparedVehicleCommand = nil
    if not command then return end
    -- ISRadialMenu dispatches a callback plus six positional arguments.
    local ok, errorMessage = pcall(command[1], command[2], command[3], command[4],
        command[5], command[6], command[7])
    if not ok then print("[RadialReach] Vehicle action failed: " .. tostring(errorMessage)) end
end

return Vehicle

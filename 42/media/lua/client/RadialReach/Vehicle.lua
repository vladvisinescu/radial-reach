require "Vehicles/ISUI/ISVehicleMenu"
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
    first[8] = { label = "More vehicle actions", children = pages(rest) }
    return first
end

function Vehicle.available(player)
    return targetFor(player) ~= nil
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
            vehicleCommand = command and command[1] or nil }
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
    if not slice or slice.text ~= entry.label or not command or not command[1]
        or command[1] ~= entry.vehicleCommand then return false end
    entry.preparedVehicleCommand = command
    return true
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

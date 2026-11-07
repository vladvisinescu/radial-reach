-- Shared painted item icons and monochrome symbols, normalized to a 24px grid.
local Icons = {}
local LIST = getTexture("media/ui/craftingMenus/Icon_List.png")
local PAINTED = {
    vehicle = getTexture("media/textures/RadialReach/VehicleKey.png"),
    essentials = getTexture("media/textures/RadialReach/EssentialsMultitool.png"),
    zomboy = getTexture("media/textures/RadialReach/ZomBoyDevice.png"),
}

-- Suggestions can come from native menus or optional providers. Prefer their
-- own artwork, then a semantic native icon; unknown actions keep a list symbol.
local SUGGESTION_TEXTURES = {
    rvExit = "media/textures/rvInteriorExit.png",
    rvEnter = "media/textures/rvInteriorEnter.png",
    enterVehicle = "media/ui/vehicles/vehicle_changeseats.png",
    camperDashboard = "media/textures/CamperVanUI/Menu/camper.png",
    rvRoomLight = "Item_LightBulb", toggleLight = "Item_LightBulb", lightOn = "Item_LightBulb",
    ovenOn = "media/ui/vehicles/vehicle_temperatureHOT.png",
    ovenOff = "media/ui/vehicles/vehicle_temperatureHOT.png",
    toggleGenerator = "media/ui/vehicles/vehicle_ignitionON.png",
    dismantle = "Item_Hammer", unbarricade = "Item_Hammer",
    pry = "Item_Crowbar", pryDoor = "Item_Crowbar", pryVehicleDoor = "Item_Crowbar",
    climbWindow = "media/ui/vehicles/vehicle_exit.png",
    attachTrailer = "media/ui/ZoomIn.png", detachTrailer = "media/ui/ZoomOut.png",
    siphonGas = "media/ui/vehicles/gas_siphon.png",
    refuelPump = "media/ui/vehicles/vehicle_refuel_from_pump.png",
    fillWater = "Item_WaterBottle",
}
local SUGGESTION_FALLBACKS = {
    rvExit = "media/ui/vehicles/vehicle_exit.png",
    rvEnter = "media/ui/vehicles/vehicle_changeseats.png",
}
local suggestionTextures = {}
function Icons.suggestionTexture(candidate)
    if not candidate then return nil end
    if candidate.entry and candidate.entry.texture then return candidate.entry.texture end
    local kind = candidate.kind
    if candidate.choices and candidate.choices[1] then
        local first = candidate.choices[1]
        for _, choice in ipairs(candidate.choices) do
            if choice.kind ~= first.kind then return nil end
        end
        -- A dismantle chooser represents the action. Each sector shows its target.
        if first.kind ~= "dismantle" or #candidate.choices == 1 then
            return Icons.suggestionTexture(first)
        end
        kind = first.kind
    end
    local path = SUGGESTION_TEXTURES[kind]
    if not path then return nil end
    if suggestionTextures[path] == nil then
        local texture = getTexture(path)
        local fallback = SUGGESTION_FALLBACKS[kind]
        if not texture and fallback then texture = getTexture(fallback) end
        suggestionTextures[path] = texture or false
    end
    return suggestionTextures[path] or nil
end

function Icons.isPainted(kind) return PAINTED[kind] ~= nil end

function Icons.kind(entry)
    if entry.navigation == "more" then return "more" end
    local kind = entry.category or (entry.action == "context" and "context")
        or (entry.action == "zomboy" and "zomboy")
    if kind == "food" or kind == "context" or kind == "vehicle" or kind == "essentials"
        or kind == "firstaid" or kind == "reload" or kind == "smoke" or kind == "zomboy" then return kind end
    return nil
end

function Icons.draw(panel, kind, x, y, size, color, alpha)
    if kind ~= "context" and kind ~= "food" and kind ~= "vehicle" and kind ~= "more"
        and kind ~= "essentials" and kind ~= "firstaid" and kind ~= "reload"
        and kind ~= "smoke" and kind ~= "zomboy" then return false end
    local scale, left, top = size / 24, x - size / 2, y - size / 2
    local function rect(rx, ry, width, height)
        panel:drawRect(left + rx * scale, top + ry * scale, width * scale, height * scale,
            alpha, color[1], color[2], color[3])
    end
    local function polygon(points)
        panel:drawPolygon(nil, left + points[1] * scale, top + points[2] * scale,
            left + points[3] * scale, top + points[4] * scale,
            left + points[5] * scale, top + points[6] * scale,
            left + points[7] * scale, top + points[8] * scale,
            color[1], color[2], color[3], alpha)
    end
    if PAINTED[kind] then
        -- Preserve the approved item artwork just like the vehicle key.
        panel:drawTextureScaledAspect(PAINTED[kind], left, top, size, size, alpha, 1, 1, 1)
    elseif kind == "context" and LIST then
        panel:drawTextureScaledAspect(LIST, left, top, size, size, alpha, color[1], color[2], color[3])
    elseif kind == "context" then
        for row = 0, 2 do rect(4, 5 + row * 6, 16, 2) end
    elseif kind == "essentials" then
        -- Folded multitool handles and raised implements if the texture is missing.
        rect(6, 11, 5, 11); rect(13, 11, 5, 11)
        polygon({6, 11, 6, 2, 10, 6, 10, 11})
        rect(14, 3, 2, 8); rect(13, 2, 4, 2)
        rect(9, 8, 2, 3); rect(8, 7, 4, 2)
    elseif kind == "firstaid" then
        rect(9, 3, 6, 18); rect(3, 9, 18, 6)
    elseif kind == "reload" then
        rect(7, 8, 4, 13); rect(13, 8, 4, 13)
        polygon({7, 7, 9, 3, 11, 7, 7, 7})
        polygon({13, 7, 15, 3, 17, 7, 13, 7})
    elseif kind == "smoke" then
        rect(3, 16, 14, 3); rect(19, 16, 2, 3)
        rect(16, 5, 2, 4); rect(18, 9, 2, 4)
    elseif kind == "food" then
        rect(11, 3, 2, 5)
        rect(4, 10, 16, 2)
        polygon({4, 12, 20, 12, 16, 20, 8, 20})
    elseif kind == "zomboy" then
        -- A bounded wrist-computer outline if the optional texture is missing.
        rect(8, 1, 8, 3); rect(8, 20, 8, 3)
        rect(4, 4, 16, 2); rect(4, 18, 16, 2)
        rect(4, 6, 2, 12); rect(18, 6, 2, 12)
        rect(8, 8, 8, 5); rect(8, 15, 3, 1); rect(13, 15, 3, 1)
    elseif kind == "vehicle" then
        -- A hollow windshield gives the car the same light visual weight as the list.
        rect(7, 5, 10, 2); rect(5, 7, 2, 5); rect(17, 7, 2, 5)
        rect(3, 12, 18, 6); rect(5, 18, 3, 3); rect(16, 18, 3, 3)
    else
        -- Pagination gets a quiet ellipsis; native categories keep their names/icons.
        for column = 0, 2 do rect(4 + column * 6, 10.5, 3, 3) end
    end
    return true
end

return Icons

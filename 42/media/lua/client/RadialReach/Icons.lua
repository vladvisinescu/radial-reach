-- Shared monochrome category/navigation symbols, normalized to a 24px grid.
local Icons = {}
local LIST = getTexture("media/ui/craftingMenus/Icon_List.png")
local VEHICLE_KEY = getTexture("media/textures/RadialReach/VehicleKey.png")

function Icons.kind(entry)
    local kind = entry.category or (entry.action == "context" and "context")
    if kind == "food" or kind == "context" or kind == "vehicle" then return kind end
    return entry.navigation == "more" and "more" or nil
end

function Icons.draw(panel, kind, x, y, size, color, alpha)
    if kind ~= "context" and kind ~= "food" and kind ~= "vehicle" and kind ~= "more" then return false end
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
    if kind == "context" and LIST then
        panel:drawTextureScaledAspect(LIST, left, top, size, size, alpha, color[1], color[2], color[3])
    elseif kind == "context" then
        for row = 0, 2 do rect(4, 5 + row * 6, 16, 2) end
    elseif kind == "food" then
        rect(11, 3, 2, 5)
        rect(4, 10, 16, 2)
        polygon({4, 12, 20, 12, 16, 20, 8, 20})
    elseif kind == "vehicle" and VEHICLE_KEY then
        -- Preserve the painted key's native materials, like an inventory item.
        panel:drawTextureScaledAspect(VEHICLE_KEY, left, top, size, size, alpha, 1, 1, 1)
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

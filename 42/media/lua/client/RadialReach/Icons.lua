-- Shared painted item icons and monochrome symbols, normalized to a 24px grid.
local Icons = {}
local LIST = getTexture("media/ui/craftingMenus/Icon_List.png")
local PAINTED = {
    vehicle = getTexture("media/textures/RadialReach/VehicleKey.png"),
    essentials = getTexture("media/textures/RadialReach/EssentialsPouch.png"),
    zomboy = getTexture("media/textures/RadialReach/ZomBoyDevice.png"),
}

function Icons.isPainted(kind) return PAINTED[kind] ~= nil end
local POUCH_OUTER = { {5, 4}, {19, 4}, {21, 6}, {21, 18},
    {19, 20}, {5, 20}, {3, 18}, {3, 6} }
local POUCH_INNER = { {5.8, 6}, {18.2, 6}, {19, 6.8}, {19, 17.2},
    {18.2, 18}, {5.8, 18}, {5, 17.2}, {5, 6.8} }

function Icons.kind(entry)
    local kind = entry.category or (entry.action == "context" and "context")
        or (entry.action == "zomboy" and "zomboy")
    if kind == "food" or kind == "context" or kind == "vehicle" or kind == "essentials"
        or kind == "firstaid" or kind == "reload" or kind == "smoke" or kind == "zomboy" then return kind end
    return entry.navigation == "more" and "more" or nil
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
        -- A compact utility pouch: one chamfered outline, flap and clasp.
        -- Match the 2px stroke weight of the other monochrome categories.
        local outer, inner = POUCH_OUTER, POUCH_INNER
        for index = 1, #outer do
            local nextIndex = index % #outer + 1
            polygon({ outer[index][1], outer[index][2], outer[nextIndex][1], outer[nextIndex][2],
                inner[nextIndex][1], inner[nextIndex][2], inner[index][1], inner[index][2] })
        end
        rect(5, 10, 5, 1.5); rect(14, 10, 5, 1.5)
        rect(10.5, 9, 3, 6)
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

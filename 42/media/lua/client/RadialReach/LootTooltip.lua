require "ISUI/ISToolTipInv"
local Inventory = require "RadialReach/Inventory"
local LootTooltip = {}
local TEXT_INSET, BOTTOM_PADDING, MAX_LOCATIONS = 8, 5, 4

function LootTooltip.rows(player, item, now)
    local state = Inventory.get(player, now)
    if not state or not item then return nil end
    local fullType = item:getFullType()
    local count = state.types[fullType] or 0
    local names = {}
    for name in pairs(state.locations[fullType] or {}) do names[#names + 1] = name end
    table.sort(names)
    local locations = {}
    for index = 1, math.min(#names, MAX_LOCATIONS) do
        local name = names[index]
        locations[#locations + 1] = #names == 1 and name
            or name .. " " .. state.locations[fullType][name]
    end
    if #names > MAX_LOCATIONS then
        local remaining = 0
        for index = MAX_LOCATIONS + 1, #names do
            remaining = remaining + state.locations[fullType][names[index]]
        end
        locations[#locations + 1] = "Other " .. remaining
    end
    local text = "Carried: " .. count
    if #locations > 0 then text = text .. " (" .. table.concat(locations, ", ") .. ")" end
    return { { text = text } }
end

local function wrap(text, manager, font, width)
    local lines, line = {}, ""
    for word in text:gmatch("%S+") do
        local nextLine = line == "" and word or line .. " " .. word
        if line ~= "" and manager:MeasureStringX(font, nextLine) > width then
            lines[#lines + 1], line = line, word
        else
            line = nextLine
        end
    end
    if line ~= "" then lines[#lines + 1] = line end
    return lines
end

function LootTooltip.install()
    if ISToolTipInv.RadialReachLootTooltip then return end
    ISToolTipInv.RadialReachLootTooltip = true
    local render = ISToolTipInv.render
    ISToolTipInv.render = function(self, ...)
        local owner = self.owner
        local playerIndex = owner and owner.player
        local data = type(playerIndex) == "number" and getPlayerData(playerIndex)
        local loot = data and data.lootInventory and data.lootInventory.inventoryPane
        if owner ~= loot or not loot or not self.item
            or (ISContextMenu.instance and ISContextMenu.instance.visibleCheck) then
            return render(self, ...)
        end
        local rows = LootTooltip.rows(getSpecificPlayer(playerIndex), self.item, getTimestampMs())
        if not rows then return render(self, ...) end
        local manager = getTextManager()
        local font, lineHeight, lines, extraHeight
        local drawRect = self.drawRect
        local ownDrawRect = rawget(self, "drawRect")
        local footerY
        -- Native render measures and positions the item tooltip first. Extend its
        -- background just before drawing, preserving native item details and mods.
        self.drawRect = function(panel, x, y, width, height, ...)
            if not footerY and x == 0 and y == 0 and width == panel.width and height == panel.height then
                -- DoTooltip has now selected the native tooltip font. Reuse its
                -- bottom inset and width rather than adding a separate panel.
                font = panel.tooltip:getFont()
                lineHeight = manager:getFontHeight(font)
                lines = wrap(rows[1].text, manager, font, math.max(1, width - TEXT_INSET * 2))
                extraHeight = #lines * lineHeight
                footerY = height - BOTTOM_PADDING
                local core = getCore()
                local newWidth = width
                local newHeight = height + extraHeight
                local oldX, oldY = panel:getX(), panel:getY()
                local anchoredY = not panel.followMouse and panel.anchorBottomLeft
                    and oldY - extraHeight or oldY
                local newX = math.max(0, math.min(oldX, core:getScreenWidth() - newWidth - 1))
                local newY = math.max(0, math.min(anchoredY, core:getScreenHeight() - newHeight - 1))
                panel:setX(newX)
                panel:setY(newY)
                panel.tooltip:setX(panel.tooltip:getX() + newX - oldX)
                panel.tooltip:setY(panel.tooltip:getY() + newY - oldY)
                panel:setWidth(newWidth)
                panel:setHeight(newHeight)
                width, height = newWidth, newHeight
            end
            return drawRect(panel, x, y, width, height, ...)
        end
        local ok, result = pcall(render, self, ...)
        self.drawRect = ownDrawRect
        if not ok then error(result) end
        if footerY then
            self:setStencilRect(TEXT_INSET, footerY, self.width - TEXT_INSET * 2, extraHeight)
            for index, text in ipairs(lines) do
                self:drawText(text, TEXT_INSET, footerY + (index - 1) * lineHeight,
                    1, 1, 1, 1, font)
            end
            self:clearStencilRect()
        end
        return result
    end
end

return LootTooltip

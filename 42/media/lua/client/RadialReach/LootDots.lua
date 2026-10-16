require "ISUI/ISInventoryPane"
local Inventory = require "RadialReach/Inventory"
local Theme = require "RadialReach/Theme"
local LootDots = {}

function LootDots.install()
    if ISInventoryPane.RadialReachLootDots then return end
    ISInventoryPane.RadialReachLootDots = true
    local renderDetails = ISInventoryPane.renderdetails
    local drawText = ISInventoryPane.drawText
    local refreshContainer = ISInventoryPane.refreshContainer
    ISInventoryPane.refreshContainer = function(self, ...)
        Inventory.invalidate()
        return refreshContainer(self, ...)
    end
    ISInventoryPane.renderdetails = function(self, dragged)
        local data = getPlayerData(self.player)
        local loot = data and data.lootInventory and data.lootInventory.inventoryPane or nil
        if self ~= loot or dragged then return renderDetails(self, dragged) end
        local state = Inventory.get(getSpecificPlayer(self.player), getTimestampMs())
        self.radialReachTypes = state and state.types or nil
        local ok, result = pcall(renderDetails, self, dragged)
        self.radialReachTypes = nil
        if not ok then error(result) end
        return result
    end
    ISInventoryPane.drawText = function(self, text, x, y, ...)
        if self.radialReachTypes and y >= self.headerHgt then
            local index = math.floor((y - self.headerHgt) / self.itemHgt) + 1
            local row = self.items and self.items[index] or nil
            local item = row and (row.getFullType and row or row.items and row.items[1]) or nil
            if item and self.radialReachTypes[item:getFullType()] then
                -- Vanilla uses a fixed 8px inset. CleanUI uses font-scaled
                -- padding and places a favorite star before the item name.
                local padding = tonumber(self.padding)
                local nameX = self.column2 + (padding or 8)
                local textX = nameX
                if padding and item.isFavorite and item:isFavorite() then
                    textX = textX + math.floor(self.fontHgt * 0.5) + 2
                end
                if x == textX then
                    -- Anchor before the whole name area, including any star.
                    self:drawRect(nameX - 6, y + self.fontHgt / 2 - 1.5, 3, 3, 0.85,
                        Theme.green[1], Theme.green[2], Theme.green[3])
                end
            end
        end
        return drawText(self, text, x, y, ...)
    end
end

return LootDots

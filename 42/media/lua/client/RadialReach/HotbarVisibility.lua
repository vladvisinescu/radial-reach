local Options = require "RadialReach/Options"

local HotbarVisibility = {}

function HotbarVisibility.install()
    local nativeSetVisible = ISHotbar.setVisible
    ISHotbar.setVisible = function(self, visible)
        if Options.enabled("hideHotbar") then
            -- Other hotbar mods can reveal from a later update or UI event.
            -- Remember their intent without submitting a visible frame.
            self.radialReachHotbarVisible = visible
            return nativeSetVisible(self, false)
        end
        self.radialReachHotbarVisible = nil
        return nativeSetVisible(self, visible)
    end

    local function hide(self)
        if self.radialReachHotbarVisible == nil then
            self.radialReachHotbarVisible = self:isVisible()
        end
        nativeSetVisible(self, false)
        if self.toolRender then self.toolRender:setVisible(false) end
        if self.tooltipRender then self.tooltipRender:setVisible(false) end
    end

    local nativeUpdate = ISHotbar.update
    ISHotbar.update = function(self, ...)
        local hidden = Options.enabled("hideHotbar")
        if hidden then
            hide(self)
        elseif self.radialReachHotbarVisible ~= nil then
            -- Restore once when disabled; controller updates need not show it.
            self:setVisible(self.radialReachHotbarVisible)
        end
        local result = nativeUpdate(self, ...)
        if hidden then hide(self) end
        return result
    end
end

return HotbarVisibility

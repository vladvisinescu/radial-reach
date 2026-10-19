local Options = require "RadialReach/Options"

local HotbarVisibility = {}

function HotbarVisibility.install()
    local nativeUpdate = ISHotbar.update
    ISHotbar.update = function(self, ...)
        -- Undo only our previous hide before vanilla applies its current rules.
        -- Controller updates do not automatically make a hidden hotbar visible.
        if self.radialReachHotbarVisible ~= nil then
            self:setVisible(self.radialReachHotbarVisible)
            self.radialReachHotbarVisible = nil
        end
        local result = nativeUpdate(self, ...)
        if Options.enabled("hideHotbar") then
            self.radialReachHotbarVisible = self:isVisible()
            self:setVisible(false)
            if self.toolRender then self.toolRender:setVisible(false) end
        end
        return result
    end
end

return HotbarVisibility

local Options = require "RadialReach/Options"

local HotbarVisibility = {}

function HotbarVisibility.install()
    local nativeUpdate = ISHotbar.update
    ISHotbar.update = function(self, ...)
        local result = nativeUpdate(self, ...)
        if Options.enabled("hideHotbar") then
            self:setVisible(false)
            if self.toolRender then self.toolRender:setVisible(false) end
        end
        return result
    end
end

return HotbarVisibility

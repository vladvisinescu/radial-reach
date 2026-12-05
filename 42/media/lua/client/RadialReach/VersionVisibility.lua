require "ISUI/ISVersionWaterMark"
local Options = require "RadialReach/Options"
local VersionVisibility = {}

function VersionVisibility.install()
    local render = WaterMarkUI.render
    WaterMarkUI.render = function(self, ...)
        -- The parent renders coordinates, multiplayer status and cheat indicators.
        local button = self.revButton
        if button then
            if Options.enabled("hideGameVersion") then
                if button:getIsVisible() then
                    button.radialReachVersionHidden = true
                    button:setVisible(false)
                end
            elseif button.radialReachVersionHidden then
                button.radialReachVersionHidden = nil
                button:setVisible(true)
            end
        end
        return render(self, ...)
    end
end

return VersionVisibility

require "ISUI/ISEquippedItem"
local Options = require "RadialReach/Options"
local WeaponHUD = require "RadialReach/WeaponHUD"
local Visibility = {}
-- Only buttons represented by the provider are hidden. Unknown mod widgets stay accessible.
Visibility.fields = { "invBtn", "healthBtn", "craftingBtn", "buildBtn", "movableBtn",
    "searchBtn", "zoneBtn", "farmingZoneBtn", "mapBtn", "debugBtn", "arfBtn", "safetyBtn", "clientBtn",
    "adminBtn", "warManagerBtn", "lwTeamButton" }

function Visibility.active(playerNum)
    return Options.enabled("sidebarWheel") and JoypadState and JoypadState.players
        and JoypadState.players[playerNum + 1] ~= nil or false
end

function Visibility.visible(panel, button)
    local saved = panel.radialReachSidebar
    if saved and saved.buttons[button] ~= nil then return saved.buttons[button] end
    return button:getIsVisible()
end

function Visibility.restore(panel)
    local saved = panel.radialReachSidebar
    if not saved then return end
    for button, visible in pairs(saved.buttons) do button:setVisible(visible) end
    for color, alpha in pairs(saved.iconAlphas) do color.a = alpha end
    panel:setHeight(saved.height)
    panel.radialReachSidebar = nil
end

local function compactMode(playerNum)
    return Visibility.active(playerNum) and not Options.enabled("showSidebarIcons")
end

function Visibility.apply(panel)
    if not panel.offHand then return end
    local compact, replaceHands = compactMode(panel.playerNum), WeaponHUD.active(panel.playerNum)
    local dim = Visibility.active(panel.playerNum) and not compact
    if not compact and not replaceHands and not dim then return end
    local saved = { buttons = {}, iconAlphas = {}, height = panel:getHeight() }
    local fields = {}
    if compact then for _, field in ipairs(Visibility.fields) do fields[#fields + 1] = field end end
    if replaceHands then fields[#fields + 1] = "mainHand"; fields[#fields + 1] = "offHand" end
    for _, field in ipairs(fields) do
        local button = panel[field]
        if button then
            saved.buttons[button] = button:getIsVisible()
            button:setVisible(false)
        end
    end
    if dim then
        local opacity = Options.sidebarIconOpacity()
        for _, field in ipairs(Visibility.fields) do
            local button = panel[field]
            local color = button and button.textureColor
            if color and saved.iconAlphas[color] == nil then
                saved.iconAlphas[color] = color.a
                color.a = color.a * opacity
            end
        end
    end
    if compact then
        for _, field in ipairs({ "movablePopup", "movableTooltip", "mapPopup", "metaPopup", "radialIcon" }) do
            if panel[field] then panel[field]:setVisible(false) end
        end
    end
    panel.radialReachSidebar = saved
    -- Preserve any other mod's widgets and their clickable area.
    local height = replaceHands and 1 or panel.offHand:getBottom()
    for _, child in pairs(panel:getChildren()) do
        if child:getIsVisible() then height = math.max(height, child:getBottom()) end
    end
    if compact then panel:setHeight(height) end
end

function Visibility.install()
    local native = ISEquippedItem.prerender
    ISEquippedItem.prerender = function(self, ...)
        Visibility.restore(self)
        local compact = self.offHand and compactMode(self.playerNum)
        -- Native safety timers are drawn by the parent, independently of button visibility.
        if compact then self:setStencilRect(0, 0, self:getWidth(), self.offHand:getBottom()) end
        local ok, result = pcall(native, self, ...)
        if compact then self:clearStencilRect() end
        if not ok then error(result) end
        Visibility.apply(self)
        return result
    end
    -- Vanilla draws held textures in the parent as well as its child widgets.
    -- Clip only the hand region; keep native health animation and sidebar work.
    local nativeRender = ISEquippedItem.render
    if nativeRender then
        ISEquippedItem.render = function(self, ...)
            local replace = self.offHand and WeaponHUD.active(self.playerNum)
            if replace then
                local bottom = self.offHand:getBottom()
                self:setStencilRect(0, bottom, self:getWidth(), math.max(1, self:getHeight() - bottom))
            end
            local ok, result = pcall(nativeRender, self, ...)
            if replace then self:clearStencilRect() end
            if not ok then error(result) end
            return result
        end
    end
    for _, method in ipairs({ "checkToolTip", "getDraggedEquippableItems" }) do
        local callback = ISEquippedItem[method]
        if callback then
            ISEquippedItem[method] = function(self, ...)
                if self.offHand and WeaponHUD.active(self.playerNum) and self:getMouseY() < self.offHand:getBottom() then
                    if self.toolRender then self.toolRender:setVisible(false) end
                    if self.toolTip then self.toolTip:setVisible(false) end
                    return
                end
                return callback(self, ...)
            end
        end
    end
end
return Visibility

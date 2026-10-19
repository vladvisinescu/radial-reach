require "ISUI/ISPanel"
local Options = require "RadialReach/Options"
local Data = require "RadialReach/WeaponHUDData"
local Theme = require "RadialReach/Theme"
local Infinity = require "RadialReach/Infinity"
local Light = require "RadialReach/HeldLight"
local HUD = ISPanel:derive("RadialReachWeaponHUD")
HUD.panels = {}
local WIDTH, INSET, ICON, SECONDARY_ICON = 244, 8, 48, 32
local INNER_ICON_RATIO = 0.88 / math.sqrt(2)
local ROW_GAP = 6
local CONTROLLER_BOTTOM_INSET = 128
-- Softer warm gray than the shared ivory palette, scoped to this floating HUD.
local TEXT_COLOR = { 189 / 255, 184 / 255, 173 / 255 }
-- One small antialiased texture keeps the always-visible circles to one draw
-- each. Its baked alpha gives a half-opacity fill and a darker two-pixel rim.
local iconBackground, litBackground

local function iconCircle(panel, x, y, size, alpha, item)
    iconBackground = iconBackground or getTexture("media/textures/RadialReach/HeldItemCircle.png")
    local background = iconBackground
    if Light.isFlashlight(item) and item:isActivated() then
        litBackground = litBackground or getTexture("media/textures/RadialReach/HeldLightCircle.png")
        background = litBackground
    end
    panel:drawTextureScaledAspect(background, x, y, size, size, alpha, 1, 1, 1)
end

local function itemIcon(panel, texture, x, y, circleSize, alpha, color)
    -- Inscribe the same safe square in every circle, leaving 12% radial
    -- clearance. Even a texture reaching all four corners stays inside the rim.
    local size = math.floor(circleSize * INNER_ICON_RATIO)
    local inset = (circleSize - size) / 2
    panel:drawTextureScaledAspect(texture, x + inset, y + inset, size, size,
        alpha, color[1], color[2], color[3])
end

local function bottomEdge(playerNum)
    local bottom = getPlayerScreenTop(playerNum) + getPlayerScreenHeight(playerNum)
    local controller = JoypadState and JoypadState.players and JoypadState.players[playerNum + 1]
    if not controller then return bottom - 22 end
    -- Match vanilla's minimap placement above ISButtonPrompt's three rows.
    -- Keep the space reserved even when an individual prompt disappears.
    local prompts = getButtonPrompts(playerNum)
    local top = prompts and prompts.getTopOf and prompts:getTopOf()
    return math.min(bottom - CONTROLLER_BOTTOM_INSET, top and top - 12 or bottom)
end

local function text(panel, value, x, y, color, alpha, font)
    -- A compact two-pass shadow keeps floating text readable over bright terrain.
    panel:drawText(value, x + 2, y + 2, 0, 0, 0, alpha * 0.45, font)
    panel:drawText(value, x + 1, y + 1, 0, 0, 0, alpha * 0.95, font)
    panel:drawText(value, x, y, color[1], color[2], color[3], alpha, font)
end

local function fit(value, width)
    local manager = getTextManager()
    if manager:MeasureStringX(UIFont.Small, value) <= width then return value end
    -- Work at UTF-8 character boundaries so translated item names remain valid.
    while #value > 0 do
        local shortened = value:gsub("[%z\1-\127\194-\244][\128-\191]*$", "")
        -- Kahlua can expose native Unicode characters rather than UTF-8 bytes.
        value = shortened ~= value and shortened or value:sub(1, -2)
        if manager:MeasureStringX(UIFont.Small, value .. "...") <= width then return value .. "..." end
    end
    return "..."
end

-- Only five labels are retained per panel; changing names, mode, condition, available
-- width or font metrics invalidates the relevant fitted label.
function HUD:fitLabel(slot, value, width)
    self.fittedLabels = self.fittedLabels or {}
    local height = getTextManager():getFontHeight(UIFont.Small)
    local cached = self.fittedLabels[slot]
    if not cached or cached.value ~= value or cached.width ~= width or cached.height ~= height then
        local fitted = fit(value, width)
        cached = { value = value, width = width, height = height, text = fitted,
            measured = getTextManager():MeasureStringX(UIFont.Small, fitted) }
        self.fittedLabels[slot] = cached
    end
    return cached.text, cached.measured
end

function HUD:update()
    local player = getSpecificPlayer(self.playerNum)
    local previous = self.state
    self.state = nil
    if not Options.enabled("weaponHUD") or not player or player:isDead() or isGamePaused() then return end
    self.state = Data.snapshot(player, previous)
    local wheel = RadialReach and RadialReach.wheels and RadialReach.wheels[self.playerNum]
    self.opacity = wheel and wheel.open and 0.3 or 0.90
    local textBottom = self.state.loaded ~= nil and 2 + self.smallHeight
        + (self.state.unlimited and self.smallHeight or self.ammoHeight) or 0
    if self.state.jammed then textBottom = textBottom + self.smallHeight + 1 end
    self.mainHeight = math.max(ICON + 8, textBottom + 4)
    local height = self.mainHeight
        + (self.state.offhand and ROW_GAP + math.max(SECONDARY_ICON, self.smallHeight) + 4 or 0)
    self:setHeight(height)
    self:setX(getPlayerScreenLeft(self.playerNum) + 22)
    self:setY(bottomEdge(self.playerNum) - height)
end

function HUD:prerender()
    local state = self.state
    if not state then return end
    local alpha, x = self.opacity, INSET + ICON + 8
    local ammoY = 2 + self.smallHeight
    if state.texture then
        iconCircle(self, INSET - 4, 0, ICON + 8, alpha, state.item)
        itemIcon(self, state.texture, INSET - 4, 0, ICON + 8, alpha * 0.88, Theme.light1)
    end
    local modeWidth = 0
    if state.mode then local _, measured = self:fitLabel("mode", state.mode, WIDTH); modeWidth = measured + 6 end
    local condition, conditionWidth = nil, 0
    local value = state.battery ~= nil and state.battery or state.condition
    if value ~= nil then
        local measured
        condition, measured = self:fitLabel("condition", tostring(math.floor(value * 100 + 0.5)) .. "%", WIDTH)
        conditionWidth = measured + 8
    end
    local name, nameWidth = self:fitLabel("main", state.name, WIDTH - x - INSET - modeWidth - conditionWidth)
    local nameY = state.loaded ~= nil and 4 or 4 + math.floor((ICON - self.smallHeight) / 2)
    text(self, name, x, nameY, TEXT_COLOR, alpha, UIFont.Small)
    if state.mode then
        text(self, state.mode, x + nameWidth + 6, nameY, Theme.light3, alpha * 0.45, UIFont.Small)
    end
    if condition then
        text(self, condition, x + nameWidth + modeWidth + 8, nameY, TEXT_COLOR, alpha * 0.7, UIFont.Small)
    end
    if state.loaded ~= nil then
        local color = (state.jammed or (state.loaded == 0 and not state.unlimited)) and Theme.red
            or state.loaded / state.capacity <= 0.25 and not state.unlimited and Theme.orange or TEXT_COLOR
        -- Keep JAM and low-ammo treatment readable without a flashing warning.
        local y = ammoY
        -- Infinity uses the small line itself; it must not reserve the absent
        -- large digits' height and leave a hollow gap under the weapon name.
        -- Numeric counts share one font and origin: no mixed-size baselines.
        -- Infinity retains the compact small-font row beside its drawn symbol.
        local capacityY = y
        local capacityFont = state.unlimited and UIFont.Small or UIFont.Large
        if state.unlimited then
            -- Infinity replaces a number but is a compact drawn symbol. Center
            -- it on the adjacent capacity digits, rather than the large font box.
            Infinity.draw(self, x, capacityY, 1, alpha, self.smallHeight, color)
        else
            text(self, string.format("%02d", state.loaded), x, y, color, alpha, UIFont.Large)
        end
        local countWidth = state.unlimited and 20
            or getTextManager():MeasureStringX(UIFont.Large, string.format("%02d", state.loaded)) + 6
        text(self, "/ " .. tostring(state.capacity), x + countWidth, capacityY,
            Theme.light3, alpha * 0.9, capacityFont)
        if state.jammed then
            local lineHeight = state.unlimited and self.smallHeight or self.ammoHeight
            text(self, "JAMMED", x, y + lineHeight + 1, Theme.red, alpha * 0.85, UIFont.Small)
        end
    end
    if state.offhand then
        local y, texture = self.mainHeight + ROW_GAP, state.offhand:getTex()
        if texture then
            iconCircle(self, INSET + (ICON - SECONDARY_ICON) / 2 - 2,
                y - 2, SECONDARY_ICON + 4, alpha * 0.8, state.offhand)
            itemIcon(self, texture, INSET + (ICON - SECONDARY_ICON) / 2 - 2,
                y - 2, SECONDARY_ICON + 4, alpha * 0.88, Theme.light1)
        end
        local textY = y + math.max(0, math.floor((SECONDARY_ICON - self.smallHeight) / 2))
        local battery, batteryWidth = nil, 0
        if state.offhandBattery ~= nil then
            battery, batteryWidth = self:fitLabel("offhandBattery",
                tostring(math.floor(state.offhandBattery * 100 + 0.5)) .. "%", WIDTH)
            batteryWidth = batteryWidth + 8
        end
        local label, labelWidth = self:fitLabel("offhand", state.offhand:getDisplayName(), WIDTH - x - INSET - batteryWidth)
        text(self, label, x, textY,
            Theme.light3, alpha * 0.9, UIFont.Small)
        if battery then
            text(self, battery, x + labelWidth + 8, textY, TEXT_COLOR, alpha * 0.7, UIFont.Small)
        end
    end
end

local function inCircle(x, y, left, top, diameter)
    if not x or not y then return false end
    local radius = diameter / 2
    return (x - left - radius)^2 + (y - top - radius)^2 <= radius^2
end

function HUD:lightAt(x, y)
    local player = getSpecificPlayer(self.playerNum)
    local wheel = RadialReach and RadialReach.wheels and RadialReach.wheels[self.playerNum]
    if not self.state or not Options.enabled("weaponHUD") or not player
        or player:isDead() or isGamePaused() or (wheel and wheel.open) then return nil end
    local primary, secondary = player:getPrimaryHandItem(), player:getSecondaryHandItem()
    local item, offhand = primary or secondary, primary and secondary ~= primary and secondary or nil
    -- Reject a stale rendered item if the hands changed between frames.
    if item == self.state.item and self.state.texture and Light.canToggle(item)
        and inCircle(x, y, INSET - 4, 0, ICON + 8) then return item end
    if offhand and offhand == self.state.offhand and offhand:getTex() and Light.canToggle(offhand)
        and inCircle(x, y, INSET + (ICON - SECONDARY_ICON) / 2 - 2,
            self.mainHeight + ROW_GAP - 2, SECONDARY_ICON + 4) then return offhand end
end

function HUD:onMouseDown(x, y)
    self.pressedLight = self:lightAt(x, y)
    return self.pressedLight ~= nil
end

function HUD:onMouseUp(x, y)
    local item = self.pressedLight
    self.pressedLight = nil
    if not item then return false end
    if self:lightAt(x, y) == item then Light.toggle(getSpecificPlayer(self.playerNum), item) end
    return true
end

function HUD:onMouseUpOutside()
    local pressed = self.pressedLight ~= nil
    self.pressedLight = nil
    return pressed
end

HUD.onMouseDoubleClick = HUD.onMouseDown

-- Everything except a deliberate flashlight-circle tap remains click-through.
for _, name in ipairs({ "onMouseDownOutside",
    "onRightMouseDown", "onRightMouseDownOutside", "onRightMouseUp",
    "onRightMouseUpOutside", "onMouseMove", "onMouseMoveOutside" }) do
    HUD[name] = function() return false end
end

function HUD:new(playerNum)
    local small = getTextManager():getFontHeight(UIFont.Small)
    local large = getTextManager():getFontHeight(UIFont.Large)
    local height = math.max(ICON + 8, small + large + 10)
    local panel = ISPanel.new(self, 0, 0, WIDTH, height)
    panel.playerNum, panel.smallHeight, panel.ammoHeight = playerNum, small, large
    panel.mainHeight, panel.background = height, false
    panel:initialise()
    panel:instantiate()
    panel.javaObject:setConsumeMouseEvents(false)
    panel:backMost()
    panel:addToUIManager()
    return panel
end

function HUD.active(playerNum)
    return Options.enabled("weaponHUD") and HUD.panels[playerNum] ~= nil
end

function HUD.ensure(playerNum)
    if not HUD.panels[playerNum] and getSpecificPlayer(playerNum) then
        HUD.panels[playerNum] = HUD:new(playerNum)
    end
end

function HUD.install()
    Events.OnCreatePlayer.Add(HUD.ensure)
    Events.OnGameStart.Add(function()
        for playerNum = 0, getNumActivePlayers() - 1 do HUD.ensure(playerNum) end
    end)
end

return HUD

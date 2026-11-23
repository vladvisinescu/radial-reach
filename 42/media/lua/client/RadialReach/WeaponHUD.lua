require "ISUI/ISPanel"
local Options = require "RadialReach/Options"
local Data = require "RadialReach/WeaponHUDData"
local Theme = require "RadialReach/Theme"
local Infinity = require "RadialReach/Infinity"
local Light = require "RadialReach/HeldLight"
local HUD = ISPanel:derive("RadialReachWeaponHUD")
HUD.panels = {}
local WIDTH, INSET, ICON, SECONDARY_ICON = 244, 8, 48, 32
local SECONDARY_X = INSET + ICON - SECONDARY_ICON -- Right-align the two circle rims.
local INNER_ICON_RATIO = 0.88 / math.sqrt(2)
local ROW_GAP = 6
local TEXT_GAP, LINE_GAP = 8, 2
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
    local lines = self.state.loaded ~= nil and (self.state.jammed and 3 or 2) or 1
    self.textHeight = lines * self.smallHeight + (lines - 1) * LINE_GAP
    self.mainHeight = math.max(ICON + 8, self.textHeight + 8)
    self.mainY = self.state.attachedLight and ROW_GAP + math.max(SECONDARY_ICON, self.smallHeight) + 4 or 0
    local height = self.mainHeight
        + self.mainY
        + (self.state.offhand and ROW_GAP + math.max(SECONDARY_ICON, self.smallHeight) + 4 or 0)
    self:setHeight(height)
    self:setX(getPlayerScreenLeft(self.playerNum) + 22)
    self:setY(bottomEdge(self.playerNum) - height)
end

local function overlapsInventory(hud, inventory)
    if not inventory or inventory.isCollapsed or not inventory:isReallyVisible() then return false end
    local x, y = inventory:getAbsoluteX(), inventory:getAbsoluteY()
    return hud.x < x + inventory:getWidth() and hud.x + hud.width > x
        and hud.y < y + inventory:getHeight() and hud.y + hud.height > y
end

function HUD:inventoryOverlaps()
    local data = getPlayerData(self.playerNum)
    return data and (overlapsInventory(self, data.playerInventory)
        or overlapsInventory(self, data.lootInventory))
end

function HUD:prerender()
    local state = self.state
    if not state then return end
    if self:inventoryOverlaps() then
        self.pressedLight = nil
        return
    end
    local alpha, x = self.opacity, INSET + ICON + 8
    local mainY = self.mainY
    local nameY = mainY + math.floor((self.mainHeight - self.textHeight) / 2)
    local ammoY = nameY + self.smallHeight + LINE_GAP
    if state.texture then
        iconCircle(self, INSET - 4, mainY, ICON + 8, alpha, state.item)
        itemIcon(self, state.texture, INSET - 4, mainY, ICON + 8, alpha * 0.88, Theme.light1)
    end
    local condition, conditionWidth = nil, 0
    local value = state.battery ~= nil and state.battery or state.condition
    if value ~= nil then
        local measured
        condition, measured = self:fitLabel("condition", tostring(math.floor(value * 100 + 0.5)) .. "%", WIDTH)
        conditionWidth = measured + TEXT_GAP
    end
    local name, nameWidth = self:fitLabel("main", state.name, WIDTH - x - INSET - conditionWidth)
    text(self, name, x, nameY, TEXT_COLOR, alpha, UIFont.Small)
    if condition then
        text(self, condition, x + nameWidth + TEXT_GAP, nameY, TEXT_COLOR, alpha * 0.7, UIFont.Small)
    end
    if state.loaded ~= nil then
        local color = (state.jammed or (state.loaded == 0 and not state.unlimited)) and Theme.red
            or state.loaded / state.capacity <= 0.25 and not state.unlimited and Theme.orange or TEXT_COLOR
        -- Keep JAM and low-ammo treatment readable without a flashing warning.
        -- Match the melee name/condition row: one small font, a shared baseline
        -- and native spaces around the slash. Center the whole text block.
        local count = string.format("%02d", state.loaded)
        if state.unlimited then
            Infinity.draw(self, x, ammoY, 1, alpha, self.smallHeight, color)
        else
            text(self, count, x, ammoY, color, alpha, UIFont.Small)
        end
        local countWidth = state.unlimited and 14
            or getTextManager():MeasureStringX(UIFont.Small, count)
        local capacity = " / " .. tostring(state.capacity)
        text(self, capacity, x + countWidth, ammoY, TEXT_COLOR, alpha * 0.7, UIFont.Small)
        if state.mode then
            local modeX = x + countWidth + getTextManager():MeasureStringX(UIFont.Small, capacity) + TEXT_GAP
            local mode = self:fitLabel("mode", state.mode, WIDTH - modeX - INSET)
            text(self, mode, modeX, ammoY, TEXT_COLOR, alpha * 0.7, UIFont.Small)
        end
        if state.jammed then
            text(self, "JAMMED", x, ammoY + self.smallHeight + LINE_GAP, Theme.red, alpha * 0.85, UIFont.Small)
        end
    end
    local function smallRow(item, charge, y, prefix)
        local texture = item:getTex()
        if texture then
            iconCircle(self, SECONDARY_X,
                y - 2, SECONDARY_ICON + 4, alpha * 0.8, item)
            itemIcon(self, texture, SECONDARY_X,
                y - 2, SECONDARY_ICON + 4, alpha * 0.88, Theme.light1)
        end
        local textY = y + math.max(0, math.floor((SECONDARY_ICON - self.smallHeight) / 2))
        local battery, batteryWidth = nil, 0
        if charge ~= nil then
            battery, batteryWidth = self:fitLabel(prefix .. "Battery",
                tostring(math.floor(charge * 100 + 0.5)) .. "%", WIDTH)
            batteryWidth = batteryWidth + TEXT_GAP
        end
        local label, labelWidth = self:fitLabel(prefix, item:getDisplayName(), WIDTH - x - INSET - batteryWidth)
        text(self, label, x, textY,
            TEXT_COLOR, alpha, UIFont.Small)
        if battery then
            text(self, battery, x + labelWidth + TEXT_GAP, textY, TEXT_COLOR, alpha * 0.7, UIFont.Small)
        end
    end
    if state.attachedLight then smallRow(state.attachedLight, state.attachedBattery, 2, "attached") end
    if state.offhand then smallRow(state.offhand, state.offhandBattery, mainY + self.mainHeight + ROW_GAP, "offhand") end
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
        or player:isDead() or isGamePaused() or (wheel and wheel.open)
        or self:inventoryOverlaps() then return nil end
    local primary, secondary = player:getPrimaryHandItem(), player:getSecondaryHandItem()
    local item, offhand = primary or secondary, primary and secondary ~= primary and secondary or nil
    local attached = self.state.attachedLight
    if attached and Light.isAttached(player, attached) and attached ~= primary and attached ~= secondary
        and attached:getTex() and Light.canToggle(attached)
        and inCircle(x, y, SECONDARY_X, 0, SECONDARY_ICON + 4) then return attached end
    -- Reject a stale rendered item if the hands changed between frames.
    if item == self.state.item and self.state.texture and Light.canToggle(item)
        and inCircle(x, y, INSET - 4, self.mainY, ICON + 8) then return item end
    if offhand and offhand == self.state.offhand and offhand:getTex() and Light.canToggle(offhand)
        and inCircle(x, y, SECONDARY_X,
            self.mainY + self.mainHeight + ROW_GAP - 2, SECONDARY_ICON + 4) then return offhand end
end

function HUD:onMouseDown(x, y)
    self.pressedLight = self:lightAt(x, y)
    return self.pressedLight ~= nil
end

function HUD:onMouseUp(x, y)
    local item = self.pressedLight
    self.pressedLight = nil
    if not item or self:inventoryOverlaps() then return false end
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
    local height = math.max(ICON + 8, small + 8)
    local panel = ISPanel.new(self, 0, 0, WIDTH, height)
    panel.playerNum, panel.smallHeight = playerNum, small
    panel.mainHeight, panel.textHeight, panel.background = height, small, false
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

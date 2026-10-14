require "ISUI/ISPanel"
local Options = require "RadialReach/Options"
local Data = require "RadialReach/SideStatusData"

local SideStatus = ISPanel:derive("RadialReachSideStatus")
SideStatus.panels = {}

local WIDTH, ICON_SIZE, ICON_GAP, ICON_MARGIN, BAR_WIDTH = 112, 12, 10, 7, 64
local TEXT_INSET = ICON_MARGIN + ICON_SIZE + ICON_GAP
local TURN_MS = 150
local TEXT = { 0.96, 0.96, 0.92 }
local SHADOW = { 0, 0, 0 }
local COLORS = {
    ammo = { 0.82, 0.84, 0.78 },
    jam = { 0.94, 0.38, 0.27 },
    fireMode = { 0.72, 0.76, 0.70 },
    condition = { 0.86, 0.50, 0.29 },
    light = { 0.92, 0.78, 0.34 },
    health = { 0.90, 0.43, 0.38 },
    bleeding = { 0.94, 0.34, 0.34 },
    endurance = { 0.62, 0.76, 0.84 },
    hunger = { 0.86, 0.64, 0.38 },
    thirst = { 0.46, 0.72, 0.86 },
    sleep = { 0.70, 0.66, 0.92 },
    radar = { 0.40, 0.70, 0.45 },
}

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function drawIcon(panel, kind, x, y, color, opacity, opening)
    local red, green, blue = color[1], color[2], color[3]
    local solid, soft = 0.95 * opacity, 0.80 * opacity
    -- Project the icon geometry as well as its anchor toward the hinge.
    local function rect(dx, dy, width, height, alpha)
        panel:drawRect(x + dx * opening, y + dy, width * opening, height,
            alpha, red, green, blue)
    end
    local function polygon(x1, y1, x2, y2, x3, y3, x4, y4)
        panel:drawPolygon(nil, x + x1 * opening, y + y1,
            x + x2 * opening, y + y2, x + x3 * opening, y + y3,
            x + x4 * opening, y + y4, red, green, blue, solid)
    end
    if kind == "ammo" then
        rect(3, 2, 4, 8, solid)
        rect(4, 0, 2, 2, solid)
        rect(2, 10, 6, 2, solid)
    elseif kind == "condition" then
        polygon(5, 0, 10, 6, 5, 12, 0, 6)
    elseif kind == "radar" then
        rect(4, 0, 3, 3, solid)
        rect(0, 9, 3, 3, soft)
        rect(8, 9, 3, 3, soft)
    elseif kind == "light" then
        rect(3, 2, 6, 8, solid)
        rect(5, 0, 2, 2, solid)
        rect(5, 10, 2, 2, solid)
    elseif kind == "health" then
        rect(4, 0, 4, 12, solid)
        rect(0, 4, 12, 4, solid)
    elseif kind == "bleeding" or kind == "thirst" then
        polygon(6, 0, 11, 9, 6, 12, 1, 9)
    elseif kind == "hunger" then
        rect(2, 0, 8, 9, solid)
        rect(4, 9, 4, 3, solid)
    elseif kind == "endurance" then
        polygon(7, 0, 3, 6, 6, 6, 3, 12)
    elseif kind == "jam" then
        rect(5, 0, 2, 8, solid)
        rect(5, 10, 2, 2, solid)
    elseif kind == "fireMode" then
        rect(0, 0, 3, 12, solid)
        rect(5, 0, 3, 12, solid)
        rect(10, 0, 2, 12, solid)
    elseif kind == "sleep" then
        rect(3, 0, 8, 2, solid)
        rect(1, 2, 3, 8, solid)
        rect(3, 10, 8, 2, solid)
    end
end

local function drawSleepBar(panel, x, y, span, fill, side, color, opacity)
    local width = math.floor(span * clamp(fill, 0, 1) + 0.5)
    local endX = side > 0 and x + span - 2 or x
    panel:drawRect(endX, y - 2, 2, 10, 0.58 * opacity,
        color[1], color[2], color[3])
    if width > 0 then
        local fillX = side > 0 and x or x + span - width
        panel:drawRect(fillX + 1, y + 1, width, 6, 0.92 * opacity, 0, 0, 0)
        panel:drawRect(fillX, y, width, 6, 0.95 * opacity,
            color[1], color[2], color[3])
    end
end

local function drawValue(panel, value, x, y, side, opacity, opening)
    local width = getTextManager():MeasureStringX(UIFont.Dialogue, value)
    local left = side > 0 and x or x - width * opening
    local top = y + panel.fontHeight * (1 - opening) / 2
    panel:drawTextZoomed(value, left + 1, top + 1, opening,
        0, 0, 0, 0.95 * opacity, UIFont.Dialogue)
    panel:drawTextZoomed(value, left, top, opening,
        TEXT[1], TEXT[2], TEXT[3], opacity, UIFont.Dialogue)
end

function SideStatus:update()
    local player = getSpecificPlayer(self.playerNum)
    local wheel = RadialReach and RadialReach.wheels and RadialReach.wheels[self.playerNum]
    if not Options.enabled("sideStatus") or not player or player:isDead()
        or player:getVehicle() or isGamePaused() or (wheel and wheel.open) then
        self.rows = {}
        self.swing = nil
        return
    end
    local now = getTimestampMs()
    self.rows = Data.rows(player, now, Options.enabled)
    if #self.rows == 0 then self.swing = nil; return end

    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local screenX = isoToScreenX(self.playerNum, px, py, pz)
    local screenY = isoToScreenY(self.playerNum, px, py, pz)
    local forwardX, forwardY = player:getForwardDirectionX(), player:getForwardDirectionY()
    local aimX = isoToScreenX(self.playerNum, px + forwardX, py + forwardY, pz) - screenX
    local aimY = isoToScreenY(self.playerNum, px + forwardX, py + forwardY, pz) - screenY
    local length = math.sqrt(aimX * aimX + aimY * aimY)
    if length > 0.001 then
        local targetSide = self.targetSide
        if math.abs(aimX) > 0.001 then targetSide = aimX > 0 and -1 or 1 end
        targetSide = targetSide or 1
        self.targetSide = targetSide
        -- A signed projection closes the whole readout toward its player-side
        -- hinge before it reopens on the opposite side. Keep static angles legible.
        local targetSwing = targetSide * (0.85 + 0.15 * math.abs(aimX) / length)
        if self.swing == nil then
            self.swing = targetSwing
        else
            local elapsed = math.max(0, now - (self.lastMotionMs or now))
            local blend = clamp(elapsed / TURN_MS, 0, 0.4)
            self.swing = self.swing + (targetSwing - self.swing) * blend
        end
        self.lastMotionMs = now
    end
    self.swing = self.swing or self.side
    if math.abs(self.swing) > 0.001 then self.side = self.swing > 0 and 1 or -1 end
    self.opening = math.abs(self.swing)
    self.opacity = clamp(self.opening / 0.10, 0, 1)

    local zoom = math.max(0.5, getCore():getZoom(self.playerNum))
    local height = #self.rows * self.rowHeight + 4
    self:setHeight(height)
    local left, top = getPlayerScreenLeft(self.playerNum), getPlayerScreenTop(self.playerNum)
    local right = left + getPlayerScreenWidth(self.playerNum)
    local bottom = top + getPlayerScreenHeight(self.playerNum)
    local x = screenX + self.side * 34 * self.opening / zoom
    if self.side < 0 then x = x - WIDTH end
    self:setX(math.floor(clamp(x, left + 6, right - WIDTH - 6) + 0.5))
    self:setY(math.floor(clamp(screenY - 82 / zoom - height / 2,
        top + 6, bottom - height - 6) + 0.5))
end

function SideStatus:prerender()
    if not self.rows or #self.rows == 0 or self.opacity <= 0 then return end
    local opening, opacity = self.opening, self.opacity
    for index, row in ipairs(self.rows) do
        local y = 2 + (index - 1) * self.rowHeight
        local color = COLORS[row.kind]
        local textY = y + 2
        local iconY = textY + math.floor((self.fontHeight - ICON_SIZE) / 2) + 1
        local barY = textY + math.floor((self.fontHeight - 6) / 2) + 1
        local iconX, valueX
        if self.side > 0 then
            iconX = math.floor(ICON_MARGIN * opening + 0.5)
            valueX = math.floor(TEXT_INSET * opening + 0.5)
        else
            iconX = WIDTH - math.floor((ICON_MARGIN + ICON_SIZE) * opening + 0.5)
            valueX = WIDTH - math.floor(TEXT_INSET * opening + 0.5)
        end
        drawIcon(self, row.kind, iconX + 1, iconY + 1, SHADOW, opacity, opening)
        drawIcon(self, row.kind, iconX, iconY, color, opacity, opening)
        if row.kind == "sleep" then
            local span = math.floor(BAR_WIDTH * opening + 0.5)
            local barX = self.side > 0 and valueX or valueX - span
            drawSleepBar(self, barX, barY, span, row.fill, self.side, color, opacity)
        else
            drawValue(self, row.value, valueX, textY, self.side, opacity, opening)
        end
    end
end

function SideStatus:new(playerNum)
    local fontHeight = getTextManager():getFontHeight(UIFont.Dialogue)
    local rowHeight = math.max(fontHeight, ICON_SIZE) + 3
    local panel = ISPanel.new(self, 0, 0, WIDTH, rowHeight + 4)
    panel.playerNum, panel.side, panel.rows = playerNum, 1, {}
    panel.fontHeight, panel.rowHeight = fontHeight, rowHeight
    panel.background = false
    panel:initialise()
    panel:instantiate()
    panel.javaObject:setConsumeMouseEvents(false)
    panel:addToUIManager()
    return panel
end

function SideStatus.ensure(playerNum)
    if SideStatus.panels[playerNum] or not getSpecificPlayer(playerNum) then return end
    SideStatus.panels[playerNum] = SideStatus:new(playerNum)
end

function SideStatus.install()
    Events.OnCreatePlayer.Add(SideStatus.ensure)
    Events.OnGameStart.Add(function()
        for playerNum = 0, getNumActivePlayers() - 1 do SideStatus.ensure(playerNum) end
    end)
end

return SideStatus

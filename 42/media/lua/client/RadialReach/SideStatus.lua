require "ISUI/ISPanel"
local Options = require "RadialReach/Options"
local Data = require "RadialReach/SideStatusData"

local SideStatus = ISPanel:derive("RadialReachSideStatus")
SideStatus.panels = {}

local WIDTH, ICON_SIZE, ICON_GAP, ICON_MARGIN, BAR_WIDTH = 112, 12, 10, 7, 64
local TEXT_INSET = ICON_MARGIN + ICON_SIZE + ICON_GAP
local TEXT = { 0.96, 0.96, 0.92 }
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

local function drawIcon(panel, kind, x, y, color)
    local red, green, blue = color[1], color[2], color[3]
    if kind == "ammo" then
        panel:drawRect(x + 3, y + 2, 4, 8, 0.95, red, green, blue)
        panel:drawRect(x + 4, y, 2, 2, 0.95, red, green, blue)
        panel:drawRect(x + 2, y + 10, 6, 2, 0.95, red, green, blue)
    elseif kind == "condition" then
        panel:drawPolygon(nil, x + 5, y, x + 10, y + 6,
            x + 5, y + 12, x, y + 6, red, green, blue, 0.95)
    elseif kind == "radar" then
        panel:drawRect(x + 4, y, 3, 3, 0.95, red, green, blue)
        panel:drawRect(x, y + 9, 3, 3, 0.80, red, green, blue)
        panel:drawRect(x + 8, y + 9, 3, 3, 0.80, red, green, blue)
    elseif kind == "light" then
        panel:drawRect(x + 3, y + 2, 6, 8, 0.95, red, green, blue)
        panel:drawRect(x + 5, y, 2, 2, 0.95, red, green, blue)
        panel:drawRect(x + 5, y + 10, 2, 2, 0.95, red, green, blue)
    elseif kind == "health" then
        panel:drawRect(x + 4, y, 4, 12, 0.95, red, green, blue)
        panel:drawRect(x, y + 4, 12, 4, 0.95, red, green, blue)
    elseif kind == "bleeding" or kind == "thirst" then
        panel:drawPolygon(nil, x + 6, y, x + 11, y + 9,
            x + 6, y + 12, x + 1, y + 9, red, green, blue, 0.95)
    elseif kind == "hunger" then
        panel:drawRect(x + 2, y, 8, 9, 0.95, red, green, blue)
        panel:drawRect(x + 4, y + 9, 4, 3, 0.95, red, green, blue)
    elseif kind == "endurance" then
        panel:drawPolygon(nil, x + 7, y, x + 3, y + 6,
            x + 6, y + 6, x + 3, y + 12, red, green, blue, 0.95)
    elseif kind == "jam" then
        panel:drawRect(x + 5, y, 2, 8, 0.95, red, green, blue)
        panel:drawRect(x + 5, y + 10, 2, 2, 0.95, red, green, blue)
    elseif kind == "fireMode" then
        panel:drawRect(x, y, 3, 12, 0.95, red, green, blue)
        panel:drawRect(x + 5, y, 3, 12, 0.95, red, green, blue)
        panel:drawRect(x + 10, y, 2, 12, 0.95, red, green, blue)
    elseif kind == "sleep" then
        panel:drawRect(x + 3, y, 8, 2, 0.95, red, green, blue)
        panel:drawRect(x + 1, y + 2, 3, 8, 0.95, red, green, blue)
        panel:drawRect(x + 3, y + 10, 8, 2, 0.95, red, green, blue)
    end
end

local function drawSleepBar(panel, x, y, fill, side, color)
    local width = math.floor(BAR_WIDTH * clamp(fill, 0, 1) + 0.5)
    local endX = side > 0 and x + BAR_WIDTH - 2 or x
    panel:drawRect(endX, y - 2, 2, 10, 0.58,
        color[1], color[2], color[3])
    if width > 0 then
        local fillX = side > 0 and x or x + BAR_WIDTH - width
        panel:drawRect(fillX + 1, y + 1, width, 6, 0.92, 0, 0, 0)
        panel:drawRect(fillX, y, width, 6, 0.95,
            color[1], color[2], color[3])
    end
end

local function drawValue(panel, value, x, y, side)
    if side > 0 then
        panel:drawText(value, x + 1, y + 1, 0, 0, 0, 0.95, UIFont.Dialogue)
        panel:drawText(value, x, y, TEXT[1], TEXT[2], TEXT[3], 1, UIFont.Dialogue)
    else
        panel:drawTextRight(value, x + 1, y + 1, 0, 0, 0, 0.95, UIFont.Dialogue)
        panel:drawTextRight(value, x, y, TEXT[1], TEXT[2], TEXT[3], 1, UIFont.Dialogue)
    end
end

function SideStatus:update()
    local player = getSpecificPlayer(self.playerNum)
    local wheel = RadialReach and RadialReach.wheels and RadialReach.wheels[self.playerNum]
    if not Options.enabled("sideStatus") or not player or player:isDead()
        or player:getVehicle() or isGamePaused() or (wheel and wheel.open) then
        self.rows = {}
        return
    end
    self.rows = Data.rows(player, getTimestampMs(), Options.enabled)
    if #self.rows == 0 then return end

    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local screenX = isoToScreenX(self.playerNum, px, py, pz)
    local screenY = isoToScreenY(self.playerNum, px, py, pz)
    local forwardX, forwardY = player:getForwardDirectionX(), player:getForwardDirectionY()
    local aimX = isoToScreenX(self.playerNum, px + forwardX, py + forwardY, pz) - screenX
    local aimY = isoToScreenY(self.playerNum, px + forwardX, py + forwardY, pz) - screenY
    local length = math.sqrt(aimX * aimX + aimY * aimY)
    if length > 0.001 then
        if math.abs(aimX) > 0.001 then self.side = aimX > 0 and -1 or 1 end
        self.skew = clamp(aimY / length * 4, -4, 4)
    end

    local zoom = math.max(0.5, getCore():getZoom(self.playerNum))
    local height = #self.rows * self.rowHeight + 4
    self:setHeight(height)
    local left, top = getPlayerScreenLeft(self.playerNum), getPlayerScreenTop(self.playerNum)
    local right = left + getPlayerScreenWidth(self.playerNum)
    local bottom = top + getPlayerScreenHeight(self.playerNum)
    local x = screenX + self.side * 34 / zoom
    if self.side < 0 then x = x - WIDTH end
    self:setX(math.floor(clamp(x, left + 6, right - WIDTH - 6) + 0.5))
    self:setY(math.floor(clamp(screenY - 82 / zoom - height / 2,
        top + 6, bottom - height - 6) + 0.5))
end

function SideStatus:prerender()
    if not self.rows or #self.rows == 0 then return end
    for index, row in ipairs(self.rows) do
        local y = 2 + (index - 1) * self.rowHeight
        local offset = math.floor((index - (#self.rows + 1) / 2) * self.skew + 0.5)
        local color = COLORS[row.kind]
        local textY = y + 2
        local iconY = textY + math.floor((self.fontHeight - ICON_SIZE) / 2) + 1
        local barY = textY + math.floor((self.fontHeight - 6) / 2) + 1
        local iconX, valueX
        if self.side > 0 then
            iconX = ICON_MARGIN + offset
            valueX = TEXT_INSET + offset
        else
            iconX = WIDTH - ICON_MARGIN - ICON_SIZE + offset
            valueX = WIDTH - TEXT_INSET + offset
        end
        drawIcon(self, row.kind, iconX + 1, iconY + 1, { 0, 0, 0 })
        drawIcon(self, row.kind, iconX, iconY, color)
        if row.kind == "sleep" then
            local barX = self.side > 0 and valueX or valueX - BAR_WIDTH
            drawSleepBar(self, barX, barY, row.fill, self.side, color)
        else
            drawValue(self, row.value, valueX, textY, self.side)
        end
    end
end

function SideStatus:new(playerNum)
    local fontHeight = getTextManager():getFontHeight(UIFont.Dialogue)
    local rowHeight = math.max(fontHeight, ICON_SIZE) + 3
    local panel = ISPanel.new(self, 0, 0, WIDTH, rowHeight + 4)
    panel.playerNum, panel.side, panel.skew, panel.rows = playerNum, 1, 0, {}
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

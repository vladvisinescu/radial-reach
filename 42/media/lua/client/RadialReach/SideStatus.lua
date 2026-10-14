require "ISUI/ISPanel"
local Options = require "RadialReach/Options"
local Data = require "RadialReach/SideStatusData"
local Theme = require "RadialReach/Theme"

local SideStatus = ISPanel:derive("RadialReachSideStatus")
SideStatus.panels = {}

local WIDTH, ICON_SIZE, ICON_GAP, ICON_MARGIN, BAR_WIDTH = 112, 12, 5, 7, 64
local TEXT_INSET = ICON_MARGIN + ICON_SIZE + ICON_GAP
local AIM_TEXT_INSET = ICON_MARGIN + ICON_SIZE + 6
local FADE_HALF_MS = 45
local IDLE_FADE_MS = 3000
local AIM_OFFSET_X, AIM_MIN_OFFSET_X = 80, 20
local TEXT = Theme.light1
local SHADOW = Theme.dark0
local COLORS = {
    ammo = Theme.light2,
    jam = Theme.red,
    fireMode = Theme.aqua,
    condition = Theme.orange,
    light = Theme.yellow,
    health = Theme.red,
    bleeding = Theme.red,
    endurance = Theme.aqua,
    hunger = Theme.yellow,
    thirst = Theme.blue,
    sleep = Theme.purple,
    radar = Theme.green,
    threat = Theme.red,
    wound = Theme.red,
}

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function canUseAimCursor(playerNum)
    if playerNum ~= 0 or isSteamRunningOnSteamDeck()
        or not (isSystemMacOS() or isSystemWindows() or isSystemLinux()) then
        return false
    end
    return not (JoypadState and JoypadState.players and JoypadState.players[playerNum + 1])
end

local function rowHeight(panel, row)
    if panel.cursorMode and row.kind == "ammo" then return panel.aimAmmoRowHeight end
    return panel.rowHeight
end

local function contentHeight(panel)
    local height = 4
    for _, row in ipairs(panel.rows) do height = height + rowHeight(panel, row) end
    return height
end

local function positionAtAimCursor(panel)
    local cursorX, cursorY = getMouseX(), getMouseY()
    local right = getPlayerScreenLeft(panel.playerNum) + getPlayerScreenWidth(panel.playerNum)
    local top = getPlayerScreenTop(panel.playerNum)
    local bottom = top + getPlayerScreenHeight(panel.playerNum)
    local height = contentHeight(panel)
    local availableX = right - WIDTH - 6
    panel.opacity = cursorX + AIM_MIN_OFFSET_X <= availableX and 1 or 0
    if panel.opacity <= 0 then return end
    panel:setX(math.floor(math.min(cursorX + AIM_OFFSET_X, availableX) + 0.5))
    panel:setY(math.floor(clamp(cursorY - height / 2,
        top + 6, bottom - height - 6) + 0.5))
end

local function drawIcon(panel, kind, x, y, color, opacity)
    local red, green, blue = color[1], color[2], color[3]
    local solid, soft = 0.95 * opacity, 0.80 * opacity
    if kind == "ammo" then
        panel:drawRect(x + 3, y + 2, 4, 8, solid, red, green, blue)
        panel:drawRect(x + 4, y, 2, 2, solid, red, green, blue)
        panel:drawRect(x + 2, y + 10, 6, 2, solid, red, green, blue)
    elseif kind == "condition" then
        panel:drawPolygon(nil, x + 5, y, x + 10, y + 6,
            x + 5, y + 12, x, y + 6, red, green, blue, solid)
    elseif kind == "radar" or kind == "threat" then
        -- An uneven head and broken jaw read as a zombie at this icon size.
        panel:drawRect(x + 3, y, 5, 2, solid, red, green, blue)
        panel:drawRect(x + 2, y + 2, 8, 2, solid, red, green, blue)
        panel:drawRect(x + 1, y + 4, 3, 2, solid, red, green, blue)
        panel:drawRect(x + 5, y + 4, 2, 2, solid, red, green, blue)
        panel:drawRect(x + 8, y + 4, 3, 2, solid, red, green, blue)
        panel:drawRect(x + 1, y + 6, 10, 1, solid, red, green, blue)
        panel:drawRect(x + 2, y + 7, 8, 1, solid, red, green, blue)
        panel:drawRect(x + 3, y + 8, 6, 2, soft, red, green, blue)
        panel:drawRect(x + 3, y + 10, 2, 2, soft, red, green, blue)
        panel:drawRect(x + 6, y + 10, 3, 1, soft, red, green, blue)
        panel:drawRect(x + 7, y + 11, 2, 1, soft, red, green, blue)
    elseif kind == "light" then
        panel:drawRect(x + 3, y + 2, 6, 8, solid, red, green, blue)
        panel:drawRect(x + 5, y, 2, 2, solid, red, green, blue)
        panel:drawRect(x + 5, y + 10, 2, 2, solid, red, green, blue)
    elseif kind == "health" or kind == "wound" then
        panel:drawRect(x + 4, y, 4, 12, solid, red, green, blue)
        panel:drawRect(x, y + 4, 12, 4, solid, red, green, blue)
    elseif kind == "bleeding" or kind == "thirst" then
        panel:drawPolygon(nil, x + 6, y, x + 11, y + 9,
            x + 6, y + 12, x + 1, y + 9, red, green, blue, solid)
    elseif kind == "hunger" then
        panel:drawRect(x + 2, y, 8, 9, solid, red, green, blue)
        panel:drawRect(x + 4, y + 9, 4, 3, solid, red, green, blue)
    elseif kind == "endurance" then
        panel:drawPolygon(nil, x + 7, y, x + 3, y + 6,
            x + 6, y + 6, x + 3, y + 12, red, green, blue, solid)
    elseif kind == "jam" then
        panel:drawRect(x + 5, y, 2, 8, solid, red, green, blue)
        panel:drawRect(x + 5, y + 10, 2, 2, solid, red, green, blue)
    elseif kind == "fireMode" then
        panel:drawRect(x, y, 3, 12, solid, red, green, blue)
        panel:drawRect(x + 5, y, 3, 12, solid, red, green, blue)
        panel:drawRect(x + 10, y, 2, 12, solid, red, green, blue)
    elseif kind == "sleep" then
        panel:drawRect(x + 3, y, 8, 2, solid, red, green, blue)
        panel:drawRect(x + 1, y + 2, 3, 8, solid, red, green, blue)
        panel:drawRect(x + 3, y + 10, 8, 2, solid, red, green, blue)
    end
end

local function drawSleepBar(panel, x, y, span, fill, side, color, opacity)
    local width = math.floor(span * clamp(fill, 0, 1) + 0.5)
    local endX = side > 0 and x + span - 2 or x
    panel:drawRect(endX, y - 2, 2, 10, 0.58 * opacity,
        color[1], color[2], color[3])
    if width > 0 then
        local fillX = side > 0 and x or x + span - width
        panel:drawRect(fillX + 1, y + 1, width, 6, 0.92 * opacity,
            SHADOW[1], SHADOW[2], SHADOW[3])
        panel:drawRect(fillX, y, width, 6, 0.95 * opacity,
            color[1], color[2], color[3])
    end
end

local function drawValue(panel, value, x, y, side, opacity, font)
    if side > 0 then
        panel:drawText(value, x + 1, y + 1,
            SHADOW[1], SHADOW[2], SHADOW[3], 0.95 * opacity, font)
        panel:drawText(value, x, y, TEXT[1], TEXT[2], TEXT[3], opacity, font)
    else
        panel:drawTextRight(value, x + 1, y + 1,
            SHADOW[1], SHADOW[2], SHADOW[3],
            0.95 * opacity, font)
        panel:drawTextRight(value, x, y, TEXT[1], TEXT[2], TEXT[3],
            opacity, font)
    end
end

function SideStatus:update()
    local player = getSpecificPlayer(self.playerNum)
    local wheel = RadialReach and RadialReach.wheels and RadialReach.wheels[self.playerNum]
    if not Options.enabled("sideStatus") or not player or player:isDead()
        or player:getVehicle() or isGamePaused() or (wheel and wheel.open) then
        self.rows = {}
        self.fade = nil
        self.cursorMode = false
        self.idleSinceMs = nil
        self.idleOpacity = 1
        return
    end
    local now = getTimestampMs()
    self.rows = Data.rows(player, now, Options.enabled)
    local aiming = player:isAiming()
    if aiming or player:isPlayerMoving() then
        self.idleSinceMs = nil
        self.idleOpacity = 1
    else
        self.idleSinceMs = self.idleSinceMs or now
        local delay = Options.enabled("sideStatusQuickHide") and 5000 or 20000
        local elapsed = math.max(0, now - self.idleSinceMs - delay)
        self.idleOpacity = 1 - clamp(elapsed / IDLE_FADE_MS, 0, 1)
        if self.idleOpacity <= 0 then
            self.rows = Data.stationaryRows(self.rows)
        end
    end
    if #self.rows == 0 then
        self.fade = nil
        self.cursorMode = false
        return
    end

    self.cursorMode = aiming and canUseAimCursor(self.playerNum)
    if self.cursorMode then
        self.font = UIFont.Small
        self.fontHeight = self.aimFontHeight
        self.rowHeight = self.aimRowHeight
        self.textInset = AIM_TEXT_INSET
    else
        self.font = UIFont.Dialogue
        self.fontHeight = self.normalFontHeight
        self.rowHeight = self.normalRowHeight
        self.textInset = TEXT_INSET
    end

    local zoom = math.max(0.5, getCore():getZoom(self.playerNum))
    local height = contentHeight(self)
    self:setHeight(height)
    local left, top = getPlayerScreenLeft(self.playerNum), getPlayerScreenTop(self.playerNum)
    local right = left + getPlayerScreenWidth(self.playerNum)
    local bottom = top + getPlayerScreenHeight(self.playerNum)
    if self.cursorMode then
        self.fade = nil
        self.opacity = 1
        return
    end

    local px, py, pz = player:getX(), player:getY(), player:getZ()
    local screenX = isoToScreenX(self.playerNum, px, py, pz)
    local screenY = isoToScreenY(self.playerNum, px, py, pz)
    local forwardX, forwardY = player:getForwardDirectionX(), player:getForwardDirectionY()
    local aimX = isoToScreenX(self.playerNum, px + forwardX, py + forwardY, pz) - screenX
    if math.abs(aimX) > 0.001 then self.targetSide = aimX > 0 and -1 or 1 end
    local targetSide = self.targetSide or self.side
    if aiming then
        self.fade = targetSide
    elseif self.fade == nil then
        self.fade = targetSide
    else
        local step = math.max(0, now - (self.lastFadeMs or now)) / FADE_HALF_MS
        if targetSide > self.fade then
            self.fade = math.min(targetSide, self.fade + step)
        else
            self.fade = math.max(targetSide, self.fade - step)
        end
    end
    self.lastFadeMs = now
    -- Signed opacity fades out on the old side and back in on the new side.
    -- The position and glyph geometry stay fixed until the invisible midpoint.
    self.side = self.fade > 0 and 1 or self.fade < 0 and -1 or targetSide
    self.opacity = math.abs(self.fade)

    local x = screenX + self.side * 34 / zoom
    if self.side < 0 then x = x - WIDTH end
    self:setX(math.floor(clamp(x, left + 6, right - WIDTH - 6) + 0.5))
    self:setY(math.floor(clamp(screenY - 82 / zoom - height / 2,
        top + 6, bottom - height - 6) + 0.5))
end

function SideStatus:prerender()
    -- UI update can run behind mouse rendering. Read the cursor at draw time.
    if self.cursorMode and self.rows and #self.rows > 0 then
        positionAtAimCursor(self)
    end
    if not self.rows or #self.rows == 0 or self.opacity <= 0 then return end
    local side = self.cursorMode and 1 or self.side
    local y = 2
    for _, row in ipairs(self.rows) do
        local opacity = self.opacity * (row.critical and 1 or self.idleOpacity)
        local textOpacity = 0.60 * opacity
        local ammoAim = self.cursorMode and row.kind == "ammo"
        local font = ammoAim and UIFont.Large or self.font
        local fontHeight = ammoAim and self.aimAmmoFontHeight or self.fontHeight
        local height = rowHeight(self, row)
        local color = COLORS[row.kind]
        local textY = y + 2
        local iconY = textY + math.floor((fontHeight - ICON_SIZE) / 2) + 1
        local barY = textY + math.floor((fontHeight - 6) / 2) + 1
        local iconX, valueX
        if side > 0 then
            iconX = ICON_MARGIN
            valueX = self.textInset
        else
            iconX = WIDTH - ICON_MARGIN - ICON_SIZE
            valueX = WIDTH - self.textInset
        end
        if opacity > 0 then
            drawIcon(self, row.kind, iconX + 1, iconY + 1, SHADOW, opacity)
            drawIcon(self, row.kind, iconX, iconY, color, opacity)
            if row.kind == "sleep" then
                local barX = side > 0 and valueX or valueX - BAR_WIDTH
                drawSleepBar(self, barX, barY, BAR_WIDTH, row.fill, side, color, opacity)
            else
                drawValue(self, row.value, valueX, textY, side, textOpacity, font)
            end
        end
        y = y + height
    end
end

function SideStatus:new(playerNum)
    local fontHeight = getTextManager():getFontHeight(UIFont.Dialogue)
    local aimFontHeight = getTextManager():getFontHeight(UIFont.Small)
    local aimAmmoFontHeight = getTextManager():getFontHeight(UIFont.Large)
    local rowHeight = math.max(fontHeight, ICON_SIZE) + 3
    local panel = ISPanel.new(self, 0, 0, WIDTH, rowHeight + 4)
    panel.playerNum, panel.side, panel.rows = playerNum, 1, {}
    panel.idleOpacity = 1
    panel.font, panel.fontHeight, panel.rowHeight = UIFont.Dialogue, fontHeight, rowHeight
    panel.normalFontHeight, panel.normalRowHeight = fontHeight, rowHeight
    panel.aimFontHeight = aimFontHeight
    panel.aimRowHeight = math.max(aimFontHeight - 1, ICON_SIZE + 3)
    panel.aimAmmoFontHeight = aimAmmoFontHeight
    -- Native fonts leave space below their visible glyphs; keep the rows close.
    panel.aimAmmoRowHeight = math.max(panel.aimRowHeight, aimAmmoFontHeight - 5)
    panel.textInset = TEXT_INSET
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

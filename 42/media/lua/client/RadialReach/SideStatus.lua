require "ISUI/ISPanel"
local Options = require "RadialReach/Options"
local Data = require "RadialReach/SideStatusData"
local Theme = require "RadialReach/Theme"
local Infinity = require "RadialReach/Infinity"

local SideStatus = ISPanel:derive("RadialReachSideStatus")
SideStatus.panels = {}

local WIDTH, ICON_SIZE, ICON_GAP, ICON_MARGIN = 112, 12, 5, 7
local TEXT_INSET = ICON_MARGIN + ICON_SIZE + ICON_GAP
local AIM_TEXT_INSET = ICON_MARGIN + ICON_SIZE + 6
local FADE_HALF_MS = 45
local IDLE_FADE_MS = 3000
local AIM_OFFSET_X, AIM_MIN_OFFSET_X = 80, 20
local TEXT = Theme.light1
local SHADOW = Theme.dark0
local COLORS = { normal = Theme.light1, warning = Theme.orange, critical = Theme.red }

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function viewpointActive()
    local view = Viewpoint and Viewpoint.View
    if not view or type(view.next) ~= "function" then return false end
    -- Installed Viewpoint's read-only query returns "first" in isometric,
    -- "third" in first person, and "isometric" in third person.
    local ok, nextView = pcall(view.next)
    return ok and (nextView == "third" or nextView == "isometric")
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
        -- Three Zs rise and grow across the existing 12-pixel icon area.
        for index = 0, 2 do
            local left, top = x + index * 4, y + 8 - index * 4
            local width, height = index == 2 and 4 or 3, 4 + index
            panel:drawRect(left, top, width, 1, solid, red, green, blue)
            panel:drawPolygon(nil,
                left + width - 1, top + 1, left + width, top + 1,
                left + 1, top + height - 1, left, top + height - 1,
                red, green, blue, solid)
            panel:drawRect(left, top + height - 1, width, 1, solid, red, green, blue)
        end
    end
end

local function drawValue(panel, value, x, y, side, opacity, font, color)
    if side > 0 then
        panel:drawText(value, x + 1, y + 1,
            SHADOW[1], SHADOW[2], SHADOW[3], 0.95 * opacity, font)
        panel:drawText(value, x, y, color[1], color[2], color[3], opacity, font)
    else
        panel:drawTextRight(value, x + 1, y + 1,
            SHADOW[1], SHADOW[2], SHADOW[3],
            0.95 * opacity, font)
        panel:drawTextRight(value, x, y, color[1], color[2], color[3],
            opacity, font)
    end
end

-- UIElement treats a nil Lua mouse-handler result as consumed, even with
-- consumeMouseEvents disabled. This overlay must explicitly pass input through.
function SideStatus:onMouseDown() return false end
function SideStatus:onMouseDownOutside() return false end
function SideStatus:onMouseUp() return false end
function SideStatus:onMouseUpOutside() return false end
function SideStatus:onMouseDoubleClick() return false end
function SideStatus:onRightMouseDown() return false end
function SideStatus:onRightMouseDownOutside() return false end
function SideStatus:onRightMouseUp() return false end
function SideStatus:onRightMouseUpOutside() return false end
function SideStatus:onMouseMove() return false end
function SideStatus:onMouseMoveOutside() return false end

function SideStatus:update()
    if self.aimOnly then return end
    if self.aimPanel then self.aimPanel.rows = {} end
    local player = getSpecificPlayer(self.playerNum)
    local wheel = RadialReach and RadialReach.wheels and RadialReach.wheels[self.playerNum]
    if viewpointActive() or not Options.enabled("sideStatus") or not player or player:isDead()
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
    self.aiming = aiming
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
    local useAimCursor = aiming and canUseAimCursor(self.playerNum)
    if useAimCursor then
        if not self.aimPanel then self.aimPanel = SideStatus:new(self.playerNum, true) end
        local sideRows, aimRows = {}, {}
        for _, row in ipairs(self.rows) do
            local destination = (row.kind == "ammo" or row.kind == "radar") and aimRows or sideRows
            destination[#destination + 1] = row
        end
        self.rows = sideRows
        self.aimPanel.rows = aimRows
        self.aimPanel.aiming = aiming
        self.aimPanel.idleOpacity = self.idleOpacity
        self.aimPanel:setHeight(contentHeight(self.aimPanel))
    end
    if #self.rows == 0 then
        self.fade = nil
        return
    end

    local zoom = math.max(0.5, getCore():getZoom(self.playerNum))
    local height = contentHeight(self)
    self:setHeight(height)
    local left, top = getPlayerScreenLeft(self.playerNum), getPlayerScreenTop(self.playerNum)
    local right = left + getPlayerScreenWidth(self.playerNum)
    local bottom = top + getPlayerScreenHeight(self.playerNum)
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
        local visual = Options.visual()
        local textOpacity = (self.aiming and math.max(0.90, visual.sideText)
            or visual.sideText) * opacity
        local ammoAim = self.cursorMode and row.kind == "ammo"
        local font = ammoAim and UIFont.Large or self.font
        local fontHeight = ammoAim and self.aimAmmoFontHeight or self.fontHeight
        local height = rowHeight(self, row)
        local color = COLORS[row.severity] or TEXT
        local textY = y + 2
        local iconY = textY + math.floor((fontHeight - ICON_SIZE) / 2) + 1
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
            drawIcon(self, row.kind, iconX, iconY, color, opacity * visual.sideIcon)
            if row.kind == "ammo" and row.value == "∞" then
                Infinity.draw(self, valueX, textY, side, textOpacity, fontHeight, color)
            else
                drawValue(self, row.value, valueX, textY, side, textOpacity, font, color)
            end
        end
        y = y + height
    end
end

function SideStatus:new(playerNum, aimOnly)
    local fontHeight = getTextManager():getFontHeight(UIFont.Dialogue)
    local aimFontHeight = getTextManager():getFontHeight(UIFont.Small)
    local aimAmmoFontHeight = getTextManager():getFontHeight(UIFont.Large)
    local rowHeight = math.max(fontHeight, ICON_SIZE) + 3
    local panel = ISPanel.new(self, 0, 0, WIDTH, rowHeight + 4)
    panel.playerNum, panel.side, panel.rows = playerNum, 1, {}
    panel.idleOpacity = 1
    panel.aimOnly, panel.cursorMode = aimOnly or false, aimOnly or false
    panel.font, panel.fontHeight, panel.rowHeight = UIFont.Dialogue, fontHeight, rowHeight
    panel.normalFontHeight, panel.normalRowHeight = fontHeight, rowHeight
    panel.aimFontHeight = aimFontHeight
    panel.aimRowHeight = math.max(aimFontHeight - 1, ICON_SIZE + 3)
    panel.aimAmmoFontHeight = aimAmmoFontHeight
    -- Native fonts leave space below their visible glyphs; keep the rows close.
    panel.aimAmmoRowHeight = math.max(panel.aimRowHeight, aimAmmoFontHeight - 5)
    panel.textInset = TEXT_INSET
    if aimOnly then
        panel.font, panel.fontHeight = UIFont.Small, aimFontHeight
        panel.rowHeight, panel.textInset = panel.aimRowHeight, AIM_TEXT_INSET
    end
    panel.background = false
    panel:initialise()
    panel:instantiate()
    panel.javaObject:setConsumeMouseEvents(false)
    -- Like vanilla's fishing readout, keep world HUD text behind UI windows.
    -- This also applies to the separately created mouse-aim readout.
    panel:backMost()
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

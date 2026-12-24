require "ISUI/ISPanelJoypad"
local Session = require "RadialReach/Session"
local Input = require "RadialReach/Input"
local Providers = require "RadialReach/Providers"
local CenterAction = require "RadialReach/CenterAction"
local Theme = require "RadialReach/Theme"
local Options = require "RadialReach/Options"
local Icons = require "RadialReach/Icons"
local Infinity = require "RadialReach/Infinity"
local CenterStats = require "RadialReach/CenterStats"
local Breadcrumbs = require "RadialReach/Breadcrumbs"
local DismantlePreview = require "RadialReach/DismantlePreview"
local Sidebar = require "RadialReach/Sidebar"
local SidebarVisibility = require "RadialReach/SidebarVisibility"
local Wheel = ISPanelJoypad:derive("RadialReachWheel")
local LEFT_STICK_DISMISS_ZONE = 0.4
local CENTER_FACETS = 64
local CENTER_RADIUS_INSET = 2
local CENTER_BORDER_WIDTH = 2
local CENTER_CONTENT_PADDING = 18
local SELECTION_RIM_WIDTH = 3
local SECTOR_ICON_SIZE = 42
local DISMANTLE_ICON_SIZE = 56
local WARNING_ARC_FACETS = 6
local IDLE_TIMEOUT_MS = 10000
local GREEN, ORANGE = Theme.green, Theme.orange
local TEXT, DETAIL = Theme.light1, Theme.light3
local CATEGORY_COLOR = Theme.gray
local CATEGORY_OPACITY = 0.40

local function opacity(alpha)
    return math.min(1, alpha * Options.visual().contrast)
end

local function centerSpan(center, radius, y)
    local offset = y - center
    local halfWidth = math.sqrt(math.max(0, radius * radius - offset * offset))
    return center - halfWidth, halfWidth * 2
end

local function drawCenterText(wheel, value, center, radius, y, color, alpha, font, bold)
    font = font or UIFont.Small
    local height = getTextManager():getFontHeight(font)
    local x, width = centerSpan(center, radius, y + height / 2)
    wheel:setStencilRect(x, y, width, height)
    wheel:drawTextCentre(value, center, y, color[1], color[2], color[3],
        opacity(alpha), font)
    if bold then
        -- Keep the native bitmap font and size; a subpixel second pass adds
        -- weight without changing layout or depending on SDF-only UI APIs.
        wheel:drawTextCentre(value, center + 0.6, y, color[1], color[2], color[3],
            opacity(alpha), font)
    end
    wheel:clearStencilRect()
end

local function drawVehicleName(wheel, name, center, radius)
    local manager, font = getTextManager(), UIFont.Small
    local height = manager:getFontHeight(font)
    local _, width = centerSpan(center, radius, center + height + 2)
    width = width - 2 -- Allow for the heavier text inside the circular inset.
    local first, rest = "", {}
    for word in name:gmatch("%S+") do
        local candidate = first == "" and word or first .. " " .. word
        if #rest == 0 and (first == "" or manager:MeasureStringX(font, candidate) <= width) then
            first = candidate
        else
            rest[#rest + 1] = word
        end
    end
    local lines = { first }
    if #rest > 0 then lines[2] = table.concat(rest, " ") end
    for index, line in ipairs(lines) do
        if manager:MeasureStringX(font, line) > width then
            repeat
                -- Remove a complete UTF-8 character, including localized names.
                local last = #line
                while last > 1 and line:byte(last) >= 128 and line:byte(last) < 192 do last = last - 1 end
                line = line:sub(1, last - 1)
            until line == "" or manager:MeasureStringX(font, line .. "…") <= width
            line = line .. "…"
        end
        local y = center - (#lines * height + (#lines - 1) * 4) / 2 + (index - 1) * (height + 4)
        drawCenterText(wheel, line, center, radius, y, TEXT, 0.98, font, true)
    end
end

-- Use the same controller glyphs as vanilla prompts, including the active
-- controller's symbols. Keep action wording beside the badge, not inside it.
local function drawShortcutHint(wheel, hint, center, radius, y, primary, prominent, muted, candidate)
    local button, text = hint:match("^([BXY]):%s*(.*)$")
    local texture = button and Joypad.Texture and Joypad.Texture[button .. "Button"]
    text = texture and text or hint
    local size, gap = prominent and 32 or primary and 28 or 20, 7
    local iconSize = prominent and 24 or 20
    local showIcon = candidate and not candidate.hideHintIcon
    local preview = showIcon and candidate.entry and candidate.entry.dismantlePreview
    local actionTexture = showIcon and not preview and Icons.suggestionTexture(candidate)
    local font = (primary or prominent) and UIFont.Medium or UIFont.Small
    local manager = getTextManager()
    local height = math.max(size, manager:getFontHeight(font))
    local left, available = centerSpan(center, radius, y + height / 2)
    local badgeWidth = texture and size + gap or 0
    local iconWidth = showIcon and iconSize + gap or 0
    local width = math.min(available, badgeWidth + iconWidth + manager:MeasureStringX(font, text))
    local x = center - width / 2
    local alpha = opacity(muted and 0.55 or prominent and 0.98 or primary and 0.90 or 0.42)
    local color = not muted and primary and TEXT or DETAIL
    wheel:setStencilRect(left, y, available, height)
    if texture then
        wheel:drawTextureScaledAspect(texture, x, y + (height - size) / 2,
            size, size, alpha, 1, 1, 1)
    end
    x = x + badgeWidth
    if showIcon then
        if preview then
            DismantlePreview.draw(wheel, preview, x + iconSize / 2, y + height / 2, iconSize, alpha)
        elseif actionTexture then
            wheel:drawTextureScaledAspect(actionTexture, x, y + (height - iconSize) / 2,
                iconSize, iconSize, alpha, 1, 1, 1)
        else
            Icons.draw(wheel, "context", x + iconSize / 2, y + height / 2, iconSize, color, alpha)
        end
    end
    wheel:drawText(text, x + iconWidth, y + (height - manager:getFontHeight(font)) / 2,
        color[1], color[2], color[3], alpha, font)
    wheel:clearStencilRect()
end

local function drawCenterStatus(wheel, status, center, radius, y, primary)
    local font = primary and UIFont.Medium or UIFont.Small
    local manager = getTextManager()
    local height = manager:getFontHeight(font)
    local labelY = y + (height - manager:getFontHeight(UIFont.Small)) / 2
    local x, width = centerSpan(center, radius, y + height / 2)
    local color = status.color or (primary and TEXT or DETAIL)
    wheel:setStencilRect(x, y, width, height)
    wheel:drawText(status.label, x, labelY,
        DETAIL[1], DETAIL[2], DETAIL[3], opacity(primary and 0.62 or 0.48), UIFont.Small)
    if status.value == "∞" then
        Infinity.draw(wheel, x + width - 2, y, -1,
            opacity(primary and 0.98 or 0.78), height, color)
    else
        wheel:drawTextRight(status.value, x + width, y,
            color[1], color[2], color[3], opacity(primary and 0.98 or 0.78), font)
    end
    wheel:clearStencilRect()
end

local function drawQuickStats(wheel, center, radius)
    local values = CenterStats.read(wheel.character)
    local contentRadius = radius - CENTER_BORDER_WIDTH - CENTER_CONTENT_PADDING
    if contentRadius <= 20 then return end
    local scale = math.min(1, contentRadius / 72)
    local function color(value, lowIsBad)
        if value == nil then return DETAIL end
        if lowIsBad then
            return value <= 20 and Theme.red or value <= 40 and ORANGE or TEXT
        end
        return value >= 90 and Theme.red or value >= 70 and ORANGE or TEXT
    end
    local function label(value, x, y, tint, alpha, font)
        if scale == 1 then
            wheel:drawTextCentre(value, x, y, tint[1], tint[2], tint[3],
                opacity(alpha), font)
        else
            local width = getTextManager():MeasureStringX(font, value) * scale
            wheel:drawTextZoomed(value, x - width / 2, y, scale,
                tint[1], tint[2], tint[3], opacity(alpha), font)
        end
    end
    local function metric(name, value, y, lowIsBad)
        local manager, font = getTextManager(), UIFont.Small
        local height = 12 * scale
        local zoom = height / manager:getFontHeight(font)
        local offset = math.max(math.abs(y - center), math.abs(y + height - center))
        local halfWidth = math.sqrt(contentRadius * contentRadius - offset * offset)
        local left, right = center - halfWidth + 4 * scale, center + halfWidth - 4 * scale
        local display = value and tostring(value) .. "%" or "--"
        local nameWidth = manager:MeasureStringX(font, name) * zoom
        local valueWidth = manager:MeasureStringX(font, display) * zoom
        local available = right - left - 8 * scale
        if nameWidth + valueWidth > available then
            zoom = zoom * available / (nameWidth + valueWidth)
            valueWidth = manager:MeasureStringX(font, display) * zoom
        end
        wheel:setStencilRect(left, y, right - left, height)
        wheel:drawTextZoomed(name, left, y, zoom,
            DETAIL[1], DETAIL[2], DETAIL[3], opacity(0.62), font)
        local tint = color(value, lowIsBad)
        wheel:drawTextZoomed(display, right - valueWidth, y, zoom,
            tint[1], tint[2], tint[3], opacity(0.90), font)
        wheel:clearStencilRect()
    end
    label("VITALS", center, center - 61 * scale, DETAIL, 0.55, UIFont.Small)
    label(values.health and tostring(values.health) .. "%" or "--",
        center, center - 41 * scale, color(values.health, true), 0.98, UIFont.Large)
    label("HEALTH", center, center - 9 * scale, DETAIL, 0.70, UIFont.Small)
    local dividerY = center + 13 * scale
    wheel:drawRect(center - contentRadius * 0.57, dividerY, contentRadius * 1.14, 1,
        opacity(0.75), Theme.dark2[1], Theme.dark2[2], Theme.dark2[3])
    metric("ENERGY", values.stamina, center + 18 * scale, true)
    metric("HUNGER", values.hunger, center + 33 * scale, false)
    metric("THIRST", values.thirst, center + 48 * scale, false)
end

local function equipmentStatus(item, player)
    if not item then return nil end
    local status = {}
    if item.isRanged and item:isRanged() then
        local loaded, capacity = item:getCurrentAmmoCount() or 0, item:getMaxAmmo()
        if capacity and capacity > 0 then
            if item:haveChamber() and item:isRoundChambered() then loaded = loaded + 1 end
            local unlimited = player.isUnlimitedAmmo and player:isUnlimitedAmmo()
            status.first = { label = "Ammo",
                value = unlimited and "∞" or tostring(loaded) .. "/" .. tostring(capacity),
                color = unlimited and TEXT or loaded <= 0 and Theme.red
                    or loaded / capacity <= 0.25 and ORANGE or TEXT }
            status.critical = (not unlimited and loaded <= 0) or (item.isJammed and item:isJammed())
            status.warning = not unlimited and loaded / capacity <= 0.25
        end
    end
    if item.IsWeapon and item:IsWeapon() and item.getCondition and item.getConditionMax then
        local current, maximum = item:getCondition(), item:getConditionMax()
        if current and maximum and maximum > 0 then
            status.ratio = math.max(0, math.min(1, current / maximum))
            status.second = { label = "Cond",
                value = tostring(math.floor(status.ratio * 100 + 0.5)) .. "%" }
            status.warning = status.warning or status.ratio <= 0.25
            status.critical = status.critical or current <= 0
        end
    elseif instanceof(item, "DrainableComboItem") and item.getCurrentUsesFloat then
        status.ratio = math.max(0, math.min(1, item:getCurrentUsesFloat() or 0))
        status.second = { label = "CHARGE",
            value = tostring(math.floor(status.ratio * 100 + 0.5)) .. "%" }
        status.warning = status.ratio <= 0.20
    elseif item.getFluidContainer then
        local fluid = item:getFluidContainer()
        if fluid and fluid:getCapacity() > 0 then
            status.ratio = math.max(0, math.min(1, fluid:getAmount() / fluid:getCapacity()))
            status.second = { label = "CONTENTS",
                value = tostring(math.floor(status.ratio * 100 + 0.5)) .. "%" }
        end
    end
    if not status.second and item.getDeviceData then
        local device = item:getDeviceData()
        if device and device.getIsBatteryPowered and device.getHasBattery and device.getPower
            and device:getIsBatteryPowered() then
            status.ratio = device:getHasBattery()
                and math.max(0, math.min(1, device:getPower() or 0)) or 0
            status.second = { label = "BATTERY",
                value = tostring(math.floor(status.ratio * 100 + 0.5)) .. "%" }
            status.warning = status.ratio <= 0.20
        end
    end
    status.warning = status.warning or status.critical
    if status.second and status.ratio and status.ratio <= 0.25 then
        status.second.color = status.ratio <= 0 and Theme.red or ORANGE
    end
    return status
end

function Wheel.layout(width, height)
    local size = math.min(540, width - 32, height - 32)
    return { size = size, center = size / 2, outer = size * 0.37, inner = size * 0.17 }
end

function Wheel:rebuildGeometry()
    local layout = self.layoutData
    local current = Session.page(self.session)
    local count = #current.entries
    self.geometry = {}
    local facets = math.max(4, math.ceil(48 / math.max(1, count)))
    for index = 1, count do
        local geometry = { faces = {}, selectionRimFaces = {} }
        local angle = current.angles[index]
        local direction = angle.center
        local gap = math.min(2 / layout.outer, angle.span * 0.06)
        local start, span = direction - angle.span / 2 + gap, angle.span - gap * 2
        for facet = 1, facets do
            local first = start + span * (facet - 1) / facets
            local last = start + span * facet / facets
            local c = layout.center
            geometry.faces[facet] = {
                c + math.cos(first) * layout.inner, c + math.sin(first) * layout.inner,
                c + math.cos(first) * layout.outer, c + math.sin(first) * layout.outer,
                c + math.cos(last) * layout.outer, c + math.sin(last) * layout.outer,
                c + math.cos(last) * layout.inner, c + math.sin(last) * layout.inner,
            }
            local rimInner = layout.outer - SELECTION_RIM_WIDTH
            geometry.selectionRimFaces[facet] = {
                c + math.cos(first) * rimInner, c + math.sin(first) * rimInner,
                c + math.cos(first) * layout.outer, c + math.sin(first) * layout.outer,
                c + math.cos(last) * layout.outer, c + math.sin(last) * layout.outer,
                c + math.cos(last) * rimInner, c + math.sin(last) * rimInner,
            }
        end
        local radius = (layout.inner + layout.outer) / 2
        geometry.x = layout.center + math.cos(direction) * radius
        geometry.y = layout.center + math.sin(direction) * radius
        local entry = current.entries[index]
        if entry.dismantleTarget and not entry.dismantlePreview then
            geometry.dismantleTexture = entry.texture or Icons.suggestionTexture({ kind = "dismantle" })
        end
        local radialX, radialY = math.cos(direction), math.sin(direction)
        geometry.radialX, geometry.radialY = radialX, radialY
        local tangentX, tangentY = -radialY, radialX
        local markerRadius, markerSize = layout.inner + 17, 5
        local markerX = layout.center + radialX * markerRadius
        local markerY = layout.center + radialY * markerRadius
        geometry.equippedMarker = {
            markerX + radialX * markerSize, markerY + radialY * markerSize,
            markerX + tangentX * markerSize, markerY + tangentY * markerSize,
            markerX - radialX * markerSize, markerY - radialY * markerSize,
            markerX - tangentX * markerSize, markerY - tangentY * markerSize,
        }
        local warningInner, warningOuter = layout.outer + 2, layout.outer + 5
        geometry.warningArcFaces = {}
        for facet = 1, WARNING_ARC_FACETS do
            local first = start + span * (facet - 1) / WARNING_ARC_FACETS
            local last = start + span * facet / WARNING_ARC_FACETS
            geometry.warningArcFaces[facet] = {
                layout.center + math.cos(first) * warningInner,
                layout.center + math.sin(first) * warningInner,
                layout.center + math.cos(first) * warningOuter,
                layout.center + math.sin(first) * warningOuter,
                layout.center + math.cos(last) * warningOuter,
                layout.center + math.sin(last) * warningOuter,
                layout.center + math.cos(last) * warningInner,
                layout.center + math.sin(last) * warningInner,
            }
        end
        self.geometry[index] = geometry
    end
    -- Cache a sufficiently fine center disk and outline so the edge reads as
    -- round at 1280x800 without recalculating trigonometry every frame.
    local center = layout.center
    local radius = layout.inner - CENTER_RADIUS_INSET
    self.centerFaces = {}
    for facet = 1, CENTER_FACETS do
        local first = (facet - 1) * math.pi * 2 / CENTER_FACETS
        local last = facet * math.pi * 2 / CENTER_FACETS
        local x1, y1 = math.cos(first), math.sin(first)
        local x2, y2 = math.cos(last), math.sin(last)
        self.centerFaces[facet] = {
            fill = { center, center,
                center + x1 * radius, center + y1 * radius,
                center + x2 * radius, center + y2 * radius,
                center, center },
            outline = {
                center + x1 * (radius - CENTER_BORDER_WIDTH),
                center + y1 * (radius - CENTER_BORDER_WIDTH),
                center + x1 * radius, center + y1 * radius,
                center + x2 * radius, center + y2 * radius,
                center + x2 * (radius - CENTER_BORDER_WIDTH),
                center + y2 * (radius - CENTER_BORDER_WIDTH) },
        }
    end
end

function Wheel:close()
    if not self.open then return end
    self.open = false
    Input.close(self)
    self:removeFromUIManager()
    -- Release the transient item/world references and native callbacks when
    -- the wheel closes. confirm() retains only its selected entry for dispatch.
    self.session.pages = { { title = "QUICK ACCESS", entries = {} } }
    self.session.selected = nil
    self.equipmentSession, self.sidebarSession = nil, nil
    self.vehicleEntries = nil
    self.centerAction, self.dismantleAction = nil, nil
    self.suggestionsPending, self.firstFrameDrawn = false, false
    self.geometry = {}
    self.centerFaces = {}
    if getJoypadFocus(self.playerNum) == self then
        setJoypadFocus(self.playerNum, nil)
        setPlayerButtonsActive(self.playerNum, true)
        self.character:setJoypadIgnoreAimUntilCentered(true)
    end
end

function Wheel:noteActivity()
    self.lastActivityMs = getTimestampMs()
end

function Wheel:updateIdleTimeout()
    if not self.open then return end
    if getTimestampMs() - self.lastActivityMs > IDLE_TIMEOUT_MS then
        self:close()
    end
end

local function isReleaseAction(entry)
    return entry and entry.enabled ~= false and entry.action
        and not entry.children and not Providers.opensMenu(entry)
end

function Wheel:enter()
    self:noteActivity()
    local entry = Session.highlighted(self.session)
    if self.session.needsCenter then return end
    if entry and entry.enabled ~= false and Providers.isMenu(entry) and not entry.radialReachGathered then
        entry.children = Providers.menuEntries(self.character, entry, getTimestampMs())
        if #entry.children == 0 then self.notice = "No available actions"; return end
        entry.radialReachGathered = true
    end
    if entry and entry.enabled ~= false and not entry.radialReachGathered
        and (entry.action == "context" or entry.action == "vehicle") then
        entry.children = entry.action == "context" and Providers.contextEntries(self.character)
            or Providers.vehicleEntries(self.character)
        entry.radialReachGathered = true
        if #entry.children == 0 then self.notice = "No available actions"; return end
    end
    if Session.enter(self.session) then
        self.vehicleReleasePending = false
        if entry.action == "vehicle" then self.vehicleEntries = entry.children end
        if self.inputMode == "controller" then self:sampleStick() end
        self.notice = nil
        self:rebuildGeometry()
    end
end

function Wheel:hasVehicleHints()
    return self.inputMode == "controller" and self.vehicleAtOpen ~= nil
        and not self.sidebarMode and Session.page(self.session).category == "vehicle"
end

function Wheel:vehicleEngineEntry()
    if not self:hasVehicleHints() or self.character:getVehicle() ~= self.vehicleAtOpen then return nil end
    return Providers.vehicleEngineEntry(self.character, self.vehicleEntries)
end

function Wheel:confirmVehicleEngine()
    self:noteActivity()
    local entry = self:vehicleEngineEntry()
    if not entry then return end
    if Providers.available(self.character, entry, getTimestampMs()) then
        self:close()
        Input.dispatch(self, Providers.execute, self.character, entry)
    else
        self.notice = "Unavailable right now"
    end
end

function Wheel:openVehiclePage()
    if not self.vehicleAtOpen then return end
    for index, entry in ipairs(Session.page(self.session).entries) do
        if entry.action == "vehicle" and entry.enabled ~= false then
            entry.children = Providers.vehicleEntries(self.character)
            entry.radialReachGathered = true
            if #entry.children == 0 then return end
            local needsCenter = self.session.needsCenter
            self.session.selected, self.session.needsCenter = index, false
            Session.enter(self.session)
            self.session.selected, self.session.restored = nil, nil
            self.session.needsCenter, self.session.latched = needsCenter, true
            self.vehicleEntries = entry.children
            self.vehicleReleasePending = self.inputMode == "controller"
            return
        end
    end
end

function Wheel:switchWheel()
    if self.inputMode ~= "controller" or not SidebarVisibility.active(self.playerNum) then return end
    self:noteActivity()
    self.vehicleReleasePending = false
    if self.sidebarMode then
        self.sidebarSession = self.session
        self.session = self.equipmentSession
        self.sidebarMode = false
    else
        self.equipmentSession = self.session
        self.sidebarSession = Session.new(Sidebar.entries(self.character), 0, 0)
        self.session = self.sidebarSession
        self.sidebarMode = true
    end
    self.session.selected, self.session.restored = nil, nil
    self.session.needsCenter, self.session.latched = true, true
    self.notice = nil
    self:rebuildGeometry()
end

function Wheel:back()
    self:noteActivity()
    self.vehicleReleasePending = false
    if Session.back(self.session) then
        if self.inputMode == "mouse" then self.session.needsCenter = false end
        self.notice = nil
        self:rebuildGeometry()
    elseif self.sidebarMode then
        self:switchWheel()
    else
        self:close()
    end
end

function Wheel:confirm()
    self:noteActivity()
    local entry = Session.highlighted(self.session)
    if not entry or entry.enabled == false or self.session.needsCenter then return end
    if Providers.opensMenu(entry) then self:enter(); return end
    local sidebar = entry.action == "sidebar"
    if (sidebar and Sidebar.available(self.character, entry))
        or (not sidebar and Providers.available(self.character, entry, getTimestampMs())) then
        -- Release our input ownership before the native action opens another UI.
        self:close()
        Input.dispatch(self, sidebar and Sidebar.execute or Providers.execute, self.character, entry)
    else
        self.notice = "Unavailable right now"
    end
end

function Wheel:gatherSuggestions()
    if not self.open or self.sidebarMode or not self.suggestionsPending or #self.session.pages ~= 1 then return end
    self.suggestionsPending = false
    self.centerAction, self.dismantleAction = CenterAction.forOpening(self.character)
end

function Wheel:confirmSuggestion(dismantle)
    if self.sidebarMode then return end
    self:noteActivity()
    -- A quick Y/X press must resolve now, even before the first frame.
    self:gatherSuggestions()
    local action = dismantle and self.dismantleAction or (not dismantle and self.centerAction)
    if #self.session.pages ~= 1 or not action then return end
    if CenterAction.prepare(self.character, action) then
        if action.children then
            Session.push(self.session, action.children, action.label, "context")
            self.notice = nil
            if self.inputMode == "mouse" then self.session.needsCenter = false end
            self:rebuildGeometry()
            return
        end
        self:close()
        Input.dispatch(self, CenterAction.execute, self.character, action)
    else
        self.notice = "Unavailable right now"
        if dismantle then self.dismantleAction = nil else self.centerAction = nil end
    end
end

function Wheel:sampleStick()
    local data = getJoypadData(self.playerNum)
    if not data then return nil, nil end
    local x, y = getJoypadAimingAxisX(data.id), getJoypadAimingAxisY(data.id)
    if (x - self.lastStickX) ^ 2 + (y - self.lastStickY) ^ 2 >= 0.0025 then
        self:noteActivity()
        self.lastStickX, self.lastStickY = x, y
    end
    local previous = self.session.selected
    Session.sample(self.session, x, y)
    local entry = Session.highlighted(self.session)
    if entry and entry.enabled == false then self.session.selected = nil end
    if self.session.selected ~= previous then
        self.notice = nil
        self:noteActivity()
    end
    return x, y
end

function Wheel:update()
    if not self.open then return end
    if self.character:isDead() or self.character:getVehicle() ~= self.vehicleAtOpen or isGamePaused() then
        self:close()
        return
    end
    if self.inputMode == "mouse" then
        self:selectMouse(self:getMouseX(), self:getMouseY())
        self:updateIdleTimeout()
        if self.firstFrameDrawn then self:gatherSuggestions() end
        return
    end
    local data = getJoypadData(self.playerNum)
    if not data or getJoypadFocus(self.playerNum) ~= self then self:close(); return end
    local moveX = getJoypadMovementAxisX(data.id) or 0
    local moveY = getJoypadMovementAxisY(data.id) or 0
    if moveX * moveX + moveY * moveY >= LEFT_STICK_DISMISS_ZONE * LEFT_STICK_DISMISS_ZONE then
        self:close()
        return
    end
    self:sampleStick()
    local pressed = isJoypadRTPressed(data.id)
    if pressed and not self.rtPressed then self:confirm() end
    self.rtPressed = pressed
    self:updateIdleTimeout()
    if self.firstFrameDrawn then self:gatherSuggestions() end
end

-- Keep the category mark clear of the selected action's text.
function Wheel:drawCategory(category)
    if not self.open then return end
    local c = self.layoutData.center
    local radius = self.layoutData.inner - CENTER_RADIUS_INSET
    Icons.draw(self, category, c - radius * 0.70, c - radius * 0.30,
        18, CATEGORY_COLOR, opacity(CATEGORY_OPACITY))
end

function Wheel:prerender()
    if not self.open then return end
    local layout = self.layoutData
    local entries = Session.page(self.session).entries
    local dismantleSize = math.min(DISMANTLE_ICON_SIZE, (layout.outer - layout.inner) * 0.58)
    local selectedStatus
    for index, entry in ipairs(entries) do
        local overflow = entry.navigation == "more"
        local kind = Icons.kind(entry)
        local enabled = entry.enabled ~= false
        local selected = enabled and index == self.session.selected
        local weight = selected and 1 or 0
        local fill = {}
        local base = overflow and Theme.dark0 or Theme.dark1
        for channel = 1, 3 do
            fill[channel] = base[channel]
                + (Theme.selection[channel] - base[channel]) * weight
        end
        for _, face in ipairs(self.geometry[index].faces) do
            self:drawPolygon(nil, face[1], face[2], face[3], face[4], face[5], face[6],
                face[7], face[8], fill[1], fill[2], fill[3],
                opacity(selected and 0.98 or enabled and 0.92 or 0.12))
        end
        local point = self.geometry[index]
        if enabled and weight > 0 then
            for _, face in ipairs(point.selectionRimFaces) do
                self:drawPolygon(nil, face[1], face[2], face[3], face[4], face[5], face[6],
                    face[7], face[8], GREEN[1], GREEN[2], GREEN[3], opacity(0.95 * weight))
            end
        end
        local iconX, iconY = point.x, point.y
        if not enabled and entry.placeholder then
            self:drawTextCentre(entry.placeholder, iconX, iconY - 8,
                Theme.gray[1], Theme.gray[2], Theme.gray[3],
                opacity(0.20), UIFont.Small)
        elseif kind then
            local size = kind == "context" and 30 or SECTOR_ICON_SIZE
            -- Painted shortcuts share the vehicle key's native color and opacity.
            local tint = Theme.gray
            local alpha = Icons.isPainted(kind) and 0.85 or 0.55
            Icons.draw(self, kind, iconX, iconY, size,
                tint, opacity(enabled and alpha or 0.11))
            if entry.navigation == "more" then
                self:drawTextCentre(entry.label, iconX, iconY + 12,
                    DETAIL[1], DETAIL[2], DETAIL[3], opacity(enabled and 0.68 or 0.20), UIFont.Small)
            end
        elseif entry.action == "dismantleAll" then
            self:drawTextCentre("All (" .. entry.count .. ")", iconX, iconY - 17,
                GREEN[1], GREEN[2], GREEN[3], opacity(0.95), UIFont.Small)
            self:drawTextCentre(entry.skill, iconX, iconY,
                Theme.light3[1], Theme.light3[2], Theme.light3[3], opacity(0.95), UIFont.Small)
        elseif entry.dismantleTarget then
            local alpha = opacity(enabled and 0.95 or 0.11)
            if entry.dismantlePreview then
                DismantlePreview.draw(self, entry.dismantlePreview, iconX, iconY, dismantleSize, alpha)
            elseif point.dismantleTexture then
                -- Fit the visible sprite inside the icon box, ignoring the original tile padding.
                self:drawTextureScaledAspect2(point.dismantleTexture,
                    iconX - dismantleSize / 2, iconY - dismantleSize / 2,
                    dismantleSize, dismantleSize, alpha, 1, 1, 1)
            end
        elseif entry.texture then
            -- Equipment and food keep their native colors and aspect ratios.
            local tint = (entry.action == "equipment" or entry.action == "food" or entry.action == "foodPortions")
                and { 1, 1, 1 } or TEXT
            if not enabled then tint = Theme.gray end
            self:drawTextureScaledAspect(entry.texture,
                iconX - SECTOR_ICON_SIZE / 2, iconY - SECTOR_ICON_SIZE / 2,
                SECTOR_ICON_SIZE, SECTOR_ICON_SIZE, opacity(enabled and 0.85 or 0.11),
                tint[1], tint[2], tint[3])
        elseif enabled then
            local label = entry.displayLabel or (entry.action == "context" and "..." or entry.label)
            self:drawTextCentre(label, iconX, iconY - 8,
                Theme.light3[1], Theme.light3[2], Theme.light3[3],
                opacity(0.68), UIFont.Small)
        end
        if enabled and entry.action == "equipment" then
            local status = equipmentStatus(entry.item, self.character)
            if selected then selectedStatus = status end
            if self.character:getPrimaryHandItem() == entry.item
                or self.character:getSecondaryHandItem() == entry.item then
                local marker = point.equippedMarker
                self:drawPolygon(nil, marker[1], marker[2], marker[3], marker[4],
                    marker[5], marker[6], marker[7], marker[8],
                    GREEN[1], GREEN[2], GREEN[3], opacity(0.88))
            end
            if status.warning then
                local warningColor = status.critical and Theme.red or ORANGE
                for _, arc in ipairs(point.warningArcFaces) do
                    self:drawPolygon(nil, arc[1], arc[2], arc[3], arc[4],
                        arc[5], arc[6], arc[7], arc[8],
                        warningColor[1], warningColor[2], warningColor[3], opacity(0.40 * Options.visual().warning))
                end
            end
        end
    end
    local current = Session.page(self.session)
    -- Let the complete ring and neutral center render before native menu work.
    self.firstFrameDrawn = true
    local center = layout.center
    local highlighted = Session.highlighted(self.session)
    local radius = layout.inner - CENTER_RADIUS_INSET
    local centerReady = not self.sidebarMode and #self.session.pages == 1 and not highlighted
    local primary = centerReady and (self.centerAction or self.dismantleAction)
    local dismantleHint = centerReady and self.centerAction and self.dismantleAction and self.dismantleAction.hint
    local rvPair = dismantleHint and self.centerAction.rvInteriorAction
        and self.dismantleAction.rvInteriorAction
    local accent = self.notice and ORANGE or GREEN
    for _, face in ipairs(self.centerFaces) do
        local fill, outline = face.fill, face.outline
        self:drawPolygon(nil, fill[1], fill[2], fill[3], fill[4],
            fill[5], fill[6], fill[7], fill[8],
            Theme.dark0[1], Theme.dark0[2], Theme.dark0[3], opacity(0.97))
        self:drawPolygon(nil, outline[1], outline[2], outline[3], outline[4],
            outline[5], outline[6], outline[7], outline[8],
            accent[1], accent[2], accent[3], opacity(0.20))
    end
    if #self.session.pages > 1 then self:drawCategory(current.category) end
    if #self.session.pages > 1 then
        local engine, hint = self:vehicleEngineEntry()
        Breadcrumbs.draw(self, self.session.pages, {
            center = center, radius = radius,
            opacity = opacity,
            label = self.notice or (highlighted and (highlighted.displayLabel or highlighted.label)),
            notice = self.notice,
            status = not self.notice and selectedStatus or nil,
            controller = self.inputMode == "controller",
            canConfirm = highlighted ~= nil and highlighted.enabled ~= false and not self.session.needsCenter,
            releaseToConfirm = self.vehicleReleasePending and (not highlighted or isReleaseAction(highlighted)),
            engineHint = engine and hint or nil,
        })
        return
    end
    if not self.notice and highlighted and highlighted.action == "vehicle" then
        local name = Providers.vehicleDisplayName(self.character)
        if name then
            drawVehicleName(self, name, center, radius - CENTER_BORDER_WIDTH - CENTER_CONTENT_PADDING)
            return
        end
    end
    local label = self.notice or (highlighted and (highlighted.displayLabel or highlighted.label))
        or (primary and primary.label)
    if label then
        local contentRadius = radius - CENTER_BORDER_WIDTH - CENTER_CONTENT_PADDING
        local status = not self.notice and highlighted
            and highlighted.action == "equipment"
            and selectedStatus or nil
        local hasStatus = status and (status.first or status.second)
        local twoDetails = hasStatus and status.first and status.second
        local hint = primary and not self.notice and (primary.hint or "Y: Confirm")
        drawCenterText(self, label, center, contentRadius,
            center + (rvPair and -54 or twoDetails and -44 or hasStatus and -31 or hint and -20 or -8), TEXT, 0.94)
        if hint then
            drawShortcutHint(self, hint, center, contentRadius,
                center + (rvPair and -22 or dismantleHint and -1 or 8), self.centerAction ~= nil, rvPair, rvPair, primary)
        end
        if dismantleHint and not self.notice then
            drawShortcutHint(self, dismantleHint, center, contentRadius, center + (rvPair and 20 or 33), false, rvPair, rvPair, self.dismantleAction)
        end
        if hasStatus then
            if status.first then
                drawCenterStatus(self, status.first, center, contentRadius,
                    center + (twoDetails and -9 or 5), true)
            end
            if status.second then
                drawCenterStatus(self, status.second, center, contentRadius,
                    center + (twoDetails and 20 or 5))
            end
            if status.ratio then
                local barY = center + (twoDetails and 45 or 35)
                local barX, barWidth = centerSpan(center, contentRadius, barY)
                self:drawRect(barX, barY, barWidth, 2, opacity(0.8),
                    Theme.dark2[1], Theme.dark2[2], Theme.dark2[3])
                local color = status.ratio <= 0 and Theme.red or status.ratio <= 0.25 and ORANGE or GREEN
                self:drawRect(barX, barY, barWidth * status.ratio, 2, opacity(0.82),
                    color[1], color[2], color[3])
            end
        end
    else
        drawQuickStats(self, center, radius)
    end
end

function Wheel:selectMouse(x, y)
    if self.session.restored and self.lastMouseX == x and self.lastMouseY == y then return end
    self.session.restored = nil
    if not self.lastMouseX or (x - self.lastMouseX) ^ 2 + (y - self.lastMouseY) ^ 2 >= 4 then
        self:noteActivity()
        self.lastMouseX, self.lastMouseY = x, y
    end
    local layout = self.layoutData
    local dx, dy = x - layout.center, y - layout.center
    local radius = dx * dx + dy * dy
    local previous = self.session.selected
    if radius < layout.inner * layout.inner or radius > layout.outer * layout.outer then
        self.session.selected = nil
    else
        Session.sample(self.session, dx / layout.outer, dy / layout.outer)
        local entry = Session.highlighted(self.session)
        if entry and entry.enabled == false then self.session.selected = nil end
    end
    if self.session.selected ~= previous then
        self.notice = nil
        self:noteActivity()
    end
end

function Wheel:onMouseDown(x, y)
    if self.inputMode ~= "mouse" or not self.open then return true end
    self:noteActivity()
    self.session.restored = nil
    self:selectMouse(x, y)
    -- Match vanilla ISRadialMenu: an explicit press selects the action. A UI
    -- change can redirect the following release, so releases must be inert.
    local dx, dy = x - self.layoutData.center, y - self.layoutData.center
    local centerRadius = self.layoutData.inner - CENTER_RADIUS_INSET
    if dx * dx + dy * dy > self.layoutData.outer * self.layoutData.outer then
        self:close()
    elseif dx * dx + dy * dy > centerRadius * centerRadius then
        self:confirm()
    else
        -- A stats-only center must not confirm an action that has not appeared.
        if self.centerAction or self.dismantleAction then
            self:confirmSuggestion(self.centerAction == nil)
        end
    end
    return true
end

function Wheel:onMouseDoubleClick(x, y) return self:onMouseDown(x, y) end
function Wheel:onMouseDownOutside()
    if self.inputMode == "mouse" and self.open then self:close() end
    return true
end
function Wheel:onMouseUp() return true end
function Wheel:onMouseUpOutside() return true end
function Wheel:onRightMouseDown()
    if self.inputMode == "mouse" and self.open then self:back() end
    return true
end
function Wheel:onRightMouseDownOutside()
    if self.inputMode == "mouse" and self.open then self:close() end
    return true
end
function Wheel:onRightMouseUp() return true end

function Wheel:isKeyConsumed(key)
    return self.inputMode == "mouse"
        and (key == Keyboard.KEY_ESCAPE or key == Keyboard.KEY_Y or key == Keyboard.KEY_X)
end

function Wheel:onKeyPress(key)
    if self:isKeyConsumed(key) then
        if key == Keyboard.KEY_Y then self:confirmSuggestion()
        elseif key == Keyboard.KEY_X then self:confirmSuggestion(true) else self:close() end
        GameKeyboard.eatKeyPress(key)
    end
end

function Wheel:onJoypadDown(button)
    self:noteActivity()
    if button == Joypad.YButton then
        if self:hasVehicleHints() then self:confirmVehicleEngine()
        else self:confirmSuggestion() end
    elseif button == Joypad.RBumper then
        if SidebarVisibility.active(self.playerNum) then self:switchWheel()
        else self:sampleStick(); self:confirm() end
    elseif button == Joypad.BButton or button == Joypad.LBumper then
        self:back()
    elseif button == Joypad.XButton then self:confirmSuggestion(true) end
end

function Wheel:onJoypadButtonReleased(button)
    if button ~= Joypad.DPadLeft or not self.open then return end
    local releaseVehicle = self.vehicleReleasePending
    self.vehicleReleasePending = false
    if releaseVehicle and (self.character:getVehicle() ~= self.vehicleAtOpen
        or self.character:isDead() or isGamePaused()) then
        self:close()
        return
    end
    if (releaseVehicle or (not self.sidebarMode and #self.session.pages == 1))
        and getJoypadFocus(self.playerNum) == self then
        local x = self:sampleStick()
        if x ~= nil and isReleaseAction(Session.highlighted(self.session)) then
            self:confirm()
            return
        end
    end
    if Session.dismissOnRelease(self.session) then self:close() end
end

function Wheel:onJoypadDirLeft() end
function Wheel:onJoypadDirRight() end
function Wheel:onJoypadDirUp() end
function Wheel:onJoypadDirDown() end
function Wheel:onLoseJoypadFocus(data)
    ISPanelJoypad.onLoseJoypadFocus(self, data)
    self:close()
end

function Wheel:new(player, data)
    local playerNum = player:getPlayerNum()
    local left, top = getPlayerScreenLeft(playerNum), getPlayerScreenTop(playerNum)
    local width, height = getPlayerScreenWidth(playerNum), getPlayerScreenHeight(playerNum)
    local layout = Wheel.layout(width, height)
    local object = ISPanelJoypad.new(self, left + (width - layout.size) / 2,
        top + (height - layout.size) / 2, layout.size, layout.size)
    object.character, object.playerNum, object.controllerId = player, playerNum, data and data.id or nil
    object.vehicleAtOpen = player:getVehicle()
    object.inputMode = data and "controller" or "mouse"
    object.layoutData, object.isRadialReachWheel = layout, true
    object.disableJoypadNavigation, object.ignoreAim = true, true
    object.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
    object.borderColor = { r = 0, g = 0, b = 0, a = 0 }
    object.session = Session.new(Providers.build(player, getTimestampMs()),
        data and getJoypadAimingAxisX(data.id) or 0, data and getJoypadAimingAxisY(data.id) or 0)
    object.suggestionsPending = true
    object.lastActivityMs = getTimestampMs()
    object.lastStickX = data and getJoypadAimingAxisX(data.id) or 0
    object.lastStickY = data and getJoypadAimingAxisY(data.id) or 0
    object.rtPressed = data and isJoypadRTPressed(data.id) or false
    if not data then
        object.session.latched = true
        object:setWantKeyEvents(true)
        object:setForceCursorVisible(true)
    end
    object.open = true
    object:openVehiclePage()
    object:rebuildGeometry()
    Input.capture(object)
    return object
end

return Wheel

local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Theme = require "RadialReach/Theme"
local function pressR2(wheel)
    F.rt = false; wheel:update()
    F.rt = true; wheel:update()
    F.rt = false; wheel:update()
    require("RadialReach/Input").update()
end
local rifle = F.item("Base.Rifle", "HandWeapon")
rifle.ranged, rifle.ammo, rifle.maxAmmo = true, 7, 15
rifle.chamber, rifle.chambered = true, true
rifle.condition, rifle.maxCondition = 4, 10
local nails = F.item("Base.Nails")
local apple = F.item("Base.Apple", "Food")
local player = F.player(0, { rifle, nails, apple })
CharacterStat = { ENDURANCE = "endurance", HUNGER = "hunger", THIRST = "thirst" }
player.bodyHealth = 86
player.statValues = { endurance = 0.68, hunger = 0.12, thirst = 0.43 }
local baseBodyDamage = player.getBodyDamage
function player:getBodyDamage()
    local body = baseBodyDamage(self)
    body.getOverallBodyHealth = function() return self.bodyHealth end
    return body
end
function player:getStats()
    return { get = function(_, stat) return self.statValues[stat] end }
end
player.nearVehicle = {} -- Keep all category anchors present for input/layout checks.
F.hotbars[0].attachedItems[1] = rifle
F.prompts[0].available = true
F.axisX, F.axisY, F.rt = 0, 0, false
F.moveX, F.moveY = 0, 0
Joypad = { DPadLeft = 1, RBumper = 2, AButton = 3, BButton = 4, XButton = 5,
    LBumper = 6, Start = 7, Back = 8, YButton = 9,
    Texture = { YButton = { path = "native-Y" }, XButton = { path = "native-X" },
        BButton = { path = "native-B" } } }
F.joypad = { id = 2, player = 0 }
JoypadState = { players = { F.joypad } }
getJoypadData = function() return F.joypad end
getJoypadFocus = function() return F.joypad.focus end
setJoypadFocus = function(_, focus) F.joypad.focus = focus end
setPlayerButtonsActive = function(_, active) F.buttonsActive = active end
getJoypadAimingAxisX = function() return F.axisX end
getJoypadAimingAxisY = function() return F.axisY end
getJoypadMovementAxisX = function() return F.moveX end
getJoypadMovementAxisY = function() return F.moveY end
isJoypadRTPressed = function() return F.rt end
isJoypadLTPressed = function() return F.lt end
JoypadButton = { B = { isDown = function() return F.b end } }
Keyboard = { KEY_V = 47, KEY_LSHIFT = 42, KEY_RSHIFT = 54, KEY_ESCAPE = 1, KEY_Y = 21, KEY_X = 45 }
isKeyDown = function(key) return F.keys and F.keys[key] or false end
GameKeyboard = { eatKeyPress = function(key) F.eatenKey = key end }
getPlayerRadialMenu = function() return { slices = {}, clear = function() end,
    isReallyVisible = function() return F.nativeRadialVisible end } end
ISVehicleMenu = { getVehicleToInteractWith = function(current)
    return current:getVehicle() or current.nearVehicle
end, showRadialMenu = function() end }
UIFont = { Small = "Small", Medium = "Medium", Large = "Large", Code = "Code" }
getTextManager = function() return { getFontHeight = function(_, font)
    return font == UIFont.Large and 28 or font == UIFont.Medium and 20 or 14
end, MeasureStringX = function(_, font, text)
    return #text * (font == UIFont.Large and 11 or font == UIFont.Medium and 8 or 6)
end } end
getTexture = function(path)
    assert(path == "media/ui/craftingMenus/Icon_List.png"
        or path == "media/textures/RadialReach/HeldItemCircle.png"
        or path == "media/textures/RadialReach/VehicleKey.png"
        or path == "media/textures/RadialReach/EssentialsMultitool.png"
        or path == "media/textures/RadialReach/ZomBoyDevice.png"
        or path == "media/textures/CamperVanUI/Menu/camper.png"
        or path == "media/textures/rvInteriorExit.png" or path == "Item_LightBulb"
        or path == "media/ui/vehicles/vehicle_changeseats.png"
        or path == "media/textures/rvInteriorEnter.png")
    return { path = path }
end
ISPanelJoypad = {}
function ISPanelJoypad:derive()
    local class = {}; class.__index = class
    return setmetatable(class, { __index = self })
end
function ISPanelJoypad.new(class, x, y, width, height)
    return setmetatable({ x = x, y = y, width = width, height = height,
        drawing = {}, textureDraws = {} }, class)
end
function ISPanelJoypad:initialise() end
function ISPanelJoypad:instantiate() end
function ISPanelJoypad:addToUIManager() self.managed = true end
function ISPanelJoypad:removeFromUIManager() self.managed = false end
function ISPanelJoypad:onLoseJoypadFocus() end
function ISPanelJoypad:drawPolygon(_, ...)
    local values = { ... }
    for index = 1, 8 do assert(values[index] >= 0 and values[index] <= self.width) end
    self.drawing[#self.drawing + 1] = {
        alpha = values[12], red = values[9], green = values[10], blue = values[11] }
end
function ISPanelJoypad:drawTextureScaledAspect(texture, x, y, width, height, alpha, red, green, blue)
    self.textureDraws = self.textureDraws or {}
    self.textureDraws[#self.textureDraws + 1] = { texture = texture.path,
        x = x, y = y, width = width, height = height, alpha = alpha,
        red = red, green = green, blue = blue }
end
local function recordText(self, value, x, y, red, green, blue, alpha, alignment, font)
    assert(x >= 0 and x < self.width and y >= 0 and y < self.height)
    self.drawnTexts = self.drawnTexts or {}
    self.drawnTexts[#self.drawnTexts + 1] = value
    self.textRecords = self.textRecords or {}
    self.textRecords[#self.textRecords + 1] = { value = value, x = x, y = y,
        red = red, green = green, blue = blue, alpha = alpha,
        alignment = alignment, font = font }
end
function ISPanelJoypad:drawTextCentre(value, x, y, red, green, blue, alpha, font)
    recordText(self, value, x, y, red, green, blue, alpha, "center", font)
end
function ISPanelJoypad:drawText(value, x, y, red, green, blue, alpha, font)
    recordText(self, value, x, y, red, green, blue, alpha, "left", font)
end
function ISPanelJoypad:drawTextZoomed(value, x, y, zoom, red, green, blue, alpha, font)
    recordText(self, value, x, y, red, green, blue, alpha, "left", font)
    self.textRecords[#self.textRecords].zoom = zoom
end
function ISPanelJoypad:drawTextRight(value, x, y, red, green, blue, alpha, font)
    recordText(self, value, x, y, red, green, blue, alpha, "right", font)
end
function ISPanelJoypad:setStencilRect(x, y, width, height)
    assert(x >= 0 and y >= 0 and x + width <= self.width and y + height <= self.height)
end
function ISPanelJoypad:clearStencilRect() end
function ISPanelJoypad:setWantKeyEvents(value) self.wantKeyEvents = value end
function ISPanelJoypad:setForceCursorVisible(value) self.forceCursorVisible = value end
function ISPanelJoypad:getMouseX() return F.mouseX or -1 end
function ISPanelJoypad:getMouseY() return F.mouseY or -1 end
function ISPanelJoypad:drawRect(x, y, width, height, alpha)
    assert(x >= 0 and y >= 0 and x + width <= self.width and y + height <= self.height)
    self.rects = self.rects or {}
    self.rects[#self.rects + 1] = { x = x, y = y, width = width,
        height = height, alpha = alpha }
end
ISPanelJoypad.drawRectBorder = ISPanelJoypad.drawRect

local nativeLeft, nativeRelease, nativeButtons, nativeHotbar = 0, 0, 0, 0
ISDPadWheels = { onDisplayLeft = function() nativeLeft = nativeLeft + 1 end }
JoypadControllerData = {}
function JoypadControllerData:onPressLeft()
    if self.joypad.focus then self.joypad.focus:onJoypadDirLeft()
    else ISDPadWheels.onDisplayLeft(self.joypad) end
end
function JoypadControllerData:onReleaseLeft() nativeRelease = nativeRelease + 1 end
function JoypadControllerData:onPressButton(button)
    if self.joypad.focus then self.joypad.focus:onJoypadDown(button)
    else nativeButtons = nativeButtons + 1 end
end
local nativeButtonReleases = 0
function JoypadControllerData:onReleaseButton(button)
    nativeButtonReleases = nativeButtonReleases + 1
end
ISHotbar = { update = function(self)
    nativeHotbar = nativeHotbar + 1
    self:setVisible(true)
    return "NATIVE_HOTBAR"
end }
function ISHotbar:setVisible(value) self.visible = value end
function ISHotbar:isVisible() return self.visible end
local eventNames = { "OnContainerUpdate", "OnClothingUpdated", "OnRefreshInventoryWindowContainers",
    "OnGamepadDisconnect", "OnPlayerDeath", "OnCreatePlayer", "OnGameStart",
    "OnEquipPrimary", "OnEquipSecondary",
    "OnKeyStartPressed", "OnKeyPressed", "OnTick" }
Events = {}
for _, name in ipairs(eventNames) do
    Events[name] = { handlers = {}, Add = function(callback)
        table.insert(Events[name].handlers, callback)
    end, Remove = function(callback)
        for index, handler in ipairs(Events[name].handlers) do
            if handler == callback then table.remove(Events[name].handlers, index); break end
        end
    end }
end
local nativeKeyStarts, nativeKeyReleases = 0, 0
ISUIHandler = {
    onKeyStartPressed = function() nativeKeyStarts = nativeKeyStarts + 1 end,
    onKeyPressed = function() nativeKeyReleases = nativeKeyReleases + 1 end,
}
Events.OnGameStart.Add(function()
    Events.OnKeyStartPressed.Add(ISUIHandler.onKeyStartPressed)
    Events.OnKeyPressed.Add(ISUIHandler.onKeyPressed)
end)
local texts, dots, dotColor = {}, 0, nil
ISInventoryPane = {}
function ISInventoryPane:drawText(text, ...) texts[#texts + 1] = text end
function ISInventoryPane:refreshContainer() return "REFRESH" end
function ISInventoryPane:renderdetails()
    if self.throw then error("native error") end
    self.items = { { items = { nails } } }
    self:drawText("Nails (2)", self.column2 + 8, self.headerHgt + 2, 1, 1, 1, 1)
    self:drawText("Weight", self.column2 + 150, self.headerHgt + 2, 1, 1, 1, 1)
    return "NATIVE_LOOT"
end
function ISInventoryPane:drawRect(_, _, _, _, _, red, green, blue)
    dots = dots + 1
    dotColor = { red, green, blue }
end
local loot = setmetatable({ player = 0, column2 = 40, itemHgt = 20, headerHgt = 10,
    fontHgt = 16 }, { __index = ISInventoryPane })
F.data[0].lootInventory.inventoryPane = loot

require "RadialReach"
-- Clean Hot Bar can load after our entry point and draw before delegating to
-- the previous renderer. Startup must wrap that complete render chain.
do
    local Visibility = require "RadialReach/SidebarVisibility"
    local HUD = require "RadialReach/WeaponHUD"
    local settings = PZAPI.ModOptions.Dict.RadialReach.dict
    local overlays, tips = 0, 0
    ISEquippedItem.render = function(panel)
        if not panel.stencil then overlays = overlays + 1 end
        if panel.fail then error("overlay render failure") end
        return "OVERLAY"
    end
    ISEquippedItem.checkToolTip = function() tips = tips + 1 end
    local startup
    for _, handler in ipairs(Events.OnGameStart.handlers) do
        if handler == Visibility.install then startup = handler end
    end
    assert(startup, "sidebar hooks must install after client Lua files finish loading")
    startup()
    local panel = { playerNum = 0, offHand = { getBottom = function() return 99 end },
        getWidth = function() return 48 end, getHeight = function() return 700 end,
        getMouseY = function() return 20 end,
        setStencilRect = function(self, _, top) self.stencil = top == 99 end,
        clearStencilRect = function(self) self.stencil = false end }
    HUD.panels[0] = {}
    assert(ISEquippedItem.render(panel) == "OVERLAY" and overlays == 0 and not panel.stencil,
        "later-loaded hand overlays must draw inside the hand-region clipping guard")
    ISEquippedItem.checkToolTip(panel)
    assert(tips == 0, "later-loaded hand tooltips must also respect replacement")
    panel.fail = true
    assert(not pcall(ISEquippedItem.render, panel) and not panel.stencil,
        "an overlay error must release the clipping guard")
    panel.fail = false
    settings.WeaponHUD:setValue(false)
    ISEquippedItem.render(panel)
    ISEquippedItem.checkToolTip(panel)
    assert(overlays == 1 and tips == 1,
        "disabling the weapon HUD must restore the mod's hand overlays and tooltips")
    settings.WeaponHUD:setValue(true)
    HUD.panels[0] = nil
    ISEquippedItem.render(panel)
    assert(overlays == 2, "hand overlays must remain until a replacement panel exists")
end
local controller = setmetatable({ joypad = F.joypad }, { __index = JoypadControllerData })
controller:onPressLeft()
local wheel = F.joypad.focus
assert(wheel and wheel.isRadialReachWheel and not F.buttonsActive)
assert(wheel.x >= 0 and wheel.y >= 0 and wheel.x + wheel.width <= 1280
    and wheel.y + wheel.height <= 800, "the wheel must fit the entire Steam Deck viewport")
wheel:prerender()
assert(wheel.drawing[1].alpha == 0.92,
    "opening must render the wheel at its normal opacity immediately")
local openingStats = table.concat(wheel.drawnTexts, "|")
assert(openingStats:find("VITALS", 1, true) and openingStats:find("86%", 1, true)
    and openingStats:find("ENERGY", 1, true) and openingStats:find("68%", 1, true)
    and openingStats:find("HUNGER", 1, true) and openingStats:find("12%", 1, true)
    and openingStats:find("THIRST", 1, true) and openingStats:find("43%", 1, true),
    "the first frame must show live quick stats in the persistent center")
local metricText = { ENERGY = true, ["68%"] = true, HUNGER = true,
    ["12%"] = true, THIRST = true, ["43%"] = true }
local metricBounds = {}
for _, record in ipairs(wheel.textRecords) do
    if metricText[record.value] then
        local zoom = record.zoom or 1
        local width = getTextManager():MeasureStringX(record.font, record.value) * zoom
        local left = record.alignment == "center" and record.x - width / 2
            or record.alignment == "right" and record.x - width or record.x
        metricBounds[#metricBounds + 1] = { left = left, right = left + width,
            top = record.y, bottom = record.y + getTextManager():getFontHeight(record.font) * zoom }
    end
end
assert(#metricBounds == 6, "all three quick stats need distinct labels and values")
for index = 1, #metricBounds do
    for other = index + 1, #metricBounds do
        local a, b = metricBounds[index], metricBounds[other]
        assert(a.right <= b.left or b.right <= a.left or a.bottom <= b.top or b.bottom <= a.top,
            "quick stat text must not overlap at 1280x800")
    end
end
local healthType
local statText = { VITALS = true, HEALTH = true, ["86%"] = true,
    ENERGY = true, ["68%"] = true, HUNGER = true, ["12%"] = true,
    THIRST = true, ["43%"] = true }
for _, record in ipairs(wheel.textRecords) do
    if record.value == "86%" then healthType = record.font end
    if statText[record.value] then
        local zoom = record.zoom or 1
        local width = getTextManager():MeasureStringX(record.font, record.value) * zoom
        local left = record.alignment == "center" and record.x - width / 2
            or record.alignment == "right" and record.x - width or record.x
        local radius = wheel.layoutData.inner - 22
        for _, x in ipairs({ left, left + width }) do
            for _, y in ipairs({ record.y, record.y + getTextManager():getFontHeight(record.font) * zoom }) do
                assert((x - wheel.layoutData.center) ^ 2 + (y - wheel.layoutData.center) ^ 2
                    < radius * radius, "quick stats must fit inside the 1280x800 center inset")
            end
        end
    end
end
assert(healthType == UIFont.Large, "health must lead the center typography hierarchy")
player.bodyHealth, player.statValues.endurance = 54, 0.31
wheel.drawnTexts = {}
wheel:prerender()
assert(table.concat(wheel.drawnTexts, "|"):find("54%", 1, true)
    and table.concat(wheel.drawnTexts, "|"):find("31%", 1, true),
    "neutral center stats must reflect live character changes")
player.bodyHealth, player.statValues.endurance = 86, 0.68
local openingIcon = wheel.textureDraws[1]
local openingX, openingY = openingIcon.x, openingIcon.y
local geometry = wheel.geometry

wheel.drawing, wheel.textureDraws, wheel.drawnTexts, wheel.textRecords, wheel.rects = {}, {}, {}, {}, {}
wheel:prerender()
local settledIcon = wheel.textureDraws[1]
assert(openingX == settledIcon.x and openingY == settledIcon.y
    and wheel.geometry == geometry,
    "opening must keep sector content and cached hit geometry fixed")
local sectorDrawCount = #wheel.drawing
assert(#wheel.drawing <= 200, "cached radial and center geometry must keep active draw calls bounded")
assert(wheel.drawing[1].alpha == 0.92
    and wheel.drawing[5].alpha == 0.12 and wheel.centerVisible,
    "controller opening must show the center with the outer sectors")
local contextIcon, vehicleIcon, essentialsIcon
for _, draw in ipairs(wheel.textureDraws) do
    if draw.texture == "media/ui/craftingMenus/Icon_List.png" then contextIcon = draw end
    if draw.texture == "media/textures/RadialReach/VehicleKey.png" then vehicleIcon = draw end
    if draw.texture == "media/textures/RadialReach/EssentialsMultitool.png" then essentialsIcon = draw end
end
assert(contextIcon and contextIcon.alpha == 0.55 and contextIcon.width == 30
    and contextIcon.red == Theme.gray[1] and vehicleIcon and essentialsIcon,
    "ordinary root submenus retain their category artwork and icon treatment")
assert(wheel.centerFaces[1].outline[3] - wheel.centerFaces[1].outline[1] == 2
    and wheel.centerFaces[1].outline[3] == wheel.layoutData.center + wheel.layoutData.inner - 2,
    "the green center border must stay thin at two pixels wide")
local placeholders = {}
for _, record in ipairs(wheel.textRecords or {}) do
    if record.value == "Slot 4" or record.value == "Slot 5" then
        assert(record.alignment == "center" and record.alpha == 0.20,
            "empty shortcut labels must remain faint")
        placeholders[record.value] = true
    end
end
assert(placeholders["Slot 4"] and placeholders["Slot 5"],
    "empty lower-right shortcut sectors must show their fixed slot positions")
local labels = table.concat(wheel.drawnTexts, "|")
assert(not labels:find("AMMO", 1, true) and not labels:find("CONDITION", 1, true),
    "item status must stay out of the sectors and appear only for a selected item")
do
    local second
    for index, entry in ipairs(wheel.session.pages[1].entries) do
        if index ~= 1 and entry.enabled ~= false then second = index; break end
    end
    wheel.session.selected = 1
    wheel:prerender()
    wheel.session.selected = second
    wheel.drawing = {}
    wheel:prerender()
    local rimFaces = 0
    for _, draw in ipairs(wheel.drawing) do
        if draw.red == Theme.green[1] and draw.green == Theme.green[2]
            and draw.alpha == 0.95 then
            rimFaces = rimFaces + 1
        end
    end
    assert(rimFaces == #wheel.geometry[second].selectionRimFaces
        and wheel.session.selected == second, "only the current sector must have a selection rim")
    wheel.session.selected = nil
    wheel.drawing = {}
    wheel:prerender()
    assert(#wheel.drawing == sectorDrawCount, "neutral must clear a fading selection rim immediately")
end
wheel:onJoypadDirRight()
assert(not wheel.session.selected, "left-stick/directional UI events must not select")
controller:onReleaseLeft()
assert(not wheel.open and not F.joypad.focus and F.buttonsActive and F.hotbars[0].equips == 0,
    "unselected release must close, restore gameplay focus, and execute nothing")

controller:onPressLeft()
wheel = F.joypad.focus
local idleOpenedMs = F.now
F.now = idleOpenedMs + 10000
wheel:update()
assert(wheel.open and wheel.idleOpacity == 1,
    "the wheel must remain fully visible through ten seconds of inactivity")
F.axisY = -1
F.now = idleOpenedMs + 10000
wheel:update()
assert(wheel.open and wheel.idleOpacity == 1 and wheel.session.selected
    and wheel.centerVisible, "right-stick selection must show the center and reset the idle timeout")
wheel.drawing = {}
wheel:prerender()
local centerStart = #wheel.drawing - #wheel.centerFaces * 2 + 1
assert(wheel.drawing[centerStart].alpha == 0.97
    and wheel.drawing[centerStart + 1].red == Theme.green[1]
    and wheel.drawing[centerStart + 1].alpha == 0.20,
    "selection must reveal the dark center with a subtle green border")
F.axisY = 0
F.now = idleOpenedMs + 10010
wheel:update()
assert(wheel.centerVisible and not wheel.session.selected,
    "the center must remain visible when the right stick returns to neutral")
wheel.drawing = {}
wheel:prerender()
assert(#wheel.drawing == sectorDrawCount, "neutral input must leave the center and sectors stable")
F.now = idleOpenedMs + 20011
wheel:update()
assert(not wheel.open and not F.joypad.focus and F.buttonsActive,
    "inactivity must close the wheel without a fade and restore gameplay focus")
controller:onReleaseLeft()
F.axisY = 0

controller:onPressLeft()
wheel = F.joypad.focus
F.moveX = 0.15
wheel:update()
assert(wheel.open and not wheel.session.selected, "small left-stick drift must not select or dismiss")
F.moveX = 0.5
wheel:update()
assert(not wheel.open and not F.joypad.focus and F.buttonsActive and F.hotbars[0].equips == 0,
    "moving the left stick must dismiss and restore movement without dispatch")
controller:onReleaseLeft()
F.moveX = 0

controller:onPressLeft()
wheel = F.joypad.focus
F.axisY = -1
wheel:update()
wheel.drawnTexts, wheel.textRecords, wheel.rects = {}, {}, {}

wheel:prerender()
local titleX, ammoX, conditionX, ammoValueX, conditionValueX
for _, record in ipairs(wheel.textRecords) do
    if record.value == rifle.name
        and math.abs(record.y - wheel.layoutData.center) < wheel.layoutData.inner then
        assert(record.alignment == "center" and record.x == wheel.layoutData.center
            and record.font == UIFont.Small and record.alpha == 0.94,
            "the selected item title must be centered in the disk")
        titleX = record.x
    end
    if record.alignment == "left" or record.alignment == "right" then
        if record.value == "Ammo" then ammoX = record.x end
        if record.value == "Cond" then conditionX = record.x end
        if record.value == "8/15" then ammoValueX = record.x end
        if record.value == "40%" then conditionValueX = record.x end
        assert(record.x > wheel.layoutData.center - wheel.layoutData.inner
            and record.x < wheel.layoutData.center + wheel.layoutData.inner
            and math.abs(record.y - wheel.layoutData.center) < wheel.layoutData.inner,
            "center readout must stay padded inside its curved border")
        local value = record.alignment == "right"
        local primary = record.value == "Ammo" or record.value == "8/15"
        local color = value and primary and Theme.light1 or Theme.light3
        assert(record.font == (value and primary and UIFont.Medium or UIFont.Small) and record.red == color[1]
            and record.green == color[2] and record.blue == color[3]
            and record.alpha == (value and (primary and 0.98 or 0.78) or (primary and 0.62 or 0.48)),
            "center hierarchy must emphasize ammo and mute supporting condition details")
    end
end
assert(titleX and ammoX and conditionX and ammoValueX and conditionValueX
    and titleX > ammoX and conditionX > ammoX
    and ammoValueX > ammoX and conditionValueX > conditionX,
    "center data labels and values must stay on clear opposing edges of each row")
local dividers, progress = 0, 0
for _, rect in ipairs(wheel.rects) do
    if rect.height == 1 then dividers = dividers + 1 end
    if rect.height == 2 then progress = progress + 1 end
end
assert(dividers == 0 and progress == 2,
    "center readout must omit horizontal decoration while keeping the condition bar")
local function countMarkers(preview)
    local equipped, warningFaces = 0, 0
    for _, polygon in ipairs(preview.drawing) do
        if polygon.red == Theme.green[1] and polygon.green == Theme.green[2]
            and polygon.alpha == 0.88 then equipped = equipped + 1 end
        if polygon.red == Theme.orange[1] and polygon.green == Theme.orange[2]
            and polygon.alpha == 0.40 then warningFaces = warningFaces + 1 end
    end
    return equipped, warningFaces / 6
end
local warningArc = wheel.geometry[1].warningArcFaces
local sectorFaces = wheel.geometry[1].faces
local outer, warningInner = wheel.layoutData.outer, wheel.layoutData.outer + 2
local center = wheel.layoutData.center
assert(#warningArc == 6
    and math.abs((warningArc[1][1] - center) * outer / warningInner
        - (sectorFaces[1][3] - center)) < 0.001
    and math.abs((warningArc[1][2] - center) * outer / warningInner
        - (sectorFaces[1][4] - center)) < 0.001
    and math.abs((warningArc[6][7] - center) * outer / warningInner
        - (sectorFaces[#sectorFaces][5] - center)) < 0.001
    and math.abs((warningArc[6][8] - center) * outer / warningInner
        - (sectorFaces[#sectorFaces][6] - center)) < 0.001,
    "the warning mark must sit outside and span the sector's full curved outer edge")
player.primary, rifle.ammo = rifle, 2
wheel.drawing = {}
wheel:prerender()
local equipped, warning = countMarkers(wheel)
assert(equipped == 1 and warning == 1 and #wheel.drawing <= 200,
    "a held low-ammo weapon needs separate sage and amber markers within the draw budget")
rifle.ammo, rifle.condition = 7, 2
wheel.drawing = {}
wheel:prerender()
equipped, warning = countMarkers(wheel)
assert(equipped == 1 and warning == 1,
    "low weapon condition must use the orange resource mark")
rifle.condition, player.primary = 4, nil
wheel.drawing = {}
wheel:prerender()
equipped, warning = countMarkers(wheel)
assert(equipped == 0 and warning == 0,
    "normal and stowed items must not gain status markers")
controller:onReleaseLeft()
assert(not wheel.open and F.hotbars[0].equips == 1 and not F.joypad.focus
    and F.buttonsActive,
    "releasing D-pad left on a selected root hotbar item must use it immediately")
F.axisY = 0
controller:onPressLeft()
wheel = F.joypad.focus
F.axisY = -1; wheel:update()
controller:onPressButton(Joypad.RBumper)
controller:onReleaseLeft()
assert(F.hotbars[0].equips == 2 and not F.joypad.focus and F.buttonsActive and #wheel.session.pages == 1,
    "R1 on a saved hotbar item must dispatch its native default action directly")

F.axisX, F.axisY = 0, 0
controller:onPressLeft()
wheel = F.joypad.focus
F.axisY = -1; wheel:update()
controller:onReleaseLeft()
F.rt = true; wheel:update()
assert(not wheel.open and F.hotbars[0].equips == 3 and F.hotbars[0].equipped == rifle
    and not F.joypad.focus and F.buttonsActive,
    "a fresh R2 press must confirm a highlighted hotbar slot and restore gameplay")
F.rt = false
F.axisY = -1
controller:onPressLeft()
wheel = F.joypad.focus
controller:onReleaseLeft()
assert(not wheel.open and F.hotbars[0].equips == 3,
    "opening with the right stick already held must not auto-select on release")
F.axisY = 0
controller:onPressLeft()
wheel = F.joypad.focus
F.axisY = -1; wheel:update()
F.hotbars[0].attachedItems[1] = nil
controller:onReleaseLeft()
assert(wheel.open and wheel.notice and F.hotbars[0].equips == 3,
    "release confirmation must recheck a hotbar assignment changed while open")
controller:onPressButton(Joypad.BButton)
F.hotbars[0].attachedItems[1] = rifle
F.axisY = 0
ISInventoryPaneContextMenu = { eatItem = function(item, portion, playerNum)
    assert(item == apple and portion == 1 and playerNum == 0)
    F.eatCalls = (F.eatCalls or 0) + 1
end }
controller:onPressLeft()
wheel = F.joypad.focus
F.axisX, F.axisY = 0.5, math.sqrt(3) / 2 -- fixed Essentials anchor, sector 6
wheel:update()
controller:onReleaseLeft()
assert(wheel.open and #wheel.session.pages == 1 and not F.eatCalls,
    "releasing on a root menu sector must keep it open without consuming food")
controller:onPressButton(Joypad.RBumper)
assert(#wheel.session.pages == 2 and wheel.session.selected == 3 and wheel.centerVisible
    and not F.eatCalls, "entering must select Food in the held direction without dispatching it")
pressR2(wheel)
assert(#wheel.session.pages == 3 and not F.eatCalls, "Food opens its carried-item page")
pressR2(wheel)
assert(#wheel.session.pages == 4 and not F.eatCalls, "a food item opens portion choices")
F.axisX, F.axisY = 0, -1
wheel:update()
pressR2(wheel)
assert(not wheel.open and F.eatCalls == 1 and F.buttonsActive,
    "only a fresh confirmation on a portion may eat and close the wheel")

-- Keep holding right through pages with different sector counts. Each new
-- confirmation enters one level, while a held trigger and D-pad release do not.
F.axisX, F.axisY, F.rt = 0, 0, false
controller:onPressLeft()
wheel = F.joypad.focus
local heldSession = require "RadialReach/Session"
local function heldEntries(count)
    local result = {}
    for index = 1, count do result[index] = { label = tostring(index) } end
    return result
end
local heldRoot, heldChild, heldGrandchild = heldEntries(4), heldEntries(8), heldEntries(4)
heldRoot[2].children, heldChild[3].children = heldChild, heldGrandchild
wheel.session = heldSession.new(heldRoot, 0, 0)
wheel:rebuildGeometry()
F.axisX = 1
wheel:update()
assert(wheel.session.selected == 2)
F.rt = true; wheel:update()
assert(#wheel.session.pages == 2 and wheel.session.selected == 3 and wheel.centerVisible,
    "held right must immediately select the right-hand sector in the new page geometry")
wheel:update()
assert(#wheel.session.pages == 2 and wheel.open,
    "holding R2 must not enter the selected nested menu again")
controller:onReleaseLeft()
assert(#wheel.session.pages == 2 and wheel.open,
    "D-pad release must not confirm a carried submenu selection")
controller:onPressButton(Joypad.AButton)
assert(#wheel.session.pages == 2 and wheel.session.selected == 3,
    "A must not enter a highlighted submenu even with a carried selection")
pressR2(wheel)
assert(#wheel.session.pages == 3 and wheel.session.selected == 2,
    "another deliberate confirmation must keep right selected at the next depth")
F.axisX = 0; wheel:update()
assert(not wheel.session.selected and wheel.centerVisible,
    "neutral must clear the carried highlight while retaining nested-page ancestry")
controller:onPressButton(Joypad.AButton)
assert(wheel.open and #wheel.session.pages == 3,
    "A at neutral must not confirm the previously carried selection")
wheel:close()
F.rt = false

F.axisY = 0
controller:onPressLeft()
wheel = F.joypad.focus
controller:onPressButton(Joypad.BButton)
controller:onPressLeft()
assert(not F.joypad.focus, "cancel while holding Left must suppress reopening from key repeat")
controller:onReleaseLeft()
controller:onPressLeft()
wheel = F.joypad.focus
controller:onPressButton(Joypad.Start)
assert(not wheel.open and nativeButtons == 1, "Start must return to the normal pause control")
controller:onReleaseLeft()

F.rt = true
controller:onPressLeft()
wheel = F.joypad.focus
F.axisX, F.axisY = 0.5, math.sqrt(3) / 2; wheel:update()
assert(#wheel.session.pages == 1, "holding R2 before opening must not enter accidentally")
F.rt = false; wheel:update()
F.rt = true; wheel:update()
assert(#wheel.session.pages == 2, "R2 must confirm a highlighted menu entry")
wheel:update()
assert(#wheel.session.pages == 2, "holding R2 must not confirm again on later frames")
controller:onPressButton(Joypad.BButton)
assert(#wheel.session.pages == 1 and wheel.open, "Back must return one submenu level")
Events.OnGamepadDisconnect.handlers[1](2)
assert(not wheel.open and not F.joypad.focus, "controller disconnection must release the wheel")
controller:onReleaseLeft()
player.vehicle = { isDriver = function() return false end }
controller:onPressLeft()
assert(F.joypad.focus and F.joypad.focus.isRadialReachWheel,
    "D-pad left must open the custom wheel in a vehicle")
controller:onReleaseLeft()
player.vehicle = nil

-- Use actual event registration order: native registers its current callbacks
-- on game start, after the mod has chained V into those callbacks.
Events.OnGameStart.handlers[1]()
local startKey, releaseKey = Events.OnKeyStartPressed.handlers[1], Events.OnKeyPressed.handlers[1]
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(wheel.open and wheel.inputMode == "mouse" and wheel.forceCursorVisible and wheel.wantKeyEvents
    and not F.joypad.focus and nativeKeyStarts == 0 and nativeKeyReleases == 0,
    "plain V must open the mouse wheel without taking controller focus or opening vanilla V")
wheel:prerender()
local function sector(index)
    local geometry = wheel.geometry[index]
    F.mouseX, F.mouseY = geometry.x, geometry.y
    wheel:update()
    return geometry.x, geometry.y
end
local function click(index)
    local x, y = sector(index)
    wheel:onMouseDown(x, y)
    wheel:onMouseUp(x, y)
end
player.nearVehicle.getScript = function() return {} end
player.nearVehicle.displayName = "Chevalier Cossette"
ISVehicleMenu.getVehicleDisplayName = function(target) return target.displayName end
sector(8)
wheel.textRecords = {}
wheel:prerender()
local carName = {}
for _, record in ipairs(wheel.textRecords) do
    if record.value == "Chevalier Cossette" then carName[#carName + 1] = record end
end
assert(#carName == 2 and carName[1].y == carName[2].y and carName[2].x > carName[1].x,
    "hovering Vehicle must show the native car name with a heavier bitmap text weight")
player.nearVehicle.displayName = "Ford Transcontinental Expedition Long Wheelbase"
wheel.textRecords = {}
wheel:prerender()
local nameLines, ellipsis = {}, false
for _, record in ipairs(wheel.textRecords) do
    if math.abs(record.x - wheel.layoutData.center) < 1
        and math.abs(record.y - wheel.layoutData.center) < 40 then
        assert(getTextManager():MeasureStringX(record.font, record.value)
            < (wheel.layoutData.inner - 22) * 2,
            "long vehicle names must fit inside the center's padded width")
        nameLines[record.y] = true
        ellipsis = ellipsis or record.value:sub(-3) == "…"
    end
end
local lineCount = 0
for _ in pairs(nameLines) do lineCount = lineCount + 1 end
assert(lineCount == 2 and ellipsis, "long vehicle names must wrap to two lines and shorten the final line")
player.nearVehicle.displayName = nil
wheel.textRecords = {}
wheel:prerender()
local fallback
for _, record in ipairs(wheel.textRecords) do if record.value == "Vehicle" then fallback = record end end
assert(fallback, "missing vehicle names must fall back to the normal Vehicle label")
local equips = F.hotbars[0].equips
sector(1)
assert(F.hotbars[0].equips == equips, "mouse hover must never dispatch an action")
click(1)
assert(F.hotbars[0].equips == equips + 1 and not wheel.open and #wheel.session.pages == 1,
    "one click on a hotbar item must dispatch its normal action without an Equip submenu")
wheel:onMouseUp()
assert(F.hotbars[0].equips == equips + 1, "the following mouse release must not repeat the action")

F.keys = {}
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
click(2)
assert(#wheel.session.pages == 1 and not wheel.session.selected
    and F.hotbars[0].equips == equips + 1,
    "empty fixed sectors must not hover or act in mouse mode")
click(6)
assert(#wheel.session.pages == 2, "the Essentials shortcut opens its four-choice page")
local x, y = sector(1)
wheel:onMouseUp(x, y)
assert(#wheel.session.pages == 2, "the prior click release must not activate the new submenu")
wheel:onRightMouseDown(); wheel:onRightMouseUp()
assert(#wheel.session.pages == 1 and wheel.open, "right-click must return exactly one level")
click(6)
click(3) -- Food
assert(#wheel.session.pages == 3 and wheel.open)
click(1) -- Apple
assert(#wheel.session.pages == 4 and wheel.open and F.eatCalls == 1)
local portionPage = wheel.session.pages[4]
wheel:onRightMouseDown(); wheel:onRightMouseUp()
assert(#wheel.session.pages == 3 and wheel.open)
click(1)
assert(wheel.session.pages[4] == portionPage,
    "back and reentry must retain the food portion page and its selection memory")
click(1) -- All
assert(not wheel.open and F.eatCalls == 2,
    "mouse navigation must require a deliberate click on the food portion")

F.keys = {}
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
local x1, y1 = sector(6)
wheel:onMouseDown(x1, y1)
assert(#wheel.session.pages == 2,
    "a native-style mouse press must enter without waiting for the release")
local x2, y2 = sector(1)
wheel:onMouseUp(x2, y2)
assert(#wheel.session.pages == 2 and wheel.open,
    "the initiating click's release must not activate a leaf on the new page")
wheel:onMouseDown(wheel.layoutData.center, wheel.height - 30)
assert(not wheel.open and F.hotbars[0].equips == equips + 1,
    "a click inside the panel but outside the ring must dismiss without acting")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
click(6)
wheel:onMouseDownOutside(-20, -20)
assert(not wheel.open, "a left click outside the panel must dismiss a submenu")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
click(6)
wheel:onRightMouseDownOutside(-20, -20)
assert(not wheel.open, "a right click outside the panel must dismiss a submenu")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
click(6)
wheel:onRightMouseDown(); wheel:onRightMouseUp()
assert(#wheel.session.pages == 1 and wheel.open, "right-click must still return one level")
click(6)
wheel:onKeyPress(Keyboard.KEY_ESCAPE)
assert(not wheel.open, "Escape must close from a submenu without a visible Cancel control")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:onKeyPress(Keyboard.KEY_ESCAPE)
assert(not wheel.open and F.eatenKey == Keyboard.KEY_ESCAPE,
    "Escape must close the preview and consume its own key press")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
assert(not wheel.open, "V must also toggle an open mouse wheel closed")
F.joypad.focus = {}
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
assert(not RadialReach.wheels[0].open, "another controller UI must keep its focus")
F.joypad.focus = nil
F.nativeRadialVisible = true
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
assert(not RadialReach.wheels[0].open, "an existing native radial must not be covered by the preview")
F.nativeRadialVisible = false
F.keys = { [Keyboard.KEY_LSHIFT] = true }
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
assert(nativeKeyStarts == 1 and nativeKeyReleases == 1,
    "shifted V must still pass through to the native handlers")
F.keys = {}

-- Opening while a hotbar attachment is still finishing must not strand its
-- shortcut in a permanently disabled state. Exercise the actual crowbar side.
local crowbar = F.item("Base.Crowbar", "HandWeapon", "ToolWeapon")
player.inventory.values[#player.inventory.values + 1] = crowbar
F.hotbars[0].attachedItems[1] = crowbar
F.hotbars[0].allowed = false
F.keys = {}
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
equips = F.hotbars[0].equips
for index = 1, 12 do
    sector(index)
    assert(wheel.session.selected == (wheel.session.pages[1].entries[index].enabled ~= false and index or nil),
        "only active sectors may gain mouse hover at their drawn center")
end
click(1)
assert(#wheel.session.pages == 1 and wheel.open and wheel.notice and F.hotbars[0].equips == equips,
    "clicking a hotbar item while busy must provide feedback and execute nothing")
F.hotbars[0].allowed = true
click(1)
assert(not wheel.open and F.hotbars[0].equips == equips + 1 and F.hotbars[0].equipped == crowbar,
    "the same mouse session must equip the crowbar once the native action finishes")
player.primary = crowbar
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
local clickX, clickY = sector(1)
wheel:onMouseDoubleClick(clickX, clickY)
assert(not wheel.open and F.hotbars[0].equips == equips + 2 and F.hotbars[0].equipped == crowbar,
    "a held hotbar item must use the same native put-away toggle, including double-click delivery")
F.keys = {}
player.primary = nil
F.axisX, F.axisY = 0, 0
controller:onPressLeft()
wheel = F.joypad.focus
F.axisX, F.axisY = 0, -1 -- fixed first hotbar slot
wheel:update()
controller:onReleaseLeft()
assert(not wheel.open and F.hotbars[0].equips == equips + 3
    and F.hotbars[0].equipped == crowbar,
    "root hotbar release must dispatch the same native action as explicit confirmation")
F.axisY = 0
controller:onPressLeft()
wheel = F.joypad.focus
F.axisY = -1; wheel:update()
controller:onPressButton(Joypad.AButton)
assert(wheel.open and F.joypad.focus == wheel and F.hotbars[0].equips == equips + 3,
    "A must not equip a highlighted root item or release wheel focus")
local ignoredAReleases = nativeButtonReleases
controller:onReleaseButton(Joypad.AButton)
assert(nativeButtonReleases == ignoredAReleases,
    "an ignored wheel A press must still consume its gameplay release")
pressR2(wheel)
controller:onReleaseLeft()
assert(not wheel.open and F.hotbars[0].equips == equips + 4 and F.hotbars[0].equipped == crowbar
    and not F.joypad.focus and F.buttonsActive,
    "R2 must equip the selected hotbar item directly and return focus to gameplay")

local contextCalls, contextBuilds, lastNativeMenu = 0, 0, nil
local contextObject = {}
local function inspectContext(target)
    assert(target == contextObject); contextCalls = contextCalls + 1
end
F.prompts[0].objects = { contextObject }
ISContextMenu = {}
ISContextManager = { getInstance = function() return {
    createWorldMenu = function()
        contextBuilds = contextBuilds + 1
        lastNativeMenu = {
            options = {
                { name = "Inspect", target = contextObject, onSelect = inspectContext },
                { name = "Unavailable", isDisabled = true, onSelect = function() error("disabled") end },
            },
            visible = true,
            hideSelfAndChildren2 = function(self) self.visible = false end,
        }
        return lastNativeMenu
    end,
} end }
F.keys = {}
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
click(7)
assert(#wheel.session.pages == 2 and not lastNativeMenu.visible and contextCalls == 0,
    "Context must open native options inside the radial without showing a popup or running an action")
local buildsBefore = contextBuilds
for _ = 1, 50 do wheel:update() end
assert(contextBuilds == buildsBefore, "an open context submenu must do no recurring native menu builds")
click(2)
assert(wheel.open and contextCalls == 0, "disabled context options must remain inert")
click(1)
assert(not wheel.open and contextCalls == 1 and F.prompts[0].calls == 0,
    "a mouse choice must revalidate and run the selected native action directly")
assert(#wheel.session.pages[1].entries == 0,
    "closing the wheel must release its context targets and callback snapshot")
F.keys = {}
F.axisX, F.axisY = 0, 0
controller:onPressLeft()
wheel = F.joypad.focus
F.axisY = 1; wheel:update() -- bottom Context anchor
controller:onReleaseLeft()
controller:onPressButton(Joypad.RBumper)
assert(#wheel.session.pages == 2 and F.joypad.focus == wheel,
    "controller submenu entry must keep focus on the custom wheel")
controller:onPressButton(Joypad.AButton)
assert(contextCalls == 1, "inherited stick input must not activate a context option")
F.axisY = 0; wheel:update()
F.axisY = -1; wheel:update()
controller:onPressButton(Joypad.AButton)
assert(wheel.open and contextCalls == 1 and F.joypad.focus == wheel,
    "A must not execute a highlighted native context action")
pressR2(wheel)
assert(contextCalls == 2 and not F.joypad.focus and F.buttonsActive,
    "explicit controller confirmation must dispatch the native context action and restore gameplay")

local vehicle, vehicleCalls, vehicleBuilds = { driver = false, running = false,
    isDriver = function(self) return self.driver end,
    isEngineRunning = function(self) return self.running end }, 0, 0
local radial = { slices = {}, sounds = {}, shown = false }
function radial:isReallyVisible() return self.shown end
function radial:clear() self.slices = {} end
function radial:addSlice(label, texture, callback, ...)
    self.slices[#self.slices + 1] = { text = label, texture = texture,
        command = { callback, ... } }
end
function radial:addToUIManager() self.shown = true end
getPlayerRadialMenu = function() return radial end
local function honk(target)
    assert(target == vehicle); vehicleCalls = vehicleCalls + 1
end
ISVehicleMenu.showRadialMenu = function(current)
    vehicleBuilds = vehicleBuilds + 1
    radial:clear()
    radial:addSlice("Honk", nil, honk, current:getVehicle() or current.nearVehicle)
    radial:addSlice("Unavailable", nil, nil)
    radial:addToUIManager()
    setJoypadFocus(current:getPlayerNum(), radial)
end
player.nearVehicle = vehicle
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(wheel.session.pages[1].entries[8].enabled, "Vehicle must occupy the sector beside Context")
click(8)
assert(#wheel.session.pages == 2 and not radial.shown and not F.joypad.focus,
    "Vehicle choices must open inside the wheel without showing the native radial")
local vehicleBuildsBefore = vehicleBuilds
for _ = 1, 50 do wheel:update() end
assert(vehicleBuilds == vehicleBuildsBefore, "vehicle choices must not rebuild on idle frames")
click(2)
assert(wheel.open and vehicleCalls == 0, "disabled vehicle choices must stay inert")
click(1)
assert(not wheel.open and vehicleCalls == 1 and vehicleBuilds == vehicleBuildsBefore + 1,
    "vehicle confirmation must rebuild and dispatch one fresh native action")
player.nearVehicle = nil
player.vehicle = vehicle
F.axisX, F.axisY = 0, 0
controller:onPressLeft()
wheel = F.joypad.focus
assert(#wheel.session.pages == 2 and wheel.session.pages[2].category == "vehicle"
    and #wheel.session.pages[1].entries == 11
    and wheel.session.pages[1].entries[7].action == "vehicle" and wheel.session.pages[1].entries[7].enabled
    and wheel.session.pages[1].entries[6].action == "context" and not wheel.session.pages[1].entries[6].enabled
    and wheel.centerVisible, "seated opening must enter Vehicle directly and show its center at neutral")
controller:onReleaseLeft()
assert(wheel.open and vehicleCalls == 1, "D-pad release must not run a vehicle action")
controller:onPressButton(Joypad.BButton)
assert(#wheel.session.pages == 1 and wheel.open and F.joypad.focus == wheel,
    "B from the initial Vehicle page must return to the main wheel")
F.axisX, F.axisY = 0, 0; wheel:update()
do
    local angle = wheel.session.pages[1].angles[7].center
    F.axisX, F.axisY = math.cos(angle), math.sin(angle); wheel:update()
end
controller:onPressButton(Joypad.RBumper)
assert(#wheel.session.pages == 2 and F.joypad.focus == wheel,
    "the main wheel must still allow explicit reentry into Vehicle")
F.axisX, F.axisY = 0, 0; wheel:update()
F.axisY = -1; wheel:update()
controller:onPressButton(Joypad.AButton)
assert(wheel.open and vehicleCalls == 1,
    "A must not execute a highlighted native vehicle action")
pressR2(wheel)
assert(vehicleCalls == 2 and not wheel.open and not F.joypad.focus,
    "R2 must explicitly confirm a native vehicle action")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(wheel.open and wheel.vehicleAtOpen == vehicle and #wheel.session.pages == 2
    and wheel.session.pages[2].category == "vehicle",
    "plain V must open the Vehicle page directly while seated")
wheel:close()

-- Engine shortcut uses the offered native action and the normal vehicle input
-- guard. Its prominent hint must fit inside the center at Deck resolution.
local originalVehicleMenu = ISVehicleMenu.showRadialMenu
local engineStarts, engineStops = 0, 0
ISVehicleMenu.onStartEngine = function(current)
    assert(current == player and not player:isBlockMovement())
    engineStarts, vehicle.running = engineStarts + 1, true
end
ISVehicleMenu.onShutOff = function(current)
    assert(current == player and not player:isBlockMovement())
    engineStops, vehicle.running = engineStops + 1, false
end
ISVehicleMenu.showRadialMenu = function(current)
    originalVehicleMenu(current)
    if vehicle.driver and not F.engineUnavailable then
        radial:addSlice(vehicle.running and "Shut off" or "Start engine", nil,
            vehicle.running and ISVehicleMenu.onShutOff or ISVehicleMenu.onStartEngine, current)
    end
end
vehicle.driver = true
local camperOpened, camperAccessible = 0, true
CamperVanUIAPI = {
    hasCapability = function(name) return name == "dashboard.open" end,
    canOpenDashboard = function(current, target)
        return current == player and target == vehicle and camperAccessible
    end,
    openDashboard = function(current, target)
        assert(current == player and target == vehicle and not player:isBlockMovement())
        assert(not F.joypad.focus, "wheel focus must be released before the dashboard opens")
        camperOpened = camperOpened + 1
        return true
    end,
}
controller:onReleaseLeft()
F.axisX, F.axisY, F.rt = 0, 0, false
controller:onPressLeft()
wheel = F.joypad.focus
controller:onReleaseLeft()
assert(#wheel.session.pages == 2 and player:isBlockMovement())
local camperIndex
for index, entry in ipairs(wheel.session.pages[2].entries) do
    if entry.action == "camperDashboard" then camperIndex = index end
end
assert(camperIndex and camperIndex <= 4, "camper dashboard must be on the first seated Vehicle page")
local camperAngle = wheel.session.pages[2].angles[camperIndex].center
F.axisX, F.axisY = math.cos(camperAngle), math.sin(camperAngle)
wheel:update()
controller:onPressButton(Joypad.AButton)
assert(wheel.open and camperOpened == 0, "A must not open the dashboard")
camperAccessible = false
pressR2(wheel)
assert(wheel.open and camperOpened == 0, "lost camper access must reject confirmation")
camperAccessible = true
pressR2(wheel)
assert(not wheel.open and camperOpened == 1, "R2 must open the dashboard directly from the seated page")
CamperVanUIAPI = nil
local function seatedWheel(x, y)
    controller:onReleaseLeft()
    F.axisX, F.axisY, F.rt = x or 0, y or 0, false
    controller:onPressLeft()
    local result = F.joypad.focus
    controller:onReleaseLeft()
    assert(result.open and #result.session.pages == 2 and not radial.shown)
    return result
end
wheel = seatedWheel()
local buildsAtOpen = vehicleBuilds
for _ = 1, 5 do wheel:update(); wheel:prerender() end
assert(vehicleBuilds == buildsAtOpen, "engine hints must not rebuild native menus while rendering or idle")
local engineHint, backHint, engineBadge, backBadge
for _, record in ipairs(wheel.textRecords) do
    if record.zoom and record.value:match("^Start") then engineHint = record end
    if record.value == "Back" then backHint = record end
end
for _, draw in ipairs(wheel.textureDraws) do
    if draw.texture == "native-Y" then engineBadge = draw end
    if draw.texture == "native-B" then backBadge = draw end
end
assert(engineHint and backHint and engineBadge and backBadge
    and engineHint.font == UIFont.Small and backHint.font == UIFont.Small
    and engineHint.zoom > 1 and backHint.zoom > 1
    and engineHint.alpha > backHint.alpha and engineBadge.width == backBadge.width
    and engineBadge.width == 22 and backHint.y > wheel.layoutData.center + 50
    and engineHint.y < backHint.y, "larger vehicle shortcuts must retain the brighter Y action above the lowered Back hint")
local hintRadius = wheel.layoutData.inner - 4
for _, draw in ipairs({ engineBadge, backBadge }) do
    for _, corner in ipairs({ { draw.x, draw.y }, { draw.x + draw.width, draw.y },
        { draw.x, draw.y + draw.height }, { draw.x + draw.width, draw.y + draw.height } }) do
        assert((corner[1] - wheel.layoutData.center) ^ 2 + (corner[2] - wheel.layoutData.center) ^ 2
            < hintRadius ^ 2, "controller hints must remain entirely inside the center circle")
    end
end
controller:onPressButton(Joypad.AButton)
assert(wheel.open and engineStarts == 0, "neutral A must not dispatch the Y engine shortcut")
controller:onPressButton(Joypad.YButton)
assert(not wheel.open and engineStarts == 1 and engineStops == 0
    and vehicleBuilds == buildsAtOpen + 1 and F.buttonsActive,
    "Y must revalidate and dispatch native start once, closing and restoring gameplay")
controller:onReleaseButton(Joypad.YButton)
wheel = seatedWheel()
wheel:prerender()
assert(table.concat(wheel.drawnTexts, "|"):find("Stop engine", 1, true),
    "a running engine must show the stop action")
controller:onPressButton(Joypad.YButton)
assert(not wheel.open and engineStops == 1 and not vehicle.running,
    "Y must dispatch native shutoff for a running engine")
controller:onReleaseButton(Joypad.YButton)

wheel = seatedWheel(1, 0)
wheel:update()
assert(wheel.session.needsCenter and not wheel.session.selected,
    "direct Vehicle opening must retain the already-held-stick guard")
wheel:close()
wheel = seatedWheel()
F.engineUnavailable = true
controller:onPressButton(Joypad.YButton)
assert(wheel.open and wheel.notice and engineStarts == 1,
    "a removed native engine action must fail revalidation without dispatch")
wheel:close()
wheel = seatedWheel()
controller:onPressButton(Joypad.YButton)
assert(wheel.open and not wheel:vehicleEngineEntry() and engineStarts == 1,
    "missing native engine choices must not fabricate a shortcut")
wheel:close()
F.engineUnavailable = false
wheel = seatedWheel()
vehicle.driver = false
controller:onPressButton(Joypad.YButton)
assert(wheel.open and not wheel:vehicleEngineEntry() and engineStarts == 1,
    "changing to a passenger seat must disable the engine shortcut")
wheel:close()
ISVehicleMenu.showRadialMenu = originalVehicleMenu
player.vehicle = nil

local centerProvider = require "RadialReach/CenterAction"
local originalPick, originalPrepare, originalExecute =
    centerProvider.pick, centerProvider.prepare, centerProvider.execute
local centerCalls = 0
centerProvider.pick = function() return { kind = "test", label = "Suggested action",
    hint = "Y: Driver seat", target = player } end
centerProvider.prepare = function() return true end
centerProvider.execute = function() centerCalls = centerCalls + 1 end
local originalForOpening, suggestionBuilds = centerProvider.forOpening, 0
centerProvider.forOpening = function(current)
    suggestionBuilds = suggestionBuilds + 1
    return originalForOpening(current)
end
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
local cancelledPreview = RadialReach.wheels[0]
assert(suggestionBuilds == 0 and cancelledPreview.centerVisible,
    "opening must show the center without blocking on nearby suggestions")
cancelledPreview:close()
cancelledPreview:prerender()
cancelledPreview:update()
assert(suggestionBuilds == 0, "closing before the first frame must discard pending collection")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(suggestionBuilds == 0 and wheel.centerVisible,
    "each opening must show the center before the native menu scan")
F.mouseX, F.mouseY = wheel.layoutData.center, wheel.layoutData.center
wheel:update()
assert(suggestionBuilds == 0, "updates before the first render must leave collection deferred")
wheel.drawnTexts = {}
wheel:prerender()
assert(suggestionBuilds == 0 and wheel.centerVisible and #wheel.drawing > 0
    and table.concat(wheel.drawnTexts, "|"):find("VITALS", 1, true)
    and not table.concat(wheel.drawnTexts, "|"):find("Suggested action", 1, true),
    "the first frame must draw the root sectors and stats before native collection")
wheel.drawing = {}
wheel:update()
assert(suggestionBuilds == 1 and wheel.centerVisible,
    "the update after the first frame must collect suggestions")
wheel:update()
assert(suggestionBuilds == 1, "idle updates must not repeat suggestion collection")
wheel.drawnTexts = {}
wheel:prerender()
assert(#wheel.drawing <= 200 and wheel.centerVisible
    and table.concat(wheel.drawnTexts, "|"):find("Suggested action", 1, true),
    "an available suggestion must appear in the center before any selection")
assert(not table.concat(wheel.drawnTexts, "|"):find("VITALS", 1, true),
    "nearby action text must replace quick stats while it is available")
assert(table.concat(wheel.drawnTexts, "|"):find("Driver seat", 1, true),
    "an available entry suggestion must advertise Y inside the center")
local suggestionCentered = false
for _, record in ipairs(wheel.textRecords or {}) do
    if record.value == "Suggested action" and record.alignment == "center"
        and record.x == wheel.layoutData.center then suggestionCentered = true end
end
assert(suggestionCentered, "center action titles must be centered in the disk")
local middle = wheel.layoutData.center
wheel:selectMouse(wheel.geometry[1].x, wheel.geometry[1].y)
assert(wheel.centerVisible, "mouse sector hover must show the center")
wheel.drawnTexts = {}
wheel:prerender()
assert(table.concat(wheel.drawnTexts, "|"):find(wheel.session.pages[1].entries[1].label, 1, true)
    and not table.concat(wheel.drawnTexts, "|"):find("Suggested action", 1, true),
    "selected item details must take the center while a suggestion remains available")
assert(not table.concat(wheel.drawnTexts, "|"):find("Driver seat", 1, true),
    "the Y suggestion hint must not overlap selected-sector details")
wheel:selectMouse(middle, middle)
assert(wheel.centerVisible and not wheel.session.selected,
    "the available suggestion must return when the pointer leaves the sector")
wheel.drawnTexts = {}
wheel:prerender()
assert(table.concat(wheel.drawnTexts, "|"):find("Suggested action", 1, true),
    "the suggestion must return at neutral")
wheel:onKeyPress(Keyboard.KEY_Y)
assert(centerCalls == 1 and not wheel.open and F.eatenKey == Keyboard.KEY_Y,
    "Y must execute one revalidated suggestion in mouse mode")
-- Mouse clicks only confirm a suggestion already shown in the center.
local mouseCalls, mousePrepares = 0, 0
local savedMouseExecute, savedMouseOpening = centerProvider.execute, centerProvider.forOpening
centerProvider.execute = function() mouseCalls = mouseCalls + 1 end
centerProvider.prepare = function() mousePrepares = mousePrepares + 1; return true end
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:onMouseDown(middle, middle)
wheel:onMouseUp(middle, middle)
wheel:onMouseDoubleClick(middle, middle)
assert(wheel.open and mouseCalls == 0 and mousePrepares == 0,
    "a quick click on pending stats must not reveal and dispatch an unseen action")
wheel:prerender(); wheel:update()
wheel:onMouseDown(middle, middle)
wheel:onMouseUp(middle, middle)
assert(not wheel.open and mouseCalls == 1 and mousePrepares == 1,
    "a displayed center suggestion must revalidate and dispatch once")
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:prerender(); wheel:update()
wheel:selectMouse(wheel.geometry[1].x, wheel.geometry[1].y)
wheel:onMouseDown(middle, middle)
assert(not wheel.open and mouseCalls == 2,
    "returning from a sector to click the center must dispatch its suggestion")
centerProvider.prepare = function() mousePrepares = mousePrepares + 1; return false end
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:prerender(); wheel:update()
wheel:onMouseDown(middle, middle)
assert(wheel.open and not wheel.centerAction and wheel.notice and mouseCalls == 2,
    "stale center clicks must fail fresh validation without dispatch")
wheel:close()
centerProvider.forOpening = function() return nil end
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:prerender(); wheel:update()
wheel:onMouseDown(middle, middle)
assert(wheel.open and mouseCalls == 2, "an empty center click must remain inert")
require("RadialReach/Session").push(wheel.session, { { label = "Nested" } }, "Nested", "context")
wheel.centerAction = { kind = "test" }
wheel:onMouseDown(middle, middle)
assert(wheel.open and #wheel.session.pages == 2 and mouseCalls == 2,
    "submenu center clicks must not execute root suggestions")
wheel:close()
centerProvider.prepare = function() return true end
centerProvider.forOpening = function()
    return nil, { label = "Dismantle", children = { { label = "Radio", action = "contextOption" } } }
end
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:prerender(); wheel:update()
wheel:onMouseDown(middle, middle)
assert(wheel.open and #wheel.session.pages == 2 and not wheel.session.needsCenter and mouseCalls == 2,
    "an X-only displayed suggestion must open its chooser on center click without executing a leaf")
wheel:onMouseUp(middle, middle)
assert(#wheel.session.pages == 2 and mouseCalls == 2, "chooser-opening release must stay inert")
wheel:close()
centerProvider.execute, centerProvider.forOpening = savedMouseExecute, savedMouseOpening
centerProvider.prepare = function() return false end
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel:onKeyPress(Keyboard.KEY_Y)
assert(wheel.open and wheel.centerVisible and not wheel.centerAction
    and wheel.notice and centerCalls == 1,
    "a stale suggested action must stay open and execute nothing")
wheel:close()
centerProvider.prepare = function() return true end
F.axisX, F.axisY = 0, 0
controller:onPressLeft()
wheel = F.joypad.focus
wheel:prerender()
wheel:update()
assert(wheel.centerVisible, "an available suggestion must show at controller neutral")
controller:onPressButton(Joypad.RBumper)
assert(wheel.open and centerCalls == 1, "R1 with no sector selected must leave the center action alone")
F.rt = false; wheel:update()
F.rt = true; wheel:update()
assert(wheel.open and centerCalls == 1,
    "R2 with no sector selected must leave the center action to its Y shortcut")
F.rt = false; wheel:update()
controller:onPressButton(Joypad.AButton)
assert(wheel.open and centerCalls == 1,
    "A on a neutral stick must leave hidden suggestions alone")
F.axisY = -1; wheel:update()
F.axisY = 0; wheel:update()
controller:onPressButton(Joypad.AButton)
assert(wheel.open and centerCalls == 1,
    "A after recentering the stick must leave hidden suggestions alone")
controller:onPressButton(Joypad.YButton)
controller:onReleaseLeft()
assert(centerCalls == 2 and not wheel.open and not F.joypad.focus,
    "Y must execute the suggested action once; D-pad release stays inert")
F.axisX = 1
controller:onPressLeft()
wheel = F.joypad.focus
controller:onPressButton(Joypad.AButton)
assert(wheel.open and centerCalls == 2,
    "A must not trigger the center while the stick is away from neutral")
controller:onPressButton(Joypad.YButton)
controller:onReleaseLeft()
assert(centerCalls == 3 and not wheel.open,
    "Y may trigger a suggestion without requiring a stick selection")
F.axisX = 0
local originalDismantle = centerProvider.dismantle
centerProvider.dismantle = function() return { kind = "shortcutChoices", label = "Dismantle nearby item",
    hint = "X: Choose item", children = { { label = "Radio", action = "contextOption" },
        { label = "Chair", action = "contextOption" } } } end
local beforeFastX = suggestionBuilds
controller:onPressLeft()
wheel = F.joypad.focus
controller:onPressButton(Joypad.XButton)
assert(suggestionBuilds == beforeFastX + 1 and #wheel.session.pages == 2,
    "X before the first render must resolve its own chooser immediately")
wheel:close()
controller:onReleaseLeft()
controller:onPressLeft()
wheel = F.joypad.focus
wheel:prerender()
wheel:update()
wheel.drawing, wheel.textRecords, wheel.textureDraws = {}, {}, {}
wheel.drawnTexts = {}
wheel:prerender()
assert(table.concat(wheel.drawnTexts, "|"):find("Choose item", 1, true)
    and table.concat(wheel.drawnTexts, "|"):find("Driver seat", 1, true),
    "both available shortcut hints must fit inside the neutral center")
local yHint, xHint
for _, record in ipairs(wheel.textRecords) do
    if record.value == "Driver seat" then yHint = record end
    if record.value == "Choose item" then xHint = record end
end
assert(yHint and xHint and yHint.font == UIFont.Medium and xHint.font == UIFont.Small
    and yHint.alpha > xHint.alpha and yHint.y < xHint.y,
    "Y must be larger and brighter, with X faded below it")
local yBadge, xBadge
for _, draw in ipairs(wheel.textureDraws or {}) do
    if draw.texture == "native-Y" then yBadge = draw end
    if draw.texture == "native-X" then xBadge = draw end
end
assert(yBadge and xBadge and yBadge.width == 28 and xBadge.width == 20
    and yBadge.alpha > xBadge.alpha and yBadge.y < xBadge.y,
    "shortcut hints must use vanilla button glyphs with a larger primary Y badge")
controller:onPressButton(Joypad.XButton)
assert(wheel.open and #wheel.session.pages == 2 and #wheel.session.pages[2].entries == 2
    and centerCalls == 3, "X opens only the dismantle chooser without dispatching Y")
controller:onReleaseLeft()
assert(wheel.open, "releasing D-pad after opening the chooser must not perform an action")
controller:onPressButton(Joypad.BButton)
assert(#wheel.session.pages == 1, "B returns from dismantling to the root")
controller:onPressButton(Joypad.BButton)
centerProvider.dismantle = originalDismantle
controller:onReleaseLeft()
controller.left = true
local beforeQuick = centerCalls
controller:onPressButton(Joypad.YButton)
assert(centerCalls == beforeQuick + 1 and not F.joypad.focus and controller.radialReachLeftHeld,
    "a held Left+Y chord before the display callback must open, recheck and dispatch once")
controller:onPressLeft()
assert(not F.joypad.focus and centerCalls == beforeQuick + 1,
    "the later D-pad callback must not reopen after a quick shortcut")
controller:onPressButton(Joypad.YButton)
assert(not F.joypad.focus and centerCalls == beforeQuick + 1,
    "another Y press during the same Left hold must not reopen or redispatch")
controller.left = false
controller:onReleaseLeft()
controller:onPressButton(Joypad.YButton)
assert(not F.joypad.focus and centerCalls == beforeQuick + 1,
    "Y without held Left must keep its native gameplay behavior")
controller.left = true
F.joypad.isDoingNavigation = true
controller:onPressButton(Joypad.YButton)
assert(not F.joypad.focus and centerCalls == beforeQuick + 1,
    "a fast chord must not intercept controller navigation")
F.joypad.isDoingNavigation = false
controller.left = false
-- RV pairs share the existing center renderer, using enlarged muted glyphs.
-- Swapping the game's glyph set must never change which physical shortcut runs.
local savedOpening, savedExecute = centerProvider.forOpening, centerProvider.execute
local savedYTexture, savedXTexture = Joypad.Texture.YButton, Joypad.Texture.XButton
local rvDispatched = {}
centerProvider.forOpening = function()
    return {kind = "rvExit", rvInteriorAction = true, label = "RV interior", hint = "Y: Exit RV"},
        {kind = "rvRoomLight", rvInteriorAction = true, label = "RV interior", hint = "X: Light off"}
end
centerProvider.execute = function(_, action) rvDispatched[#rvDispatched + 1] = action.kind end
for _, style in ipairs({"Xbox", "PlayStation", "Nintendo"}) do
    Joypad.Texture.YButton, Joypad.Texture.XButton = {path = style .. "-top"}, {path = style .. "-left"}
    controller:onReleaseLeft()
    F.axisX, F.axisY = 0, 0
    controller:onPressLeft()
    wheel = F.joypad.focus
    wheel:prerender(); wheel:update()

    wheel.textureDraws, wheel.textRecords = {}, {}
    wheel:prerender()
    local badges, actionIcons = {}, {}
    for _, draw in ipairs(wheel.textureDraws) do
        if draw.texture == "media/textures/rvInteriorExit.png" or draw.texture == "Item_LightBulb" then
            actionIcons[#actionIcons + 1] = draw
            assert(draw.width == 24 and draw.height == 24 and draw.alpha == 0.55)
        end
        if draw.texture == style .. "-top" or draw.texture == style .. "-left" then
            badges[#badges + 1] = draw
            assert(draw.width == 32 and draw.height == 32 and draw.alpha == 0.55,
                "both RV controls must use the larger dimmed button style")
            local radius = wheel.layoutData.inner - 4
            for _, corner in ipairs({{draw.x, draw.y}, {draw.x + draw.width, draw.y},
                {draw.x, draw.y + draw.height}, {draw.x + draw.width, draw.y + draw.height}}) do
                assert((corner[1] - wheel.layoutData.center)^2 + (corner[2] - wheel.layoutData.center)^2
                    < radius^2, "both RV buttons must fit inside the center circle at 1280x800")
            end
        end
    end
    assert(#actionIcons == 2, "both RV suggestions must display their own action icon")
    assert(#badges == 2 and badges[1].y + badges[1].height < badges[2].y,
        "both controller-specific RV glyphs must be visible without overlap")
    local textCount = 0
    for _, text in ipairs(wheel.textRecords) do
        if text.value == "Exit RV" or text.value == "Light off" then
            assert(text.font == UIFont.Medium and text.alpha == 0.55)
            textCount = textCount + 1
        end
    end
    assert(textCount == 2, "each enlarged RV control must retain its action label")
    controller:onPressButton(Joypad.XButton)
    assert(not wheel.open and rvDispatched[#rvDispatched] == "rvRoomLight" and F.buttonsActive,
        "the left face button must toggle the room light and restore gameplay")
    controller:onReleaseLeft()
    controller:onPressLeft()
    wheel = F.joypad.focus
    controller:onPressButton(Joypad.YButton)
    assert(not wheel.open and rvDispatched[#rvDispatched] == "rvExit" and F.buttonsActive,
        "the top face button must exit the RV, including before the first render")
end
assert(#rvDispatched == 6, "each RV button press must dispatch exactly once")
controller:onReleaseLeft()
centerProvider.forOpening, centerProvider.execute = savedOpening, savedExecute
Joypad.Texture.YButton, Joypad.Texture.XButton = savedYTexture, savedXTexture

centerProvider.pick, centerProvider.prepare, centerProvider.execute =
    originalPick, originalPrepare, originalExecute
centerProvider.forOpening = originalForOpening

local function checkCenterResource(item, expectedLabel, expectedValue, expectWarning)
    player.inventory.values[#player.inventory.values + 1] = item
    F.hotbars[0].attachedItems[2] = item
    F.keys = {}
    startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
    local preview = RadialReach.wheels[0]
    local point = preview.geometry[2]
    preview:selectMouse(point.x, point.y)

    preview:prerender()
    local labelRow, valueRow
    for _, record in ipairs(preview.textRecords or {}) do
        if record.value == expectedLabel then labelRow = record end
        if record.value == expectedValue then valueRow = record end
    end
    assert(labelRow and valueRow and labelRow.alignment == "left"
        and valueRow.alignment == "right" and labelRow.y == valueRow.y
        and labelRow.x < preview.layoutData.center
        and valueRow.x > preview.layoutData.center,
        "selected item resource must show its label and emphasized value on one row")
    local _, warning = countMarkers(preview)
    assert(warning == (expectWarning and 1 or 0),
        "resource marks must reflect current item charge without extra inventory scans")
    preview:close()
    F.hotbars[0].attachedItems[2] = nil
    player.inventory.values[#player.inventory.values] = nil
end
-- Cheat toggles must refresh the center while the same wheel remains open.
local cheatGun = F.item("Base.CheatTestGun", "HandWeapon")
cheatGun.ranged, cheatGun.maxAmmo, cheatGun.chamber, cheatGun.maxCondition = true, 15, true, 10
function player:isUnlimitedAmmo() return self.unlimitedAmmo or false end
player.inventory.values[#player.inventory.values + 1] = cheatGun
F.hotbars[0].attachedItems[2] = cheatGun
local savedAmmo, savedChambered, savedCondition = cheatGun.ammo, cheatGun.chambered, cheatGun.condition
cheatGun.ammo, cheatGun.chambered, cheatGun.condition = 0, false, cheatGun.maxCondition
local ammoPreview = require("RadialReach/Wheel"):new(player)
local ammoIndex
for index, entry in ipairs(ammoPreview.session.pages[1].entries) do
    if entry.item == cheatGun then ammoIndex = index end
end
assert(ammoIndex, "test gun must be available in the wheel")
local ammoPoint = ammoPreview.geometry[ammoIndex]
ammoPreview:selectMouse(ammoPoint.x, ammoPoint.y)

for _, unlimited in ipairs({ false, true, false }) do
    player.unlimitedAmmo = unlimited
    ammoPreview.textRecords, ammoPreview.drawing = {}, {}
    ammoPreview:prerender()
    local sawLabel, sawCount, segments = false, false, 0
    for _, record in ipairs(ammoPreview.textRecords) do
        if record.value == "Ammo" then sawLabel = true end
        if record.value == "0/15" then sawCount = true end
        assert(record.value ~= "∞", "center infinity must not rely on unavailable font glyphs")
    end
    for _, polygon in ipairs(ammoPreview.drawing) do
        if polygon.alpha == 0.98 and polygon.red == Theme.light1[1]
            and polygon.green == Theme.light1[2] then segments = segments + 1 end
    end
    local warning = 0
    for _, polygon in ipairs(ammoPreview.drawing) do
        if polygon.alpha == 0.40 and polygon.red == Theme.red[1]
            and polygon.green == Theme.red[2] then warning = warning + 1 / 6 end
    end
    assert(sawLabel and sawCount == not unlimited and segments == (unlimited and 32 or 0)
        and math.abs(warning - (unlimited and 0 or 1)) < 0.001,
        "center infinity and ammo warnings must update live and restore on cheat disable: "
            .. tostring(unlimited) .. "," .. tostring(sawLabel) .. "," .. tostring(sawCount)
            .. "," .. tostring(segments) .. "," .. tostring(warning))
end
ammoPreview:close()
F.hotbars[0].attachedItems[2] = nil
player.inventory.values[#player.inventory.values] = nil
cheatGun.ammo, cheatGun.chambered, cheatGun.condition = savedAmmo, savedChambered, savedCondition

local flashlight = F.item("Base.Flashlight", "DrainableComboItem", "Tool")
flashlight.charge = 0.65
function flashlight:getCurrentUsesFloat() return self.charge end
checkCenterResource(flashlight, "CHARGE", "65%")
flashlight.charge = 0.12
checkCenterResource(flashlight, "CHARGE", "12%", true)
local bottle = F.item("Base.WaterBottle", "InventoryItem", "Container")
function bottle:getFluidContainer()
    return { getAmount = function() return 0.4 end, getCapacity = function() return 1 end }
end
checkCenterResource(bottle, "CONTENTS", "40%")
local radio = F.item("Base.Radio", "Radio", "Tool")
radio.charge = 0.5
function radio:getDeviceData()
    return { getIsBatteryPowered = function() return true end,
        getHasBattery = function() return true end, getPower = function() return self.charge end }
end
checkCenterResource(radio, "BATTERY", "50%")
radio.charge = 0.10
checkCenterResource(radio, "BATTERY", "10%", true)

local hotbar = setmetatable({ playerNum = 0,
    toolRender = { setVisible = function(self, value) self.visible = value end } }, { __index = ISHotbar })
assert(ISHotbar.update(hotbar) == "NATIVE_HOTBAR" and hotbar.visible
    and JoypadState.players[1] == F.joypad,
    "Radial Reach must leave native hotbar updates and controller state alone")
JoypadState.players[1] = nil
ISHotbar.update(hotbar)
assert(hotbar.visible and nativeHotbar == 2,
    "keyboard/mouse play must keep the vanilla hotbar visible")

-- Mod Options are applied while the game is running. The next wheel opening
-- must distribute the ring among only the enabled sectors.
local modOptions = PZAPI.ModOptions.Dict.RadialReach.dict
assert(modOptions.HideHotbar and not modOptions.HideHotbar:getValue(),
    "the vanilla hotbar must be visible by default")
modOptions.HideHotbar:setValue(true)
hotbar.toolRender.visible = true
assert(ISHotbar.update(hotbar) == "NATIVE_HOTBAR" and not hotbar.visible
    and not hotbar.toolRender.visible and nativeHotbar == 3,
    "hiding the hotbar must keep native updates running and dismiss its tooltip")
modOptions.HideHotbar:setValue(false)
ISHotbar.update(hotbar)
assert(hotbar.visible and nativeHotbar == 4,
    "turning the option off must restore native visibility during play")
player.nearVehicle = nil
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(#wheel.session.pages[1].entries == 11 and #wheel.geometry == 11,
    "opening away from vehicles must give their slice to the remaining sectors")
for _, entry in ipairs(wheel.session.pages[1].entries) do
    assert(entry.action ~= "vehicle" and entry.placeholder ~= "Vehicle")
end
player.nearVehicle = {}
assert(#wheel.geometry == 11,
    "a newly nearby vehicle must not move sectors during an active selection")
wheel:close()
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
local originalSectorX = wheel.geometry[2].x
assert(#wheel.session.pages[1].entries == 12)
modOptions.VehicleSector:setValue(false)
assert(#wheel.session.pages[1].entries == 12,
    "an already-open wheel must keep its current geometry")
wheel:close()
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(#wheel.session.pages[1].entries == 11 and #wheel.geometry == 11
    and wheel.geometry[2].x > originalSectorX,
    "a changed Mod Option must resize the sectors on the next opening")
modOptions.FoodSector:setValue(false)
modOptions.ContextSector:setValue(false)
wheel:close()
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
assert(#wheel.session.pages[1].entries == 9 and #wheel.geometry == 9,
    "disabling all lower menus must distribute the ring among hotbar slots")
wheel:close()
modOptions.FoodSector:setValue(true)
modOptions.ContextSector:setValue(true)
modOptions.VehicleSector:setValue(true)

-- Empty Essentials releases its slice only on a fresh opening, so inventory
-- changes cannot move a sector out from under an active mouse selection.
do
    local inventory, primary = player.inventory.values, player.primary
    player.inventory.values, player.primary = { rifle, nails }, nil
    startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
    wheel = RadialReach.wheels[0]
    assert(#wheel.geometry == 11 and #wheel.session.pages[1].entries == 11,
        "no available Essentials action must release its slice")
    for _, entry in ipairs(wheel.session.pages[1].entries) do
        assert(entry.action ~= "essentials" and entry.placeholder ~= "Essentials",
            "an empty Essentials category must leave no dim placeholder")
    end
    player.inventory.values, player.primary = inventory, primary
    assert(#wheel.geometry == 11, "newly available food must not move sectors while the wheel is open")
    wheel:close()
    startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
    wheel = RadialReach.wheels[0]
    assert(#wheel.geometry == 12, "Essentials must return on the next eligible opening")
    wheel:close()
end

-- Native hand changes must leave wheel entries, geometry and hotbar assignments intact.
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
local originalEntries = wheel.session.pages[1].entries
local originalGeometry = wheel.geometry
local originalAssignment = F.hotbars[0].attachedItems[1]
wheel:close()
local looseTool = F.item("Base.LooseTool", "HandWeapon", "ToolWeapon")
player.inventory.values[#player.inventory.values + 1] = looseTool
for _, held in ipairs({
    { primary = looseTool },
    { secondary = looseTool },
    {},
    { dropped = true },
}) do
    player.primary, player.secondary = held.primary, held.secondary
    for _, handler in ipairs(Events.OnEquipPrimary.handlers) do handler(player, held.primary) end
    for _, handler in ipairs(Events.OnEquipSecondary.handlers) do handler(player, held.secondary) end
    if held.dropped then player.inventory.values[#player.inventory.values] = nil end
    startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
    wheel = RadialReach.wheels[0]
    assert(#wheel.geometry == 12 and #wheel.session.pages[1].entries == 12,
        "equipping, putting away or dropping a loose tool must not add wheel sectors")
    for index, point in ipairs(wheel.geometry) do
        local entry = wheel.session.pages[1].entries[index]
        local original = originalEntries[index]
        assert((entry.item == original.item or ((entry.fallback or original.fallback
                or original.enabled == false) and entry.slot >= 6 and entry.slot <= 8))
            and entry.slot == original.slot
            and math.abs(point.x - originalGeometry[index].x) < 0.001
            and math.abs(point.y - originalGeometry[index].y) < 0.001,
            "loose tools may fill slots 6–8 but must preserve saved shortcuts and sector geometry")
        if entry.action == "equipment" then
            wheel:selectMouse(point.x, point.y)
            assert(wheel.session.selected == index,
                "mouse selection must still match the hotbar item's drawn position")
        end
    end
    assert(F.hotbars[0].attachedItems[1] == originalAssignment,
        "native hand changes must preserve the saved hotbar assignment")
    wheel:close()
end

-- Loose equipment follows the same mouse confirmation and focus handoff as a
-- saved attachment, without invoking activateSlot on an empty native slot.
player.inventory.values[#player.inventory.values + 1] = looseTool
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
local looseIndex
for index, entry in ipairs(wheel.session.pages[1].entries) do
    if entry.item == looseTool then
        assert(entry.fallback and entry.slot >= 6 and entry.slot <= 8)
        looseIndex = index
    end
end
assert(looseIndex, "a carried loose tool must occupy one of the three requested fallback slots")
local looseEquips, looseActivations = F.hotbars[0].equips, F.hotbars[0].activations
sector(looseIndex)
assert(F.hotbars[0].equips == looseEquips, "hovering a fallback must not equip it")
click(looseIndex)
assert(not wheel.open and F.hotbars[0].equipped == looseTool
    and F.hotbars[0].equips == looseEquips + 1
    and F.hotbars[0].activations == looseActivations and not F.joypad.focus,
    "one click must equip a carried fallback and return focus without activating a native slot")
player.inventory.values[#player.inventory.values] = nil

-- Only generated overflow slots use ellipses and darker backgrounds.
local iconSession = require "RadialReach/Session"
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel.session = iconSession.new({
    { label = "Gardening", children = { { label = "Dig" } } },
    { label = "Craft", children = { { label = "Make" } }, texture = { path = "test/craft" } },
    { label = "More actions", navigation = "more", children = {
        { label = "More actions", navigation = "more", children = { {label = "Next"} } },
    } },
}, 0, 0)
wheel:rebuildGeometry()
wheel.drawnTexts, wheel.textureDraws, wheel.rects, wheel.drawing = {}, {}, {}, {}
wheel:prerender()
local visibleLabels = table.concat(wheel.drawnTexts, "|")
assert(visibleLabels:find("Gardening", 1, true) and visibleLabels:find("More actions", 1, true),
    "ordinary text submenus and overflow slots retain identifying labels")
local nativeIcon
for _, draw in ipairs(wheel.textureDraws) do
    if draw.texture == "test/craft" then nativeIcon = draw end
end
local overflowDots = 0
for _, rect in ipairs(wheel.rects) do
    if rect.width < 10 and rect.height > 1 then overflowDots = overflowDots + 1 end
end
assert(nativeIcon and nativeIcon.width == 42 and overflowDots == 3,
    "native submenu artwork is preserved and only overflow draws three dots")
local faceIndex = 0
for index, geometry in ipairs(wheel.geometry) do
    local color = index == 3 and Theme.dark0 or Theme.dark1
    for _ in ipairs(geometry.faces) do
        faceIndex = faceIndex + 1
        local face = wheel.drawing[faceIndex]
        assert(face.red == color[1] and face.green == color[2] and face.blue == color[3],
            "only overflow slots receive the darker base fill")
    end
end
wheel.session.selected = 1
wheel.centerVisible = true
wheel.drawnTexts = {}
wheel:prerender()
assert(table.concat(wheel.drawnTexts, "|"):find("Gardening", 1, true),
    "submenu identity remains visible in the selected center")
wheel.session.selected = 3
wheel:enter()
wheel.drawing, wheel.rects = {}, {}
wheel:prerender()
local overflowDots = 0
for _, rect in ipairs(wheel.rects) do
    if rect.width == 42 / 24 * 3 and rect.height == 42 / 24 * 3 then overflowDots = overflowDots + 1 end
end
assert(overflowDots == 3 and wheel.drawing[1].red == Theme.dark0[1],
    "subsequent overflow pages retain the ellipsis and darker fill")
wheel.session.selected = 1
wheel.drawing = {}
wheel:prerender()
assert(wheel.drawing[1].red == Theme.selection[1], "selected overflow retains the normal sage highlight")
wheel:close()

-- Menu identity and category marks survive nested navigation during one opening.
local Session = require "RadialReach/Session"
local options = PZAPI.ModOptions.Dict.RadialReach.dict
local nested = { label = "More actions", navigation = "more", children = {
    { label = "Inspect", action = "test", texture = { path = "test/action" } } } }
startKey(Keyboard.KEY_V); releaseKey(Keyboard.KEY_V)
wheel = RadialReach.wheels[0]
wheel.session = Session.new({ { label = "Nearby actions", category = "context", children = { nested } } }, 0, 0)
wheel.session.selected = 1
wheel:enter()
local remembered = Session.page(wheel.session)
wheel:selectMouse(wheel.geometry[1].x, wheel.geometry[1].y)
local mouseX, mouseY = wheel.geometry[1].x, wheel.geometry[1].y
wheel:enter()
assert(Session.page(wheel.session).category == "context")
F.now = F.now + 100
wheel.textureDraws = {}

wheel:prerender()
local submenuIcon
for _, draw in ipairs(wheel.textureDraws) do
    if draw.texture == "test/action" then submenuIcon = draw end
end
assert(submenuIcon and submenuIcon.width == 42 and submenuIcon.height == 42
    and submenuIcon.x + 21 == wheel.geometry[1].x
    and submenuIcon.y + 21 == wheel.geometry[1].y,
    "nested action icons must use the larger centered sector size")
wheel:back()
assert(Session.page(wheel.session) == remembered and wheel.session.selected == 1)
wheel:selectMouse(mouseX, mouseY)
assert(wheel.session.selected == 1, "stationary pointer must retain the restored highlight")
F.now = F.now + 100
wheel.textureDraws = {}
wheel:prerender()
local categoryMark
for _, draw in ipairs(wheel.textureDraws) do
    if draw.width == 18 and draw.height == 18 then categoryMark = draw end
end
assert(categoryMark and categoryMark.y < wheel.layoutData.center
    and categoryMark.y > wheel.layoutData.center - wheel.layoutData.inner
    and categoryMark.x + categoryMark.width < wheel.layoutData.center - (wheel.layoutData.inner - 2) * 0.44,
    "the parent category mark must fit to the left of the ancestry rail")
assert(categoryMark.red == Theme.gray[1] and categoryMark.green == Theme.gray[2] and categoryMark.blue == Theme.gray[3]
    and math.abs(categoryMark.alpha - 0.40) < 0.001,
    "category marks must use the same muted gray as menu symbols at a softer opacity")
wheel.idleOpacity = 0.5
wheel.textureDraws = {}
wheel:prerender()
for _, draw in ipairs(wheel.textureDraws) do
    if draw.width == 18 then
        assert(math.abs(draw.alpha - categoryMark.alpha * 0.5) < 0.001,
            "category marks must fade at the same rate as the wheel")
    end
end
wheel.idleOpacity = 1
wheel:selectMouse(wheel.layoutData.center, wheel.layoutData.center)
wheel.textureDraws = {}
wheel:prerender()
local neutralCategory
for _, draw in ipairs(wheel.textureDraws) do
    if draw.width == 18 then neutralCategory = draw end
end
assert(neutralCategory, "neutral must retain the submenu category mark with the center")
assert(wheel.centerVisible and not wheel.session.selected,
    "mouse neutral must retain submenu ancestry without a highlighted action")
wheel.session.selected = 1
local balancedAlpha
for index = 1, 3 do
    options.Appearance:setValue(index)
    wheel.drawing = {}
    wheel:prerender()
    if index == 1 then
        assert(wheel.drawing[1].alpha < 0.98)
    elseif index == 2 then
        balancedAlpha = wheel.drawing[1].alpha
        assert(balancedAlpha == 0.98)
    else
        assert(wheel.drawing[1].alpha > balancedAlpha and wheel.drawing[1].alpha <= 1)
    end
end
options.Appearance:setValue(2)
wheel:close()
wheel.textureDraws, wheel.drawing = {}, {}
wheel:prerender()
wheel:drawCategory("context")
assert(#wheel.textureDraws == 0 and #wheel.drawing == 0 and not wheel.centerVisible,
    "closed wheels must not draw an orphan category mark or any ring geometry")

assert(loot:renderdetails(false) == "NATIVE_LOOT" and dots == 1 and texts[1] == "Nails (2)",
    "loot dots must annotate names without changing text, rows or vanilla return values")
assert(dotColor[1] == Theme.green[1] and dotColor[2] == Theme.green[2]
    and dotColor[3] == Theme.green[3], "loot dots must use the shared sage accent")
local scans = F.scans
for _ = 1, 50 do loot:renderdetails(false) end
assert(F.scans == scans, "drawing many loot rows must not rescan carried bags per frame")
local before = dots
loot:renderdetails(true)
local own = setmetatable({ player = 0, column2 = 40, itemHgt = 20, headerHgt = 10,
    fontHgt = 16 }, { __index = ISInventoryPane })
own:renderdetails(false)
assert(dots == before, "drag overlays and the player's own inventory must not gain loot indicators")
loot.throw = true
assert(not pcall(loot.renderdetails, loot, false) and not loot.radialReachTypes,
    "native render errors must clean up the transient annotation state")
require("RadialReach/Input").update()
assert(#Events.OnTick.handlers == 0, "input release polling must stop when no guard remains")

-- Mirror the native release path, which runs gameplay callbacks before focus
-- dispatch. Wheel-owned releases must never reach it, even after confirmation.
if F.joypad.focus and F.joypad.focus.isRadialReachWheel then F.joypad.focus:close() end
local releaseController = setmetatable({ joypad = F.joypad }, { __index = JoypadControllerData })
F.axisX, F.axisY, F.moveX, F.moveY, F.rt = 0, 0, 0, 0, false
releaseController:onPressLeft()
local beforeReleases = nativeButtonReleases
ISVehicleRegulator = { xPressed = { [2] = true } }
releaseController:onReleaseButton(Joypad.XButton)
assert(nativeButtonReleases == beforeReleases and not ISVehicleRegulator.xPressed[2],
    "X released over the wheel must clear the old cruise-control press without toggling it")
releaseController:onPressButton(Joypad.BButton)
assert(not F.joypad.focus, "B must close the wheel normally")
releaseController:onReleaseButton(Joypad.BButton)
assert(nativeButtonReleases == beforeReleases,
    "a wheel-owned B release must not reach native prompts after cancel")
releaseController:onReleaseButton(101)
assert(nativeButtonReleases == beforeReleases + 1,
    "unrelated gameplay releases must retain the original handler")
releaseController:onReleaseLeft()
print("[RadialReach test] controller/mouse controls, V, focus, layout and loot dots passed")

-- R1 replaces confirmation only in the optional compact controller mode.
getText = function(key) return key end
local sidebarOptions = PZAPI.ModOptions.Dict.RadialReach.dict
sidebarOptions.SidebarWheel:setValue(true)
JoypadState.players[1] = F.joypad
local sidebarButton = { enable = true, image = { path = "native-sidebar" },
    getIsVisible = function() return true end }
local sidebarCalls, nativeWindow = 0, {}
sidebarButton.onclick = function()
    sidebarCalls = sidebarCalls + 1
    setJoypadFocus(0, nativeWindow)
end
F.data[0].equipped = { invBtn = sidebarButton }
F.axisX, F.axisY, F.rt, F.moveX, F.moveY = 0, 0, false, 0, 0
releaseController:onPressLeft()
wheel = F.joypad.focus
local equipmentSession = wheel.session
releaseController:onPressButton(Joypad.RBumper)
assert(wheel.open and wheel.sidebarMode and #wheel.session.pages[1].entries == 1
    and wheel.session.needsCenter and wheel.session.latched,
    "R1 must switch to a latched sidebar wheel and require recentering")
releaseController:onReleaseLeft()
assert(wheel.open and sidebarCalls == 0, "D-pad release must never dispatch sidebar actions")
local callsBefore = centerCalls
releaseController:onPressButton(Joypad.YButton)
releaseController:onPressButton(Joypad.XButton)
assert(wheel.sidebarMode and sidebarCalls == 0 and centerCalls == callsBefore,
    "sidebar mode must suppress equipment suggestions")
releaseController:onPressButton(Joypad.BButton)
assert(wheel.session == equipmentSession and not wheel.sidebarMode and wheel.open,
    "B from sidebar root must return to equipment")
releaseController:onPressButton(Joypad.RBumper)
F.axisX, F.axisY = 0, -1
releaseController:onPressButton(Joypad.AButton)
assert(sidebarCalls == 0 and wheel.open, "held stick must not confirm across a wheel switch")
F.axisX, F.axisY = 0, 0
wheel:sampleStick()
F.axisX, F.axisY = 0, -1
releaseController:onPressButton(Joypad.AButton)
assert(sidebarCalls == 0 and wheel.open and F.joypad.focus == wheel,
    "A must not activate a highlighted sidebar action after recentering")
pressR2(wheel)
assert(sidebarCalls == 1 and not wheel.open and F.joypad.focus == nativeWindow
    and F.buttonsActive, "sidebar confirmation must close first and preserve native window focus")
releaseController:onReleaseButton(Joypad.AButton)
F.joypad.focus = nil
F.axisX, F.axisY = 0, 0
releaseController:onReleaseLeft()
RadialReach.toggleMousePreview()
wheel = RadialReach.wheels[0]
assert(wheel.inputMode == "mouse" and not wheel.sidebarMode)
wheel:switchWheel()
assert(not wheel.sidebarMode and wheel.open, "mouse wheel must never switch to the sidebar")
wheel:close()
sidebarOptions.SidebarWheel:setValue(false)
print("[RadialReach test] R1 wheel switching, sidebar latching, recentering and native UI focus passed")

-- Exercise the real wheel through the Steam Input contact adapter. Only the
-- input boundary is simulated; navigation, confirmation and release guards run.
;(function()
    local Trackpad = require "RadialReach/Trackpad"
    local Providers = require "RadialReach/Providers"
    local Center = require "RadialReach/CenterAction"
    local build, available, execute = Providers.build, Providers.available, Providers.execute
    local gather, prepare, centerExecute = Center.forOpening, Center.prepare, Center.execute
    local nativeMenu = getPlayerRadialMenu
    getPlayerRadialMenu = function()
        return { isReallyVisible = function() return F.nativeRadialVisible end }
    end
    local deck = false
    isSteamRunningOnSteamDeck = function() return deck end
    Keyboard.KEY_F8 = 66
    Keyboard.KEY_F13 = 100
    Keyboard.KEY_SCROLL = 70
    F.keys, F.axisX, F.axisY, F.rt = {}, 0, -1, false
    F.joypad.focus, F.joypad.isDoingNavigation = nil, false
    local leafCalls, centerUses = 0, 0
    local leaf = { label = "Use item", action = "trackpadTest" }
    local menu = { label = "Actions", children = { leaf } }
    local entries = { leaf, menu, { label = "Unavailable", enabled = false, action = "trackpadTest" } }
    Providers.build = function() return entries end
    Providers.available = function() return true end
    Providers.execute = function() leafCalls = leafCalls + 1 end
    Center.forOpening = function()
        return { label = "Suggested action", hint = "Y: Use", kind = "test" },
            { label = "Secondary", hint = "X: Other", kind = "test" }
    end
    Center.prepare = function() return true end
    Center.execute = function() centerUses = centerUses + 1 end
    local settings = PZAPI.ModOptions.Dict.RadialReach.dict
    settings.Trackpad:setValue(true)
    local tickCount = #Events.OnTick.handlers
    Trackpad.install()
    assert(#Events.OnTick.handlers == tickCount, "desktop must not install trackpad polling")
    deck = true
    F.keys[Keyboard.KEY_SCROLL] = true
    Trackpad.install()
    Trackpad.update()
    assert(not F.joypad.focus, "contact held during install must require lift")
    F.keys[Keyboard.KEY_SCROLL] = false
    Trackpad.update()
    F.keys[Keyboard.KEY_F8] = true
    Trackpad.update()
    assert(not F.joypad.focus, "the old F8 editor shortcut must not act as trackpad contact")
    F.keys[Keyboard.KEY_F8] = false
    F.keys[Keyboard.KEY_F13] = true
    Trackpad.update()
    assert(not F.joypad.focus, "the rejected F13 binding must not act as trackpad contact")
    F.keys[Keyboard.KEY_F13] = false
    Trackpad.update()
    local function lift()
        F.keys[Keyboard.KEY_SCROLL] = false
        for _, callback in ipairs(Events.OnKeyPressed.handlers) do callback(Keyboard.KEY_SCROLL) end
        Trackpad.update()
    end
    local function touch()
        F.keys[Keyboard.KEY_SCROLL] = true
        -- GameWindow updates keyboard events before the game-state/player
        -- update. Contact must take focus there, before an OnTick is needed.
        for _, callback in ipairs(Events.OnKeyStartPressed.handlers) do callback(Keyboard.KEY_SCROLL) end
        return RadialReach.wheels[0]
    end
    local function open()
        lift()
        local current = touch()
        assert(current.open and current.touchHeld and F.joypad.focus == current
            and current.inputMode == "controller" and not F.buttonsActive,
            "touch must open and capture the closed wheel before gameplay/OnTick")
        return current
    end
    local function direction(current, index)
        local angle = current.session.pages[#current.session.pages].angles[index].center
        F.axisX, F.axisY = math.cos(angle), math.sin(angle)
        current:update()
    end
    wheel = open()
    assert(not wheel.session.needsCenter, "absolute off-center first touch must select without recentering")
    direction(wheel, 1)
    assert(wheel.session.selected == 1)
    for _, button in ipairs({ Joypad.AButton, Joypad.YButton, Joypad.XButton, Joypad.RBumper }) do
        wheel:onJoypadDown(button)
    end
    wheel:onMouseDown(270, 100)
    wheel:onMouseDoubleClick(270, 100)
    wheel:onJoypadButtonReleased(Joypad.DPadLeft)
    assert(wheel.open and leafCalls == 0 and centerUses == 0,
        "pad click, A, Y/X, R1 and D-pad release must not confirm a touch session")
    -- Closing and R2 landing in the same update must cancel before dispatch.
    F.keys[Keyboard.KEY_SCROLL], F.rt = false, true
    wheel:update()
    Trackpad.update()
    assert(not wheel.open and leafCalls == 0 and F.buttonsActive,
        "touch release must win over simultaneous confirmation")
    F.rt = false; require("RadialReach/Input").update()
    wheel = open()
    direction(wheel, 1)
    pressR2(wheel)
    assert(leafCalls == 1 and not wheel.open and F.buttonsActive)
    Trackpad.update()
    assert(not F.joypad.focus, "dispatch while touching must not reopen")
    -- Even in a one-entry child menu, a held R2 must execute only once per pull.
    wheel = open()
    direction(wheel, 2)
    F.rt = true; wheel:update()
    assert(#wheel.session.pages == 2 and leafCalls == 1)
    wheel:update()
    assert(wheel.open and leafCalls == 1, "holding R2 across submenu entry must not dispatch")
    F.rt = false; wheel:update()
    F.rt = true; wheel:update()
    assert(leafCalls == 2 and not wheel.open and player:isBlockMovement())
    F.rt = false; require("RadialReach/Input").update()
    assert(not player:isBlockMovement(), "trigger release must restore movement after dispatch")
    wheel = open()
    direction(wheel, 2)
    pressR2(wheel)
    wheel:onJoypadDown(Joypad.BButton)
    assert(#wheel.session.pages == 1 and not wheel.session.needsCenter)
    direction(wheel, 1)
    lift()
    assert(not wheel.open and leafCalls == 2, "lift must cancel a latched menu and never equip")
    wheel = open()
    direction(wheel, 3)
    assert(not wheel.session.selected and not wheel.touchCentered)
    pressR2(wheel)
    assert(wheel.open and centerUses == 0, "disabled sectors must not fall through to the center suggestion")
    F.axisX, F.axisY = 0, 0
    wheel:update()
    wheel:prerender()
    wheel:update()
    wheel.drawnTexts = {}
    wheel:prerender()
    local hints = table.concat(wheel.drawnTexts, "|")
    assert(not hints:find("Y:", 1, true) and not hints:find("X:", 1, true)
        and hints:find("R2:", 1, true), "touch hints must advertise only R2 confirmation")
    pressR2(wheel)
    assert(centerUses == 1 and not wheel.open, "neutral R2 must freshly confirm the primary suggestion")
    -- Reopen with R2 already held; require release before any confirmation.
    F.rt = true
    wheel = open()
    direction(wheel, 1)
    assert(wheel.open and leafCalls == 2)
    F.rt = false; wheel:update()
    wheel:onJoypadDown(Joypad.BButton)
    Trackpad.update()
    assert(not F.joypad.focus, "B cancel must require a new contact")
    -- Blocked contacts cannot open later just because another UI disappears.
    lift()
    local otherUI = {}
    F.joypad.focus = otherUI
    touch()
    F.joypad.focus = nil
    Trackpad.update()
    assert(not F.joypad.focus)
    for _, gate in ipairs({ "pause", "drag", "native", "navigation", "disabled", "desktop" }) do
        lift()
        F.paused = gate == "pause"
        F.drag = gate == "drag" and { [0] = {} } or nil
        F.nativeRadialVisible = gate == "native"
        F.joypad.isDoingNavigation = gate == "navigation"
        settings.Trackpad:setValue(gate ~= "disabled")
        deck = gate ~= "desktop"
        touch()
        assert(not F.joypad.focus, gate .. " must block touch opening")
    end
    F.paused, F.drag, F.nativeRadialVisible, F.joypad.isDoingNavigation = false, nil, false, false
    settings.Trackpad:setValue(true); deck = true
    wheel = open()
    settings.Trackpad:setValue(false)
    wheel:update()
    assert(not wheel.open and F.buttonsActive, "disabling the option must release focus")
    settings.Trackpad:setValue(true)
    Trackpad.update()
    assert(not F.joypad.focus, "enabling while held must not reopen")
    wheel = open()
    for _, callback in ipairs(Events.OnGamepadDisconnect.handlers) do callback(F.joypad.id) end
    Trackpad.update()
    assert(not wheel.open and not F.joypad.focus, "disconnect must close without reopening while held")
    lift()
    Providers.build, Providers.available, Providers.execute = build, available, execute
    Center.forOpening, Center.prepare, Center.execute = gather, prepare, centerExecute
    getPlayerRadialMenu = nativeMenu
    deck = false
    print("[KnoxDeck test] Deck touch gating, R2-only dispatch, release priority, submenu holds and focus handoff passed")
end)()

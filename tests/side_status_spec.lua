local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Theme = require "RadialReach/Theme"
local rifle = F.item("Base.Rifle", "HandWeapon")
rifle.ranged, rifle.ammo, rifle.maxAmmo = true, 7, 15
rifle.chamber, rifle.chambered = true, true
rifle.condition, rifle.maxCondition = 10, 10
local player = F.player(0, { rifle })
player.primary = rifle
function player:getX() return 10 end
function player:getY() return 10 end
function player:getZ() return 0 end
function player:getForwardDirectionX() return F.forwardX end
function player:getForwardDirectionY() return F.forwardY end
function player:isAiming() return F.aiming or false end
function player:isPlayerMoving() return F.moving ~= false end
F.forwardX, F.forwardY = 1, 0
F.now = 10000
F.mouseX, F.mouseY = 400, 300
getMouseX = function() return F.mouseX end
getMouseY = function() return F.mouseY end
isSteamRunningOnSteamDeck = function() return F.steamDeck or false end
isSystemMacOS = function() return F.desktop ~= false end
isSystemWindows = function() return false end
isSystemLinux = function() return false end
JoypadState = { players = {} }
isoToScreenX = function(_, x, y) return 640 + (x - y) * 20 end
isoToScreenY = function(_, x, y) return 400 + (x + y) * 10 end
getCore = function() return { getZoom = function() return 1 end } end
isGamePaused = function() return false end
UIFont = { Small = "Small", Medium = "Medium", Large = "Large", Dialogue = "Dialogue" }
getTextManager = function()
    return { getFontHeight = function(_, font)
        if font == UIFont.Dialogue then return 20 end
        if font == UIFont.Small then return 14 end
        if font == UIFont.Large then return 28 end
        error("unexpected font")
    end }
end
RadialReach = { wheels = {} }

local Data = require "RadialReach/SideStatusData"
local SideStatus = require "RadialReach/SideStatus"
local inventoryScans = F.scans
local rows = Data.rows(player, F.now)
assert(#rows == 1 and rows[1].kind == "ammo" and rows[1].value == "8"
    and rows[1].severity == "normal",
    "equipped ranged ammo must be a short loaded count including the chamber")
function player:isUnlimitedAmmo() return self.unlimitedAmmo or false end
player.unlimitedAmmo = true
rifle.ammo, rifle.chambered = 0, false
rows = Data.rows(player, F.now)
assert(rows[1].value == "∞" and rows[1].severity == "normal" and not rows[1].critical,
    "unlimited ammo must replace even empty-ammo warnings with neutral infinity")
assert(#Data.stationaryRows(rows) == 0,
    "unlimited ammo must follow the normal idle fade")
local normalInfinityWidth
for _, layout in ipairs({ {false, -1}, {false, 1}, {true, 1} }) do
    local infinityPanel = SideStatus:new(0, layout[1])
    infinityPanel.rows, infinityPanel.side, infinityPanel.opacity = rows, layout[2], 1
    local segments = 0
    local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
    function infinityPanel:drawPolygon(_, x1, y1, x2, y2, x3, y3, x4, y4)
        segments = segments + 1
        for _, coordinate in ipairs({x1, y1, x2, y2, x3, y3, x4, y4}) do
            assert(coordinate == coordinate, "infinity geometry must stay finite")
        end
        minX, maxX = math.min(minX, x1, x2, x3, x4), math.max(maxX, x1, x2, x3, x4)
        minY, maxY = math.min(minY, y1, y2, y3, y4), math.max(maxY, y1, y2, y3, y4)
    end
    infinityPanel:prerender()
    assert(segments == 64 and not infinityPanel.texts,
        "infinity must render both loops and shadow without a missing font glyph in each layout")
    local width, height = maxX - minX, maxY - minY
    assert(width < 17 and height < 11 and width / height < 1.8,
        "infinity must stay compact with rounded rather than stretched loops")
    normalInfinityWidth = normalInfinityWidth or width
    assert(math.abs(width - normalInfinityWidth) < 0.001,
        "the large aiming font must not enlarge infinity")
end
player.unlimitedAmmo = false
rows = Data.rows(player, F.now)
assert(rows[1].value == "0" and rows[1].critical,
    "disabling unlimited ammo must immediately restore real ammo warnings")
rifle.ammo, rifle.chambered = 7, true
rifle.condition, rifle.maxCondition = 21, 100
assert(#Data.rows(player, F.now) == 1,
    "condition above 20 percent must remain hidden")
rifle.condition = 20
assert(#Data.rows(player, F.now) == 1,
    "condition at exactly 20 percent must remain hidden")
rifle.condition = 19
rows = Data.rows(player, F.now)
assert(#rows == 2 and rows[2].kind == "condition" and rows[2].value == "19"
    and rows[2].severity == "warning" and not rows[2].critical,
    "condition below 20 percent must show a whole number without a percent sign")
rifle.condition = 0
rows = Data.rows(player, F.now)
assert(#rows == 2 and rows[2].kind == "condition" and rows[2].value == "0",
    "broken equipped weapons must retain their condition warning")
rifle.condition, rifle.maxCondition = 1, 10

local radarSummary={count=4}
local function publishRadar()
    ZomBoyAPI={hasCapability=function(cap) return cap=="radar.read" end,
        getRadarSummary=function(playerNum) return playerNum==0 and radarSummary or nil end}
end
publishRadar()
rows = Data.rows(player, F.now)
assert(#rows == 3 and rows[3].kind == "radar" and rows[3].value == "4",
    "the public radar summary must be displayed without reading Zom-Boy internals")
radarSummary=nil
assert(#Data.rows(player, F.now)==2,"An unavailable/stale API summary must be omitted")
radarSummary={count=0}
assert(#Data.rows(player, F.now)==2,"Zero contacts must leave no empty radar row")
radarSummary={count=4}
ZomBoyAPI.hasCapability=function() return false end
assert(#Data.rows(player, F.now)==2,"Older APIs must omit the unsupported radar capability")
publishRadar()
for _,row in ipairs(Data.rows(F.player(1,{}),F.now)) do
    assert(row.kind~="radar","A secondary player must not inherit the primary player's radar")
end
ZomBoyAPI=nil
assert(#Data.rows(player, F.now)==2,"Zom-Boy must remain optional")

local panel = SideStatus:new(0)
for _, overlay in ipairs({panel, SideStatus:new(0, true)}) do
    assert(overlay.backmost, "both readouts must sit behind vanilla UI windows")
    for _, handler in ipairs({ "onMouseDown", "onMouseDownOutside", "onMouseUp",
        "onMouseUpOutside", "onMouseDoubleClick", "onRightMouseDown",
        "onRightMouseDownOutside", "onRightMouseUp", "onRightMouseUpOutside",
        "onMouseMove", "onMouseMoveOutside" }) do
        -- Native UIElement consumes both nil and true; only false passes through.
        assert(overlay[handler](overlay, 5, 5) == false,
            "both render-only panels must explicitly pass through " .. handler)
    end
end
assert(panel.javaObject.consume == false and panel.managed,
    "the side readout must never consume gameplay mouse input")
panel:update()
panel:prerender()
assert(panel.side == -1 and panel.texts[2].side == "right"
    and panel.texts[4].x == panel.texts[2].x
    and panel.texts[2].x + 1 == panel.texts[1].x
    and panel.texts[2].y + 1 == panel.texts[1].y and panel.x < 640,
    "the whole readout must align vertically on the left without row-by-row shear")
assert(panel.texts[2].font == "Dialogue" and panel.texts[2].alpha == 0.6,
    "normal player-side text must use the native font at 60% opacity")
assert(panel.textInset == 24,
    "normal side rows should place values five pixels beyond their icons")
assert(panel.texts[2].red == Theme.light1[1]
    and panel.texts[2].green == Theme.light1[2]
    and panel.texts[2].blue == Theme.light1[3]
    and panel.rects[4].red == Theme.light1[1]
    and panel.rects[4].green == Theme.light1[2]
    and panel.rects[4].blue == Theme.light1[3],
    "side values and icons must share the Gruvbox palette")
assert(panel.rowHeight == 23 and panel.texts[4].y - panel.texts[2].y == 23,
    "all rows must share spacing derived from the active font")
assert(panel.rects[5].y == panel.texts[2].y + 5,
    "the ammo icon must center on the visible glyphs, not the line box")
for _, rect in ipairs(panel.rects) do
    assert(rect.width <= 12, "side readout must not draw a panel background or edge")
end
local openIconWidth = panel.rects[1].width
local openTextX, openTextY = panel.texts[2].x, panel.texts[2].y
-- Viewpoint's next-view label is a read-only proxy for its active camera.
local viewpointPanel = SideStatus:new(0)
F.aiming = true
viewpointPanel:update()
assert(#viewpointPanel.rows > 0 and #viewpointPanel.aimPanel.rows > 0)
for _, nextView in ipairs({ "isometric", "third", "first", "third", "first" }) do
    Viewpoint = { View = { next = function() return nextView end } }
    viewpointPanel:update()
    if nextView == "first" then
        assert(#viewpointPanel.rows > 0 and #viewpointPanel.aimPanel.rows > 0,
            "classic isometric must restore both readouts while Viewpoint stays loaded")
    else
        assert(#viewpointPanel.rows == 0 and #viewpointPanel.aimPanel.rows == 0,
            "both perspective cameras must clear character-side and aiming readouts")
    end
end
for _, api in ipairs({ {}, { View = {} }, { View = { next = function() error("unavailable") end } },
    { View = { next = function() return "unknown" end } } }) do
    Viewpoint = api
    viewpointPanel:update()
    assert(#viewpointPanel.rows > 0,
        "missing, incompatible or unavailable optional Viewpoint APIs must preserve normal status")
end
Viewpoint, F.aiming = nil, false
F.forwardX, F.forwardY = 0, 1
panel.texts = nil
panel.rects = nil
F.now = F.now + 20
panel:update()
assert(panel.side == -1 and panel.opacity > 0 and panel.opacity < 1,
    "a side change must fade out on the old side")
panel:prerender()
assert(panel.texts[2].x == openTextX and panel.texts[2].y == openTextY
    and panel.texts[2].alpha == 0.6 * panel.opacity
    and panel.rects[1].width == openIconWidth,
    "fading must not scale or move text and icons")
F.now = F.now + 25
panel:update()
assert(panel.opacity == 0 and panel.side == 1,
    "the side must flip only at the invisible midpoint")
F.now = F.now + 20
panel:update()
assert(panel.opacity > 0 and panel.opacity < 1 and panel.side == 1,
    "the new side must fade in promptly")
F.now = F.now + 25
panel:update()
panel.texts = nil
panel.rects = nil
panel:prerender()
assert(panel.opacity == 1 and panel.side == 1 and panel.texts[2].side == "left"
    and panel.texts[4].side == "left" and panel.x > 640,
    "the 90 ms fade must complete on the right with left-aligned values")
assert(panel.texts[4].x == panel.texts[2].x,
    "all rows must retain one left-aligned column")
assert(panel.rects[5].y == panel.texts[2].y + 5,
    "icon and text must keep the same vertical center on either side")
local openValueX = panel.texts[2].x
F.forwardX, F.forwardY = -1, -1
F.now = F.now + 20
panel.texts = nil
panel:update()
panel:prerender()
assert(panel.side == 1 and panel.opacity == 1
    and panel.texts[2].x == openValueX and panel.texts[4].x == openValueX,
    "facing changes that stay on one side must not animate the text")
F.forwardX, F.forwardY = 1, 0
F.now = F.now + 20
panel:update()
assert(panel.side == 1 and panel.opacity < 1,
    "a new side change should begin fading without jumping sides")
F.forwardX, F.forwardY = 0, 1
F.now = F.now + 20
panel:update()
assert(panel.side == 1 and panel.opacity == 1,
    "reversing direction during a fade should recover without a side jump")
F.aiming = true
radarSummary={count=4};publishRadar()
F.mouseX, F.mouseY = 400, 300
panel.texts = nil
panel:update()
local aimPanel = panel.aimPanel
panel:prerender()
aimPanel:prerender()
assert(not panel.cursorMode and #panel.rows == 1 and panel.rows[1].kind == "condition"
    and panel.font == UIFont.Dialogue and panel.rowHeight == 23 and panel.x > 640,
    "ordinary indicators must retain normal character-relative placement and sizing while aiming")
assert(aimPanel.cursorMode and aimPanel.x == 480 and aimPanel.y == 300 - aimPanel.height / 2
    and #aimPanel.rows == 2 and aimPanel.rows[1].kind == "ammo"
    and aimPanel.rows[2].kind == "radar" and aimPanel.texts[2].side == "left",
    "only ammo and the zombie count must move to the cursor's right")
assert(aimPanel.texts[2].font == "Large" and aimPanel.texts[4].font == "Small"
    and aimPanel.rowHeight == 15 and aimPanel.texts[4].y - aimPanel.texts[2].y == 23
    and aimPanel.texts[2].x == 25 and aimPanel.height == 42
    and aimPanel.texts[2].alpha == 0.9 and aimPanel.texts[4].alpha == 0.9,
    "aiming must enlarge ammo above the compact zombie count")
local cursorTextX = aimPanel.texts[2].x
F.mouseX = 500
F.forwardX, F.forwardY = 1, 0
aimPanel.texts = nil
panel:update()
F.mouseX = 520
aimPanel:prerender()
assert(aimPanel.x == 600 and aimPanel.side == 1
    and aimPanel.texts[2].x == cursorTextX and aimPanel.texts[2].side == "left"
    and panel.x < 640 and panel.opacity == 1,
    "cursor counts must follow the latest mouse position while other rows follow the character")
F.mouseX = 1180
aimPanel:prerender()
assert(aimPanel.opacity == 0 and panel.opacity == 1 and #panel.rows == 1,
    "hiding counts at the right edge must leave character-side indicators visible")
F.mouseX = 400
aimPanel:prerender()
assert(aimPanel.opacity == 1 and aimPanel.x == 480,
    "cursor counts should reappear as soon as they fit on a rendered frame")
ZomBoyAPI = nil
F.steamDeck = true
panel:update()
assert(not panel.cursorMode and #aimPanel.rows == 0 and panel.x < 640 and panel.opacity == 1
    and panel.font == UIFont.Dialogue and panel.rowHeight == 23,
    "Steam Deck must retain player-relative placement while aiming")
F.forwardX, F.forwardY = 0, 1
panel:update()
assert(panel.side == 1 and panel.opacity == 1,
    "aiming on Deck must not fade out during a facing-side change")
F.moving = false
F.now = F.now + 24000
panel:update()
assert(panel.idleOpacity == 1 and #panel.rows >= 2 and panel.opacity == 1,
    "stationary Deck aiming must keep ordinary rows visible past the idle delay")
F.moving = true
F.forwardX, F.forwardY = 1, 0
F.steamDeck = false
JoypadState.players[1] = {}
panel:update()
assert(not panel.cursorMode and panel.x < 640 and panel.opacity == 1,
    "controller play must retain player-relative placement while aiming")
JoypadState.players[1] = nil
F.desktop = false
panel:update()
assert(not panel.cursorMode,
    "non-desktop platforms must not use cursor placement")
F.desktop = true
F.aiming = false
panel:update()
assert(not panel.cursorMode and panel.font == UIFont.Dialogue
    and panel.rowHeight == 23,
    "leaving aim mode must restore the original font and spacing")
RadialReach.wheels[0] = { open = true }
panel:update()
assert(#panel.rows == 0 and #aimPanel.rows == 0,
    "both readouts must disappear while the radial is open")
RadialReach.wheels[0] = nil
local options = PZAPI.ModOptions.Dict.RadialReach.dict
options.SideStatus:setValue(false)
panel:update()
assert(#panel.rows == 0, "the native Mod Option must disable the experimental readout")
options.SideStatus:setValue(true)
player.primary = nil
panel:update()
assert(#panel.rows == 0, "no equipped weapon or radar data means no visible panel")

local function valueFor(data, kind)
    for _, row in ipairs(data) do
        if row.kind == kind then return row.value end
    end
    return nil
end

player.primary = rifle
rifle.jammed, rifle.fireMode = true, "Auto"
function rifle:isJammed() return self.jammed end
function rifle:isSelectFire() return true end
function rifle:getFireMode() return self.fireMode end
rows = Data.rows(player, F.now)
assert(valueFor(rows, "jam") == "JAM" and valueFor(rows, "fireMode") == "AUTO",
    "native jam and select-fire states should produce short conditional values")
rifle.fireMode = "Unknown custom mode"
assert(not valueFor(Data.rows(player, F.now), "fireMode"),
    "unknown or long fire modes must not spill into the compact panel")
rifle.jammed, rifle.fireMode = false, "Single"

local torch = F.item("Base.Torch", "DrainableComboItem", "Tool")
torch.charge, torch.active = 0.42, true
function torch:canEmitLight() return true end
function torch:isActivated() return self.active end
function torch:getCurrentUsesFloat() return self.charge end
player.secondary = torch
rows = Data.rows(player, F.now)
assert(valueFor(rows, "light") == "42", "active equipped light charge should be read directly")
torch.active = false
assert(not valueFor(Data.rows(player, F.now), "light"),
    "an inactive light should not create an empty row")
torch.active = true
player.primary = nil
assert(valueFor(Data.rows(player, F.now), "light") == "42",
    "a secondary-hand light must work when the primary hand is empty")

CharacterStat = { ENDURANCE = "ENDURANCE", HUNGER = "HUNGER", THIRST = "THIRST" }
player.bodyHealth, player.bleeding = 64, 2
function player:getBodyDamage()
    return { getOverallBodyHealth = function() return self.bodyHealth end,
        getNumPartsBleeding = function() return self.bleeding end }
end
player.stats = { ENDURANCE = 0.22, HUNGER = 0.61, THIRST = 0.73 }
function player:getStats()
    return { get = function(_, stat) return self.stats[stat] end }
end
rows = Data.rows(player, F.now)
assert(valueFor(rows, "health") == "64" and valueFor(rows, "bleeding") == "2"
    and valueFor(rows, "endurance") == "22" and valueFor(rows, "hunger") == "61"
    and valueFor(rows, "thirst") == "73", "conditional character needs must be short native readings")
function player:isGodMod() return self.godMode or false end
function player:isUnlimitedEndurance() return self.unlimitedEndurance or false end
player.godMode, player.unlimitedEndurance = true, true
rows = Data.rows(player, F.now)
assert(not valueFor(rows, "health") and not valueFor(rows, "bleeding")
    and not valueFor(rows, "endurance") and valueFor(rows, "hunger") == "61"
    and valueFor(rows, "thirst") == "73" and valueFor(rows, "light") == "42",
    "native cheats must suppress only their corresponding warnings")
player.godMode, player.unlimitedEndurance = false, false
rows = Data.rows(player, F.now)
assert(valueFor(rows, "health") == "64" and valueFor(rows, "bleeding") == "2"
    and valueFor(rows, "endurance") == "22",
    "disabling cheats must immediately restore actual warnings")
player.bodyHealth, player.bleeding = 100, 0
player.stats = { ENDURANCE = 1, HUNGER = 0, THIRST = 0 }
assert(#Data.rows(player, F.now) == 1,
    "healthy character with only an active light should have no warning rows")

options.SideLight:setValue(false)
panel:update()
assert(#panel.rows == 0, "per-indicator Mod Options must apply during play")
options.SideLight:setValue(true)
panel:update()
assert(valueFor(panel.rows, "light") == "42", "re-enabling the light row should restore it")

player.secondary = nil
CharacterStat.FATIGUE = "FATIGUE"
MoodleType.TIRED = "TIRED"
player.stats.FATIGUE = 0.75
player.tiredLevel = 2
function player:getMoodles()
    return { getMoodleLevel = function() return self.tiredLevel end }
end
assert(not valueFor(Data.rows(player, F.now), "sleep")
    and #Data.rows(player, F.now) == 0,
    "sleep hint must stay hidden below the two highest tiredness levels")
player.tiredLevel = 3
rows = Data.rows(player, F.now)
assert(#rows == 1 and valueFor(rows, "sleep") == "SLEEP",
    "the two highest tiredness levels should show a simple sleep hint")
F.forwardX, F.forwardY = 1, 0
panel.fade = nil
panel.rects = {}
panel.texts = {}
panel:update()
panel:prerender()
assert(panel.texts[2].value == "SLEEP" and panel.texts[2].side == "right"
    and panel.texts[2].x == 112 - panel.textInset,
    "facing right should right-align the sleep hint like other status labels")
F.forwardX, F.forwardY = 0, 1
panel.rects = {}
panel.texts = {}
F.now = F.now + 90
panel:update()
panel:prerender()
assert(panel.texts[2].value == "SLEEP" and panel.texts[2].side == "left"
    and panel.texts[2].x == panel.textInset,
    "facing left should left-align the sleep hint like other status labels")
for _, rect in ipairs(panel.rects) do
    assert(rect.width <= 12, "the sleep hint should draw only its small icon, without a bar")
end
player.tiredLevel, player.stats.FATIGUE = 4, 1
rows = Data.rows(player, F.now)
assert(valueFor(rows, "sleep") == "SLEEP", "maximum fatigue should keep the same simple sleep hint")
options.SideSleep:setValue(false)
panel:update()
assert(#panel.rows == 0, "the sleep row must have its own live Mod Option")
options.SideSleep:setValue(true)

-- Aiming stays visible even when the character stops moving.
F.moving = false
F.aiming = true
player.primary = rifle
rifle.ammo, rifle.chambered = 7, true
rifle.condition = 1
panel:update()
assert(valueFor(panel.rows, "condition") == "10" and not panel.cursorMode
    and #panel.aimPanel.rows == 1 and panel.aimPanel.rows[1].kind == "ammo"
    and panel.idleOpacity == 1,
    "aiming must keep ordinary status visible beside the character")
F.now = F.now + 23000
panel.texts = nil
panel:update()
panel:prerender()
local aimingConditionAlpha
for _, drawn in ipairs(panel.texts) do
    if drawn.value == "10" and drawn.red == Theme.orange[1] then
        aimingConditionAlpha = drawn.alpha
    end
end
assert(panel.idleOpacity == 1 and valueFor(panel.rows, "condition") == "10",
    "ordinary rows must never enter the stationary fade while aiming")
assert(math.abs(aimingConditionAlpha - 0.9) < 0.001,
    "aiming text must retain 90% opacity after prolonged stillness")

-- Stationary timed actions and resting still use the normal delay outside aim.
F.aiming = false
local idleStart = F.now
panel:update()
assert(panel.idleOpacity == 1 and valueFor(panel.rows, "condition") == "10",
    "leaving aim must start a fresh idle delay")
F.now = idleStart + 19999
panel:update()
assert(panel.idleOpacity == 1 and valueFor(panel.rows, "condition") == "10",
    "the default idle delay must last a full 20 seconds")
F.now = idleStart + 21500
panel:update()
panel.texts = nil
panel:prerender()
local conditionAlpha
for _, drawn in ipairs(panel.texts) do
    if drawn.value == "10" and drawn.red == Theme.orange[1] then
        conditionAlpha = drawn.alpha
    end
end
assert(math.abs(panel.idleOpacity - 0.5) < 0.001
    and math.abs(conditionAlpha - 0.3) < 0.001,
    "ordinary rows must fade over three seconds after the delay")
rifle.ammo, rifle.chambered = 1, false
panel:update()
panel.texts = nil
panel:prerender()
local criticalAlpha
for _, drawn in ipairs(panel.texts) do
    if drawn.value == "1" and drawn.red == Theme.orange[1] then
        criticalAlpha = drawn.alpha
    end
end
assert(math.abs(criticalAlpha - 0.6) < 0.001,
    "critical ammo must remain fully readable while ordinary rows fade")
rifle.ammo, rifle.chambered = 7, true
F.now = idleStart + 23000
panel:update()
assert(#panel.rows == 0 and not panel.cursorMode,
    "stationary actions must hide ordinary rows after the full delay and fade")
rifle.ammo, rifle.chambered = 1, false
panel:update()
assert(#panel.rows == 1 and valueFor(panel.rows, "ammo") == "1",
    "extremely low ammo must remain visible while stationary")
rifle.ammo = 3
panel:update()
assert(#panel.rows == 0, "ammo above fifteen percent must not count as critical")
rifle.jammed = true
panel:update()
assert(#panel.rows == 1 and valueFor(panel.rows, "jam") == "JAM",
    "a jammed equipped weapon must remain visible while stationary")
rifle.jammed = false
player.bodyHealth, player.bleeding = 30, 0
panel:update()
assert(#panel.rows == 1 and valueFor(panel.rows, "health") == "30",
    "very low health must remain visible while stationary")
player.bodyHealth, player.bleeding = 70, 2
panel:update()
assert(#panel.rows == 1 and valueFor(panel.rows, "bleeding") == "2",
    "multiple bleeding parts must remain visible while stationary")
player.bleeding, player.neckBleeding = 1, true
function player:getBodyDamage()
    return { getOverallBodyHealth = function() return self.bodyHealth end,
        getNumPartsBleeding = function() return self.bleeding end,
        isNeckBleeding = function() return self.neckBleeding end }
end
panel:update()
assert(#panel.rows == 1 and valueFor(panel.rows, "bleeding") == "1",
    "a single neck bleed must also remain visible while stationary")
player.neckBleeding = false
player.bodyHealth, player.bleeding = 100, 0

local part = { injury = nil }
function part:bitten() return self.injury == "bite" end
function part:haveBullet() return self.injury == "bullet" end
function part:isDeepWounded() return self.injury == "deep" end
function part:getFractureTime() return self.injury == "fracture" and 10 or 0 end
function player:getBodyDamage()
    return { getOverallBodyHealth = function() return self.bodyHealth end,
        getNumPartsBleeding = function() return self.bleeding end,
        isNeckBleeding = function() return self.neckBleeding end,
        getBodyParts = function() return F.list({ part }) end }
end
for injury, expected in pairs({ bite = "BITE", bullet = "BULLET",
    deep = "DEEP", fracture = "FRACTURE" }) do
    part.injury = injury
    panel:update()
    assert(valueFor(panel.rows, "wound") == expected,
        "serious native body-part injuries must remain visible while stationary")
end
player.godMode = true
panel:update()
assert(not valueFor(panel.rows, "wound"), "God Mode must suppress serious wound warnings")
player.godMode = false
panel:update()
assert(valueFor(panel.rows, "wound"), "leaving God Mode must restore existing wound warnings")
options.SideWound:setValue(false)
panel:update()
assert(#panel.rows == 0, "the serious wound row must honor its live Mod Option")
options.SideWound:setValue(true)
part.injury = nil

local zombie = { kind = "IsoZombie", target = player }
function zombie:getTarget() return self.target end
function player:getLastTargettedBy() return self.lastTargetedBy end
local spottedReads=0
function player:getSpottedList() spottedReads=spottedReads+1;return F.list(self.spotted or {}) end
player.lastTargetedBy = zombie
panel:update()
assert(valueFor(panel.rows, "threat") == "TARGET",
    "a zombie currently targeting the stationary player must show a warning")
zombie.target = nil
panel:update()
assert(#panel.rows == 0, "a stale last-targeted reference must not show a warning")
zombie.target = player
player.lastTargetedBy = nil
player.spotted = { zombie }
F.now=F.now+100
panel:update()
assert(valueFor(panel.rows, "threat") == "TARGET",
    "a targeting zombie in the native spotted list must show a warning")
local beforeSpotted=spottedReads
for n=1,60 do panel:update() end
assert(spottedReads==beforeSpotted,"Unchanged frames must reuse the bounded threat check")
options.SideThreat:setValue(false)
panel:update()
assert(#panel.rows == 0, "the targeting warning must honor its live Mod Option")
options.SideThreat:setValue(true)
player.spotted = {}
F.now=F.now+100
F.moving = true
panel:update()
assert(valueFor(panel.rows, "condition") == "10"
    and #panel.rows >= 3,
    "moving must restore ordinary condition, ammo and fatigue rows")
options.SideStatusQuickHide:setValue(true)
F.moving = false
local quickStart = F.now
panel:update()
F.now = quickStart + 5000
panel:update()
assert(panel.idleOpacity == 1 and valueFor(panel.rows, "condition") == "10",
    "the short-delay Mod Option must hold ordinary rows for five seconds")
F.now = quickStart + 6500
panel:update()
assert(math.abs(panel.idleOpacity - 0.5) < 0.001,
    "the short delay must retain the same three-second fade")
F.now = quickStart + 8000
panel:update()
assert(#panel.rows == 0, "ordinary rows must hide after the short delay and fade")
F.moving = true
panel:update()
assert(valueFor(panel.rows, "condition") == "10",
    "moving must restore faded ordinary rows immediately")
options.SideStatusQuickHide:setValue(false)
F.moving = false
local restoredStart = F.now
panel:update()
F.now = restoredStart + 8000
panel:update()
assert(panel.idleOpacity == 1 and valueFor(panel.rows, "condition") == "10",
    "switching the live Mod Option off must restore the 20-second delay")
assert(F.scans == inventoryScans, "side status must not index or scan inventory")

local balancedTextAlpha
for index, expected in ipairs({ 0.45, 0.60, 0.95 }) do
    options.Appearance:setValue(index)
    panel.texts = {}
    panel:prerender()
    local found
    for _, text in ipairs(panel.texts) do
        if text.red == Theme.light1[1] and text.green == Theme.light1[2]
            and text.blue == Theme.light1[3] then
            found = text.alpha
            break
        end
    end
    assert(found and math.abs(found - expected * panel.opacity) < 0.001,
        "visual presets must change side text opacity live")
    if index == 2 then balancedTextAlpha = found end
end
options.Appearance:setValue(2)
assert(balancedTextAlpha)
-- Severity is independent of persistence: low resources stay amber, danger red.
rifle.ammo, rifle.chambered = 3, false
rows = Data.rows(player, F.now)
assert(rows[1].severity == "warning" and not rows[1].critical)
rifle.ammo = 0
rows = Data.rows(player, F.now)
assert(rows[1].severity == "critical" and rows[1].critical)
for _, side in ipairs({ 1, -1 }) do
    panel.cursorMode, panel.side, panel.opacity, panel.idleOpacity = false, side, 1, 1
    panel.rows = {
        { kind = "ammo", value = "ordinary", severity = "normal" },
        { kind = "condition", value = "low", severity = "warning" },
        { kind = "jam", value = "danger", severity = "critical", critical = true },
    }
    panel.texts = {}
    panel:prerender()
    local colors = { ordinary = Theme.light1, low = Theme.orange, danger = Theme.red }
    for index, text in ipairs(panel.texts) do
        if index % 2 == 0 then
            local color = colors[text.value]
            assert(text.red == color[1] and text.green == color[2] and text.blue == color[3],
                "status text must use the same severity colors on both sides of the player")
        end
    end
end
print("[RadialReach test] fading side status, desktop aim cursor and live options passed")

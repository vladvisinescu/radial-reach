local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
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
F.forwardX, F.forwardY = 1, 0
F.now = 10000
isoToScreenX = function(_, x, y) return 640 + (x - y) * 20 end
isoToScreenY = function(_, x, y) return 400 + (x + y) * 10 end
getCore = function() return { getZoom = function() return 1 end } end
isGamePaused = function() return false end
UIFont = { Small = "Small", Medium = "Medium", Dialogue = "Dialogue" }
getTextManager = function()
    return { getFontHeight = function(_, font)
        assert(font == UIFont.Dialogue)
        return 20
    end, MeasureStringX = function(_, font, value)
        assert(font == UIFont.Dialogue)
        return #value * 10
    end }
end
RadialReach = { wheels = {} }

local Data = require "RadialReach/SideStatusData"
local SideStatus = require "RadialReach/SideStatus"
local inventoryScans = F.scans
local rows = Data.rows(player, F.now)
assert(#rows == 1 and rows[1].kind == "ammo" and rows[1].value == "8",
    "equipped ranged ammo must be a short loaded count including the chamber")
rifle.condition = 9
assert(#Data.rows(player, F.now) == 1,
    "condition at exactly 90 must remain hidden")
rifle.condition = 8
rows = Data.rows(player, F.now)
assert(#rows == 2 and rows[2].kind == "condition" and rows[2].value == "80",
    "low weapon condition must show a whole number without a percent sign")

ZomBoyUI = { modules = { RADAR = true }, moduleTiers = { RADAR = 2 },
    nearbyZombieCount = 4, lastNearbyZombieScanMs = 9000 }
rows = Data.rows(player, F.now)
assert(#rows == 3 and rows[3].kind == "radar" and rows[3].value == "4",
    "an active recent Zom-Boy radar count must be displayed without rescanning")
ZomBoyUI.lastNearbyZombieScanMs = 6000
assert(#Data.rows(player, F.now) == 2, "stale radar data must be omitted")
ZomBoyUI.lastNearbyZombieScanMs = 9000
ZomBoyUI.nearbyZombieCount = 0
assert(#Data.rows(player, F.now) == 2, "zero contacts must leave no empty radar row")
ZomBoyUI.nearbyZombieCount = 4
ZomBoyUI.modules.RADAR = false
assert(#Data.rows(player, F.now) == 2, "a disabled Zom-Boy radar must be ignored")
ZomBoyUI = nil
assert(#Data.rows(player, F.now) == 2, "Zom-Boy must remain optional")

local panel = SideStatus:new(0)
assert(panel.javaObject.consume == false and panel.managed,
    "the side readout must never consume gameplay mouse input")
panel:update()
panel:prerender()
assert(panel.side == -1 and panel.texts[2].side == "right"
    and math.abs(panel.texts[4].x + 20 * panel.opening
        - panel.texts[2].x - 10 * panel.opening) < 0.001
    and panel.texts[2].x + 1 == panel.texts[1].x
    and panel.texts[2].y + 1 == panel.texts[1].y and panel.x < 640,
    "the whole readout must align vertically on the left without row-by-row shear")
assert(panel.texts[2].font == "Dialogue",
    "slightly smaller native text must remain legible at 1280x800")
assert(panel.rowHeight == 23 and panel.texts[4].y - panel.texts[2].y == 23,
    "all rows must share spacing derived from the active font")
assert(math.abs(panel.rects[5].y - panel.texts[2].y - 5) < 2,
    "the ammo icon must center on the visible glyphs, not the line box")
for _, rect in ipairs(panel.rects) do
    assert(rect.width <= 12, "side readout must not draw a panel background or edge")
end
local openIconWidth = panel.rects[1].width
local openHingeX = panel.x + panel.width
F.forwardX, F.forwardY = 0, 1
panel.texts = nil
panel.rects = nil
F.now = F.now + 40
panel:update()
assert(panel.opening < 0.5 and panel.opacity > 0 and panel.side == -1,
    "a turn must swing the whole readout toward an edge-on position")
panel:prerender()
assert(panel.texts and panel.texts[2].zoom == panel.opening
    and panel.texts[2].alpha > 0 and #panel.rows == 2,
    "turning text must visibly shrink while remaining readable near the hinge")
assert(panel.rects[1].width < openIconWidth
    and panel.x + panel.width > openHingeX,
    "icons must narrow and the hinge must move toward the character during the turn")
for _ = 1, 7 do F.now = F.now + 80; panel:update() end
panel.texts = nil
panel.rects = nil
panel:prerender()
assert(panel.side == 1 and panel.texts[2].side == "left"
    and panel.texts[4].side == "left" and panel.x > 640,
    "the door turn must complete on the right with left-aligned values")
assert(panel.texts[4].x == panel.texts[2].x,
    "the animation must move all rows as one plane")
assert(math.abs(panel.rects[5].y - panel.texts[2].y - 5) < 2,
    "icon and text must keep the same vertical center on either side")
local openValueX = panel.texts[2].x
F.forwardX, F.forwardY = -1, -1
F.now = F.now + 80
panel.texts = nil
panel:update()
panel:prerender()
assert(panel.side == 1 and panel.texts[2].x < openValueX
    and panel.texts[4].x == panel.texts[2].x,
    "turning on the same side must swing the whole column toward the hinge")
assert(panel.texts[2].zoom < 1 and panel.texts[2].zoom == panel.opening,
    "the native text itself must scale with the flag turn")
RadialReach.wheels[0] = { open = true }
panel:update()
assert(#panel.rows == 0, "the side readout must disappear while the radial is open")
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
    "sleep bar must stay hidden below the two highest tiredness levels")
player.tiredLevel = 3
rows = Data.rows(player, F.now)
assert(#rows == 1 and rows[1].kind == "sleep" and rows[1].fill == 0.75
    and rows[1].value == nil, "sleep need should use native fatigue without a percentage")
F.forwardX, F.forwardY = 1, 0
panel.swing = nil
panel.rects = {}
panel:update()
panel:prerender()
local shadow, fill = panel.rects[#panel.rects - 1], panel.rects[#panel.rects]
local span = math.floor(64 * panel.opening + 0.5)
assert(fill.width == math.floor(span * 0.75 + 0.5)
    and fill.x + fill.width == 112 - math.floor(29 * panel.opening + 0.5)
    and shadow.x == fill.x + 1,
    "facing right should fill the sleep bar toward the right-aligned edge")
F.forwardX, F.forwardY = 0, 1
panel.rects = {}
for _ = 1, 8 do F.now = F.now + 80; panel:update() end
panel:prerender()
fill = panel.rects[#panel.rects]
span = math.floor(64 * panel.opening + 0.5)
assert(fill.width == math.floor(span * 0.75 + 0.5)
    and fill.x == math.floor(29 * panel.opening + 0.5),
    "facing left should fill the sleep bar from the left-aligned edge")
for _, rect in ipairs(panel.rects) do
    assert(rect.width < 64, "the sleep bar must not draw a filled background track")
end
player.tiredLevel, player.stats.FATIGUE = 4, 1
rows = Data.rows(player, F.now)
assert(rows[1].fill == 1, "the highest tiredness should fill the bar completely")
options.SideSleep:setValue(false)
panel:update()
assert(#panel.rows == 0, "the sleep row must have its own live Mod Option")
options.SideSleep:setValue(true)
assert(F.scans == inventoryScans, "side status must not index or scan inventory")

print("[RadialReach test] hinged side status, native indicators and live options passed")

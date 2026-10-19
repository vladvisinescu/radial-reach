local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
UIFont = { Small = "Small", Large = "Large" }
getTexture = function(path) return { path = path } end
getTextManager = function() return {
    getFontHeight = function(_, font) return font == "Large" and 28 or 14 end,
    MeasureStringX = function(_, font, value) return #value * (font == "Large" and 14 or 7) end,
} end
local Data = require "RadialReach/WeaponHUDData"
local HUD = require "RadialReach/WeaponHUD"
local Inventory = require "RadialReach/Inventory"
local gun = F.item("Base.Pistol", "HandWeapon")
gun.ranged, gun.ammo, gun.maxAmmo, gun.chamber, gun.chambered = true, 7, 15, true, true
function gun:isJammed() return self.jammed end
function gun:getFireMode() return self.mode or "Single" end
function gun:getTex() return { path = "pistol" } end
local light = F.item("Base.Torch", "InventoryItem", "Light")
function light:getTex() return { path = "torch" } end
local player = F.player(0, {gun, light})
function player:isUnlimitedAmmo() return self.unlimited end
player.primary, player.secondary = gun, gun
local state = Data.snapshot(player)
assert(state.loaded == 8 and state.capacity == 16 and not state.offhand,
    "ammo must include a chambered round and a two-handed item must appear once")
for internal, label in pairs({RealSingle = "Single", Single = "Single", Auto = "Auto",
    RealFullAuto = "Auto", Burst = "Burst", Safe = "Safe"}) do
    gun.mode = internal
    assert(Data.snapshot(player).mode == label, "fire modes must use readable display names")
end
gun.mode = "UnknownInternalMode"
assert(Data.snapshot(player).mode == nil, "unknown internal fire-mode tokens must not leak into the HUD")
gun.mode = "RealSingle"
local scans = F.scans
for _ = 1, 10 do Data.snapshot(player) end
assert(F.scans == scans and not Inventory.states[0],
    "the weapon HUD must never scan inventory or build an inventory cache")
gun.ammo, gun.chambered, gun.jammed = 0, false, true
assert(Data.snapshot(player).loaded == 0 and Data.snapshot(player).jammed)
player.unlimited = true
assert(Data.snapshot(player).unlimited)
player.unlimited, gun.jammed = false, false
player.secondary = light
assert(Data.snapshot(player).offhand == light)

HUD.ensure(0)
local panel = HUD.panels[0]
assert(panel and panel.backmost and panel.javaObject.consume == false)
local draws = {}
function panel:drawTextureScaledAspect(texture, x, y, w, h)
    assert(x >= 0 and y >= 0 and x + w <= self.width and y + h <= self.height)
    if texture.path ~= "media/textures/RadialReach/HeldItemCircle.png" then
        draws[#draws + 1] = {y = y, height = h}
    end
end
function panel:drawRect(x, y, w, h)
    assert(x >= 0 and y >= 0 and x + w <= self.width and y + h <= self.height)
    if h > 2 and y < 60 and y + h > 12 then
        assert(x >= 60, "the text backing must never extend behind the weapon icon")
    end
end
local textDraws = {}
function panel:drawText(value, x, y, _, _, _, alpha, font)
    assert(x >= 0 and y >= 0 and x + getTextManager():MeasureStringX(font, value) <= self.width
        and y + getTextManager():getFontHeight(font) <= self.height,
        "all weapon, ammo and offhand text must fit the card")
    self.values = self.values or {}
    self.values[#self.values + 1] = value
    textDraws[value] = {x = x, y = y, alpha = alpha, font = font}
end
panel:update()
panel:prerender()
assert(panel.x == 22 and panel.y + panel.height == 778 and #draws == 2,
    "the card must sit discreetly inside the bottom-left of a 1280x800 viewport")
assert(draws[1].height == 48 and draws[2].height == 32,
    "the secondary icon must be larger than the old 18px glyph while remaining smaller than the primary")
assert(draws[2].y - (draws[1].y + draws[1].height) <= 6 and panel.height == 94,
    "the normal weapon rows must form a compact stack without the old empty status-row gap")
assert(textDraws[light.name].x == textDraws[gun.name].x
    and textDraws[light.name].y + panel.smallHeight / 2 == draws[2].y + draws[2].height / 2,
    "both labels must share a text column and the secondary label must center on its larger icon")
assert(textDraws.Single.y == textDraws[gun.name].y
    and textDraws.Single.x > textDraws[gun.name].x and textDraws.Single.alpha < textDraws[gun.name].alpha
    and not textDraws.REALSINGLE and not textDraws["LOADED / CAPACITY"],
    "Single must appear as faded text beside the weapon name without an extra mode row")
assert(textDraws["100%"].y == textDraws[gun.name].y
    and textDraws["100%"].x > textDraws.Single.x
    and textDraws["100%"].alpha < textDraws[gun.name].alpha,
    "condition must be a muted number beside the name and fire mode")
gun.condition = 3
panel:update(); panel:prerender()
assert(panel.state.condition == 0.3 and textDraws["30%"], "held-item wear must update immediately")
gun.condition = 0
panel:update(); panel:prerender()
assert(textDraws["0%"], "broken items must show zero condition")
gun.maxCondition = 0
textDraws = {}
panel:update(); panel:prerender()
assert(panel.state.condition == nil and not textDraws["0%"],
    "items with no meaningful condition maximum must omit the percentage")
gun.condition, gun.maxCondition = 10, 10
JoypadState = {players = {[1] = {id = 2}}}
F.prompts[0].getTopOf = function() return 688 end
panel:update()
assert(panel.y + panel.height == 672 and panel.y + panel.height <= F.prompts[0]:getTopOf() - 12,
    "controller weapon HUD must clear all three native button-hint rows")
F.prompts[0].getTopOf = function() return 640 end
panel:update()
assert(panel.y + panel.height == 628,
    "the card must respect a higher native prompt boundary")
F.prompts[0].getTopOf = nil
panel:update()
assert(panel.y + panel.height == 672,
    "controller prompt space must remain reserved before native prompt geometry is available")
JoypadState.players[1] = nil
panel:update()
assert(panel.y + panel.height == 778,
    "returning to mouse play must restore the lower desktop placement")
gun.name = "Équipement très long — Arme modifiée pour les survivants"
panel:update(); panel:prerender()
assert(textDraws["100%"].x > textDraws.Single.x + getTextManager():MeasureStringX(UIFont.Small, "Single"),
    "long translated names must leave room for condition and fire mode")
gun.jammed = true
panel:update(); panel:prerender()
local jamVisible = false
for _, value in ipairs(panel.values) do if value == "JAMMED" then jamVisible = true end end
assert(jamVisible, "a jammed weapon must show an explicit status on the card")
player.unlimited = true
local infinityTop, infinityBottom = math.huge, -math.huge
function panel:drawPolygon(_, ...)
    local values = {...}
    if values[12] == self.opacity then
        for index = 2, 8, 2 do
            infinityTop = math.min(infinityTop, values[index])
            infinityBottom = math.max(infinityBottom, values[index])
        end
    end
end
panel:update(); panel:prerender()
assert(math.abs((infinityTop + infinityBottom) / 2
    - (textDraws["/ 16"].y + panel.smallHeight / 2)) < 0.01,
    "the infinity symbol must be vertically centered on its adjacent capacity number")
player.unlimited = nil
player.primary, player.secondary = nil, light
assert(Data.snapshot(player).item == light and not Data.snapshot(player).offhand,
    "an item held only in the secondary hand must still appear")
panel:update(); panel:prerender()
assert(panel.height == 56 and textDraws[light.name].y + panel.smallHeight / 2 == 28,
    "a non-firearm must use a compact single row with its name centered on the primary icon")
assert(textDraws["100%"].y == textDraws[light.name].y,
    "melee weapons and other held items must keep condition on the compact name row")
player.primary, player.secondary = nil, nil
textDraws = {}
panel:update(); panel:prerender()
assert(panel.state.name == "Unarmed" and not panel.state.loaded and not textDraws["100%"])
for _, method in ipairs({ "onMouseDown", "onMouseUp", "onMouseDownOutside", "onMouseMove",
    "onMouseMoveOutside", "onRightMouseUp", "onMouseDoubleClick" }) do
    assert(panel[method](panel) == false, "the passive HUD must pass gameplay input through")
end
local settings = PZAPI.ModOptions.Dict.RadialReach.dict
settings.WeaponHUD:setValue(false)
panel:update()
assert(not panel.state and not HUD.active(0))
settings.WeaponHUD:setValue(true)
player.dead = true
panel:update()
assert(not panel.state)
player.dead = false
F.paused = true
panel:update()
assert(not panel.state)
F.paused = nil
RadialReach = { wheels = {[0] = {open = true}} }
panel:update()
assert(panel.opacity == 0.3, "the weapon readout must recede while a wheel is open")
RadialReach.wheels[0].open = false
local second = F.player(1, {})
getPlayerScreenLeft = function(index) return index == 1 and 1280 or 0 end
getPlayerScreenTop = function(index) return index == 1 and 400 or 0 end
JoypadState.players[2] = {id = 3}
HUD.ensure(1)
HUD.panels[1]:update()
assert(HUD.panels[1].x == 1302 and HUD.panels[1].playerNum == 1
    and HUD.panels[1].y + HUD.panels[1].height == 1072,
    "each split-screen player must receive their own viewport-relative readout")
player.primary=gun;player.secondary=light
panel:update()
local reused=panel.state
local beforeManager=getTextManager
local measurements=0
getTextManager=function()
    local manager=beforeManager()
    local native=manager.MeasureStringX
    manager.MeasureStringX=function(self,font,value) measurements=measurements+1;return native(self,font,value) end
    return manager
end
panel:fitLabel("test","A long translated weapon name",60)
local measured=measurements
for n=1,300 do
    panel:fitLabel("test","A long translated weapon name",60)
    panel:update();assert(panel.state==reused)
end
assert(measurements==measured,"Unchanged fitted labels must not be remeasured")
panel:fitLabel("test","Different weapon",60);assert(measurements>measured)
gun.ammo=2;panel:update();assert(panel.state.loaded==2)
player.primary=nil;player.secondary=nil;panel:update()
assert(panel.state==reused and not panel.state.loaded and not panel.state.mode,"Reusing snapshots must clear old weapon fields")
print("[RadialReach test] weapon HUD ammo, hand changes, viewport, text bounds and input pass-through passed")

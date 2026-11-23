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
local light = F.item("Base.Torch", "DrainableComboItem", "Light")
function light:getTex() return { path = "torch" } end
function light:canBeActivated() return true end
function light:getLightStrength() return 2 end
function light:canEmitLight() return true end
function light:getCurrentUsesFloat() return self.charge end
function light:isActivated() return self.activated or false end
function light:setActivated(value) self.activated = value end
function light:playActivateDeactivateSound() self.sounds = (self.sounds or 0) + 1 end
light.charge = 0.63
local synced = 0
syncItemActivated = function(who, item)
    assert(who == getSpecificPlayer(0) and item == light)
    synced = synced + 1
end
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
local draws, backgrounds = {}, {}
function panel:drawTextureScaledAspect(texture, x, y, w, h, alpha)
    assert(x >= 0 and y >= 0 and x + w <= self.width and y + h <= self.height)
    if texture.path:find("Circle.png", 1, true) then
        backgrounds[#backgrounds + 1] = {path = texture.path, alpha = alpha}
    else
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
assert(draws[1].height == 34 and draws[2].height == 22,
    "both icons must fit the same circle-relative safe square, with a smaller offhand icon")
assert(panel.height == 98,
    "the safe icon inset must preserve the compact row layout")
assert(textDraws["00"].y == textDraws[" / 16"].y
    and textDraws["00"].font == textDraws[gun.name].font
    and textDraws["00"].font == textDraws[" / 16"].font
    and textDraws[" / 16"].x == textDraws["00"].x + getTextManager():MeasureStringX(UIFont.Small, "00"),
    "ammo must match the name font and use native slash spacing on one baseline")
assert(textDraws[gun.name].y + textDraws["00"].y + panel.smallHeight == panel.mainHeight
    and textDraws["00"].y == textDraws[gun.name].y + panel.smallHeight + 2,
    "the firearm text block must center beside the icon with a compact two-pixel line gap")
assert(textDraws[light.name].x == textDraws[gun.name].x
    and textDraws[light.name].y + panel.smallHeight / 2 == draws[2].y + draws[2].height / 2,
    "both labels must share a text column and the secondary label must center on its larger icon")
assert(textDraws.Single.y == textDraws["00"].y
    and textDraws.Single.x == textDraws[" / 16"].x + getTextManager():MeasureStringX(UIFont.Small, " / 16") + 8
    and textDraws.Single.alpha < textDraws[gun.name].alpha
    and not textDraws.REALSINGLE and not textDraws["LOADED / CAPACITY"],
    "Single must share the ammo row with the same eight-pixel metadata gap as condition")
assert(textDraws["100%"].y == textDraws[gun.name].y
    and textDraws["100%"].x == textDraws[gun.name].x + getTextManager():MeasureStringX(UIFont.Small, gun.name) + 8
    and textDraws["100%"].alpha < textDraws[gun.name].alpha,
    "condition must follow the name with the same gap as the melee readout")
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
assert(textDraws["100%"].x + getTextManager():MeasureStringX(UIFont.Small, "100%") <= panel.width - 8
    and textDraws.Single.y > textDraws["100%"].y,
    "long translated names must leave room for condition without sharing space with fire mode")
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
    - (textDraws[" / 16"].y + panel.smallHeight / 2)) < 0.01,
    "the infinity symbol must be vertically centered on its adjacent capacity number")
player.unlimited = nil
player.primary, player.secondary = nil, light
assert(Data.snapshot(player).item == light and not Data.snapshot(player).offhand,
    "an item held only in the secondary hand must still appear")
panel:update(); panel:prerender()
assert(panel.height == 56 and textDraws[light.name].y + panel.smallHeight / 2 == 28,
    "a non-firearm must use a compact single row with its name centered on the primary icon")
assert(panel.state.battery == 0.63 and panel.state.condition == nil
    and textDraws["63%"].y == textDraws[light.name].y,
    "flashlights must show live battery charge in place of condition")
local inventory = { x = 0, y = 400, width = 640, height = 400, visible = true,
    getAbsoluteX = function(self) return self.x end,
    getAbsoluteY = function(self) return self.y end,
    getWidth = function(self) return self.width end,
    getHeight = function(self) return self.height end,
    isReallyVisible = function(self) return self.visible end }
local visibleDraws = #draws
assert(panel:onMouseDown(32, 28))
F.data[0].playerInventory = inventory
assert(not panel:onMouseUp(32, 28) and synced == 0,
    "inventory opening during a tap must cancel flashlight activation")
panel:prerender()
assert(#draws == visibleDraws and not panel:onMouseDown(32, 28),
    "overlapping open inventory must suppress draws and hit targets")
F.data[0].playerInventory, F.data[0].lootInventory = nil, inventory
panel:prerender()
assert(#draws == visibleDraws, "an overlapping loot panel must also suppress the HUD")
inventory.isCollapsed = true
panel:prerender()
assert(#draws == visibleDraws + 1, "collapsed inventory must bring the display back")
inventory.isCollapsed, inventory.y = false, 0
panel:prerender()
assert(#draws == visibleDraws + 2, "top-mounted inventory must leave the HUD visible")
F.data[0].lootInventory = nil
assert(panel:onMouseDown(32, 28) and panel:onMouseUp(32, 28))
assert(light.activated and synced == 1 and light.sounds == 1,
    "tapping a secondary-only flashlight must activate and sync it once")
panel:prerender()
assert(backgrounds[#backgrounds].path == "media/textures/RadialReach/HeldLightCircle.png"
    and backgrounds[#backgrounds].alpha == panel.opacity,
    "active lights must use the sage circle at the same opacity")
assert(panel:onMouseDown(57, 28) and panel:onMouseUp(57, 28))
assert(not light.activated and synced == 2, "the backing circle outside the icon must also toggle")
panel:prerender()
assert(backgrounds[#backgrounds].path == "media/textures/RadialReach/HeldItemCircle.png",
    "turning a light off must restore its dark circle")
assert(not panel:onMouseDown(4, 0) and not panel:onMouseUp(4, 0)
    and not panel:onMouseDown(80, 28), "corners and labels must pass clicks through")
panel:onMouseDown(32, 28); panel:onMouseUpOutside()
assert(not panel:onMouseUp(32, 28) and synced == 2, "dragging away must cancel the tap")
panel:onMouseDown(32, 28); player.secondary = nil
assert(panel:onMouseUp(32, 28) and synced == 2, "a removed light must never be activated")
player.primary, player.secondary = gun, light
panel:update(); panel:prerender()
assert(panel.state.offhandBattery == 0.63 and textDraws["63%"], "offhand lights must also show battery")
assert(panel:onMouseDoubleClick(58, panel.mainHeight + 22)
    and panel:onMouseUp(58, panel.mainHeight + 22) and light.activated and synced == 3,
    "the right-aligned offhand circle's outer edge and double-click path must honor one toggle per release")
light.activated, light.charge = false, 0
panel:update()
assert(panel.state.offhandBattery == 0 and not panel:onMouseDown(32, panel.mainHeight + 22),
    "empty lights must show zero battery and cannot switch on")
light.charge = 0.4
panel:update()
assert(panel.state.offhandBattery == 0.4, "battery replacement must update without an inventory scan")
local attached = {}
function player:getAttachedItems()
    return { size = function() return #attached end, getItemByIndex = function(_, i) return attached[i + 1] end }
end
player.secondary = nil
attached[1] = light
panel:update(); panel:prerender()
assert(panel.state.attachedLight == light and panel.state.attachedBattery == 0.4
    and panel.mainY == 42 and panel.height == 98,
    "an attached light must have a separate compact row above the held weapon")
assert(panel:onMouseDown(42, 18) and panel:onMouseUp(42, 18) and light.activated and synced == 4,
    "tapping an attached light must toggle and sync it")
panel:onMouseDown(42, 18); attached[1] = nil
assert(panel:onMouseUp(42, 18) and synced == 4, "a detached light must not toggle from a stale row")
attached[1] = light; player.secondary = light
panel:update()
assert(not panel.state.attachedLight and panel.state.offhand == light and panel.mainY == 0,
    "a light already in hand must not appear twice")
attached[1] = nil
light.activated = false
for _, guard in ipairs({"pause", "dead", "wheel", "disabled"}) do
    F.paused, player.dead = guard == "pause", guard == "dead"
    RadialReach = { wheels = {[0] = {open = guard == "wheel"}} }
    PZAPI.ModOptions.Dict.RadialReach.dict.WeaponHUD:setValue(guard ~= "disabled")
    assert(not panel:onMouseDown(32, panel.mainHeight + 22), "blocked gameplay must not toggle lights")
end
F.paused, player.dead, RadialReach = nil, false, nil
PZAPI.ModOptions.Dict.RadialReach.dict.WeaponHUD:setValue(true)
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

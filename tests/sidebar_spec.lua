local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
getText = function(key) return key end
local player = F.player(0, {})
local Options = require "RadialReach/Options"
local settings = PZAPI.ModOptions.Dict.RadialReach.dict
assert(not Options.enabled("sidebarWheel"), "desktop must retain the sidebar by default")
-- A fresh option registration on Deck must choose the Deck default.
package.loaded["RadialReach/Options"] = nil
isSteamRunningOnSteamDeck = function() return true end
Options = require "RadialReach/Options"
settings = PZAPI.ModOptions.Dict.RadialReach.dict
assert(Options.enabled("sidebarWheel"), "Deck must default to the sidebar wheel")
local Visibility = require "RadialReach/SidebarVisibility"
local Sidebar = require "RadialReach/Sidebar"
JoypadState = { players = { {} } }
local function widget(bottom, visible)
    return { visible = visible ~= false, enable = true,
        getIsVisible = function(self) return self.visible end,
        setVisible = function(self, value) self.visible = value end,
        getBottom = function() return bottom end,
        image = { path = "native" }, textureColor = { a = 1 } }
end
local panel = { playerNum = 0, height = 700, width = 48,
    mainHand = widget(48), offHand = widget(99), invBtn = widget(150),
    healthBtn = widget(200), movableBtn = widget(350), mapBtn = widget(400),
    adminBtn = widget(450, false), movablePopup = widget(350),
    movableTooltip = widget(350), mapPopup = widget(400), radialIcon = widget(450) }
function panel:getChildren()
    return { self.mainHand, self.offHand, self.invBtn, self.healthBtn, self.movableBtn,
        self.mapBtn, self.adminBtn, self.movableTooltip, self.radialIcon }
end
function panel:getHeight() return self.height end
function panel:getWidth() return self.width end
function panel:setHeight(height) self.height = height end
function panel:setStencilRect() self.stencil = true end
function panel:clearStencilRect() self.stencil = false end
F.data[0].equipped = panel
local calls = 0
panel.invBtn.target = panel
panel.invBtn.onclick = function(target, button)
    assert(target == panel and button == panel.invBtn)
    calls = calls + 1
end
panel.healthBtn.onclick = panel.invBtn.onclick
local allowMini = true
ISWorldMap = { IsAllowed = function() return true end }
ISMiniMap = { IsAllowed = function() return allowMini end,
    ToggleMiniMap = function(num) assert(num == 0); calls = calls + 10 end }
local dragged
getCell = function() return {
    getDrag = function() return dragged end,
    setDrag = function(_, value, num) assert(num == 0); dragged = value end } end
ISMoveableCursor = { new = function(_, owner)
    assert(owner == player)
    return { isMoveableCursor = true, setMoveableMode = function(self, mode) self.mode = mode end }
end }
local nativeCalls = 0
local nativeRenders, tooltips, drags = 0, 0, 0
ISEquippedItem.render = function(self)
    nativeRenders = nativeRenders + 1
    if self.renderError then error("native render failure") end
    return "render"
end
ISEquippedItem.checkToolTip = function() tooltips = tooltips + 1 end
ISEquippedItem.getDraggedEquippableItems = function() drags = drags + 1; return "item" end
function panel:getMouseY() return self.mouseY or 20 end
ISEquippedItem.prerender = function(self)
    nativeCalls = nativeCalls + 1
    self.adminBtn:setVisible(self.adminAllowed == true)
    self.movableBtn:setVisible(true) -- vanilla refreshes this every frame
    return "native"
end
Visibility.install()
assert(ISEquippedItem.prerender(panel) == "native")
assert(panel.mainHand.visible and panel.offHand.visible and not panel.invBtn.visible
    and not panel.movableBtn.visible and not panel.movablePopup.visible
    and not panel.mapPopup.visible and panel.height == 99 and not panel.stencil,
    "compact mode must preserve hand slots, hide buttons/popups and release the invisible sidebar area")
local entries = Sidebar.entries(player)
assert(#entries == 4, "natively hidden admin buttons must not enter the wheel")
local inventory, furniture, map = entries[1], entries[3], entries[4]
assert(#furniture.children == 5 and #map.children == 2)
assert(Sidebar.available(player, inventory))
Sidebar.execute(player, inventory)
assert(calls == 1, "confirmation must call the existing button action")
panel.invBtn.enable = false
Sidebar.execute(player, inventory)
assert(calls == 1, "a newly disabled action must not dispatch")
panel.invBtn.enable = true
F.data[0].equipped = {}
assert(not Sidebar.available(player, inventory), "recreated sidebars must invalidate old entries")
F.data[0].equipped = panel
Sidebar.execute(player, furniture.children[3])
assert(dragged.mode == "rotate", "furniture choices must create the native cursor with the selected mode")
dragged = { anotherCursor = true }
Sidebar.execute(player, furniture.children[1])
assert(dragged.anotherCursor, "another active cursor must not be replaced")
Sidebar.execute(player, map.children[2])
assert(calls == 11)
allowMini = false
Sidebar.execute(player, map.children[2])
assert(calls == 11, "map permissions must be rechecked before dispatch")
panel.adminAllowed = true
ISEquippedItem.prerender(panel)
assert(#Sidebar.entries(player) == 5 and not panel.adminBtn.visible and nativeCalls == 2,
    "live native visibility changes must update wheel choices without showing sidebar buttons")
panel.farmingZoneBtn = widget(380)
panel.farmingZoneBtn.onclick = function() calls = calls + 100 end
panel.farmingZoneBtn.textureColor.a = 0.8
ISEquippedItem.prerender(panel)
local farming = Sidebar.entries(player)[4]
assert(farming.label == "UI_FZ_SubMenu" and not panel.farmingZoneBtn.visible,
    "Farming Zone must be hidden alongside the native buttons")
Sidebar.execute(player, farming)
assert(calls == 111, "the wheel must invoke the Farming Zone sidebar action")
settings.ShowSidebarIcons:setValue(true)
settings.SidebarIconOpacity:setValue(35)
ISEquippedItem.prerender(panel)
ISEquippedItem.prerender(panel)
assert(panel.invBtn.visible and panel.farmingZoneBtn.visible and panel.height == 700
    and panel.invBtn.textureColor.a == 0.35
    and math.abs(panel.farmingZoneBtn.textureColor.a - 0.28) < 0.001
    and Sidebar.available(player, farming), "restored icons must dim without removing the R1 actions")
settings.ShowSidebarIcons:setValue(false)
ISEquippedItem.prerender(panel)
assert(not panel.farmingZoneBtn.visible and panel.farmingZoneBtn.textureColor.a == 0.8,
    "going back to compact mode must restore native alpha before hiding icons")
settings.SidebarWheel:setValue(false)
ISEquippedItem.prerender(panel)
assert(panel.invBtn.visible and panel.adminBtn.visible and panel.height == 700,
    "disabling the option must restore native visibility and dimensions")
settings.SidebarWheel:setValue(true)
JoypadState.players[1] = nil
ISEquippedItem.prerender(panel)
assert(panel.invBtn.visible and not Visibility.active(0), "mouse play must retain the native sidebar")
local HUD = require "RadialReach/WeaponHUD"
HUD.panels[0] = {} -- The replacement is ready before native hands may be hidden.
ISEquippedItem.prerender(panel)
assert(not panel.mainHand.visible and not panel.offHand.visible and panel.invBtn.visible,
    "the weapon card must replace only the native hand widgets in mouse play")
assert(ISEquippedItem.render(panel) == "render" and nativeRenders == 1 and not panel.stencil,
    "native rendering must run with the hand region clipped and release its stencil")
ISEquippedItem.checkToolTip(panel)
assert(not ISEquippedItem.getDraggedEquippableItems(panel) and tooltips == 0 and drags == 0,
    "hidden hand widgets must not leave item tooltips or invisible equip drop targets")
panel.mouseY = 150
ISEquippedItem.checkToolTip(panel)
assert(ISEquippedItem.getDraggedEquippableItems(panel) == "item" and tooltips == 1 and drags == 1,
    "the remaining native sidebar must retain its tooltip and drag behavior")
panel.renderError = true
assert(not pcall(ISEquippedItem.render, panel) and not panel.stencil,
    "a native render error must still release the hand-region stencil")
panel.renderError = nil
JoypadState.players[1] = {}
ISEquippedItem.prerender(panel)
assert(panel.height == 1 and not panel.mainHand.visible and not panel.offHand.visible
    and not panel.invBtn.visible, "controller mode must release the unused sidebar area")
settings.WeaponHUD:setValue(false)
ISEquippedItem.prerender(panel)
assert(panel.mainHand.visible and panel.offHand.visible and panel.height == 99,
    "turning off the weapon display must restore native hand widgets during play")
settings.SidebarWheel:setValue(false)
ISEquippedItem.prerender(panel)
assert(panel.invBtn.visible and panel.height == 700,
    "turning off both replacements must fully restore the native sidebar")

local livingWorld = widget(750)
livingWorld.picture, livingWorld.image = { path = "management" }, nil
livingWorld.target = panel
livingWorld.onclick = function(target, button)
    assert(target == panel and button == livingWorld)
    calls = calls + 1000
end
panel.lwTeamButton = livingWorld
panel.mouseOverList = { { object = livingWorld, displayString = "Management" } }
function panel:getChildren()
    return { self.mainHand, self.offHand, self.invBtn, livingWorld }
end
panel:setHeight(750)
settings.SidebarWheel:setValue(true)
ISEquippedItem.prerender(panel)
local management = Sidebar.entries(player)[7]
assert(not livingWorld.visible and panel.height == 99 and management.label == "Management"
    and management.texture == livingWorld.picture, "compact mode must move Living World's button into the wheel")
Sidebar.execute(player, management)
assert(calls == 1111, "the wheel must invoke Living World's original Management callback")
settings.ShowSidebarIcons:setValue(true)
ISEquippedItem.prerender(panel)
assert(livingWorld.visible and livingWorld.textureColor.a == 0.35 and panel.height == 750,
    "showing the sidebar must restore and dim the Living World icon")
JoypadState.players[1] = nil
ISEquippedItem.prerender(panel)
assert(livingWorld.visible and livingWorld.textureColor.a == 1,
    "mouse play must show the Living World button at full opacity")
panel.lwTeamButton = nil
JoypadState.players[1] = {}
assert(#Sidebar.entries(player) == 6 and not Sidebar.available(player, management),
    "removing the Living World button must remove the wheel action and invalidate stale choices")
print("[RadialReach test] Deck defaults, sidebar visibility, Living World and native actions passed")

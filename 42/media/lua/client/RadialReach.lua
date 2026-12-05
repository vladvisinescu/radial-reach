require "Hotbar/ISHotbar"
require "ISUI/ISDPadWheels"
require "ISUI/Gamepad/JoyPadSetup"
require "ISUI/ISUIHandler"
local Inventory = require "RadialReach/Inventory"
local LootDots = require "RadialReach/LootDots"
local LootTooltip = require "RadialReach/LootTooltip"
local Wheel = require "RadialReach/Wheel"
local Input = require "RadialReach/Input"
local SideStatus = require "RadialReach/SideStatus"
local WeaponHUD = require "RadialReach/WeaponHUD"
local HotbarVisibility = require "RadialReach/HotbarVisibility"
local SidebarVisibility = require "RadialReach/SidebarVisibility"
local VersionVisibility = require "RadialReach/VersionVisibility"
local ControllerPrompts = require "RadialReach/ControllerPrompts"

RadialReach = RadialReach or { wheels = {} }
if RadialReach.installed then return end
RadialReach.installed = true

function RadialReach.toggleMousePreview()
    local wheel = RadialReach.wheels[0]
    if wheel and wheel.open then wheel:close(); return end
    local player = getSpecificPlayer(0)
    if not player or player:isDead() or isGamePaused() or getJoypadFocus(0) then return end
    local nativeRadial = getPlayerRadialMenu(0)
    if nativeRadial and nativeRadial:isReallyVisible() then return end
    wheel = Wheel:new(player)
    wheel:initialise()
    wheel:instantiate()
    wheel:addToUIManager()
    RadialReach.wheels[0] = wheel
end

-- ISUIHandler registers these functions on game start. Plain V opens our
-- mouse wheel; shifted V still passes through to the native handler.
local keyStart, keyReleased = ISUIHandler.onKeyStartPressed, ISUIHandler.onKeyPressed
ISUIHandler.onKeyStartPressed = function(key)
    if key == Keyboard.KEY_V and not isKeyDown(Keyboard.KEY_LSHIFT)
        and not isKeyDown(Keyboard.KEY_RSHIFT) then
        RadialReach.suppressVRelease = true
        RadialReach.toggleMousePreview()
        return
    end
    return keyStart(key)
end
ISUIHandler.onKeyPressed = function(key)
    if key == Keyboard.KEY_V and RadialReach.suppressVRelease then
        RadialReach.suppressVRelease = false
        return
    end
    return keyReleased(key)
end

local displayLeft = ISDPadWheels.onDisplayLeft
ISDPadWheels.onDisplayLeft = function(data)
    local player = data and data.player ~= nil and getSpecificPlayer(data.player) or nil
    if not player or isGamePaused() then return end
    if data.focus or player:isDead() then return displayLeft(data) end
    local previous = RadialReach.wheels[data.player]
    if previous and previous.open then previous:close() end
    local wheel = Wheel:new(player, data)
    wheel:initialise()
    wheel:instantiate()
    wheel:addToUIManager()
    RadialReach.wheels[data.player] = wheel
    setJoypadFocus(data.player, wheel)
    setPlayerButtonsActive(data.player, false)
    player:setJoypadIgnoreAimUntilCentered(true)
end

-- The vanilla D-pad-release path only recognizes its own radial instance.
local releaseLeft = JoypadControllerData.onReleaseLeft
JoypadControllerData.onReleaseLeft = function(self)
    self.radialReachLeftHeld = false
    local focus = self.joypad and self.joypad.focus or nil
    if focus and focus.isRadialReachWheel then
        focus:onJoypadButtonReleased(Joypad.DPadLeft, self.joypad)
        return
    end
    return releaseLeft(self)
end

local pressLeft = JoypadControllerData.onPressLeft
JoypadControllerData.onPressLeft = function(self)
    -- Cancel/confirm while still holding Left must not reopen on key repeat.
    if self.radialReachLeftHeld then return end
    local result = pressLeft(self)
    local focus = self.joypad and self.joypad.focus or nil
    if focus and focus.isRadialReachWheel then self.radialReachLeftHeld = true end
    return result
end

local pressButton = JoypadControllerData.onPressButton
JoypadControllerData.onPressButton = function(self, button)
    local focus = self.joypad and self.joypad.focus or nil
    -- A quick Left+Y chord can arrive before the D-pad display callback.
    -- Open through the same native focus/navigation gates, then deliver this
    -- press normally. Never queue it or reopen after an action/cancel.
    if button == Joypad.YButton and self.left and not self.radialReachLeftHeld
        and self.joypad and not focus and not self.joypad.isDoingNavigation
        and not isGamePaused() then
        self:onPressLeft()
        focus = self.joypad.focus
    end
    if focus and focus.isRadialReachWheel then
        self.radialReachButtons = self.radialReachButtons or {}
        self.radialReachButtons[button] = true
    end
    if focus and focus.isRadialReachWheel
        and (button == Joypad.Start or button == Joypad.Back) then focus:close() end
    return pressButton(self, button)
end

-- Vanilla releases notify gameplay prompts, cruise control and stick radials
-- even when a custom UI owns focus. Consume our presses through their release,
-- including when confirmation has already closed the wheel.
local releaseButton = JoypadControllerData.onReleaseButton
JoypadControllerData.onReleaseButton = function(self, button)
    local focus = self.joypad and self.joypad.focus
    local captured = self.radialReachButtons and self.radialReachButtons[button]
    if captured then self.radialReachButtons[button] = nil end
    if captured or (focus and focus.isRadialReachWheel) then
        if button == Joypad.XButton and self.joypad and ISVehicleRegulator
            and ISVehicleRegulator.xPressed then
            ISVehicleRegulator.xPressed[self.joypad.id] = false
        end
        if focus and focus.isRadialReachWheel then
            focus:onJoypadButtonReleased(button, self.joypad)
        end
        return
    end
    return releaseButton(self, button)
end

LootDots.install()
LootTooltip.install()
SideStatus.install()
WeaponHUD.install()
HotbarVisibility.install()
VersionVisibility.install()
ControllerPrompts.install()
-- Enclose hand overlays installed by later-loading client files (Clean Hot Bar
-- draws its durability circles before calling the previous renderer).
Events.OnGameStart.Add(SidebarVisibility.install)
Events.OnContainerUpdate.Add(Inventory.invalidate)
Events.OnClothingUpdated.Add(Inventory.invalidate)
Events.OnRefreshInventoryWindowContainers.Add(Inventory.invalidate)
Events.OnGamepadDisconnect.Add(function(id)
    for _, wheel in pairs(RadialReach.wheels) do
        if wheel.controllerId == id then wheel:close() end
    end
    Input.disconnect(id)
end)
Events.OnPlayerDeath.Add(function(player)
    local wheel = RadialReach.wheels[player:getPlayerNum()]
    if wheel then wheel:close() end
end)

print("[RadialReach] Knox Deck loaded")

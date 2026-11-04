-- Steam Input translates left-pad contact into held Scroll Lock and pad position into
-- the virtual right stick. Keep this adapter separate from ordinary D-pad
-- sessions: contact release cancels, and only a fresh R2 press can dispatch.
local Options = require "RadialReach/Options"
local Wheel = require "RadialReach/Wheel"
local Trackpad = {}
local installed, held, wheel = false, false, nil

local function enabled()
    return isSteamRunningOnSteamDeck() and Options.enabled("trackpad")
end

function Trackpad.isHeld()
    return installed and enabled() and isKeyDown(Keyboard.KEY_SCROLL)
end

function Trackpad.update()
    local down = isKeyDown(Keyboard.KEY_SCROLL)
    local previous = held
    held = down
    if wheel and wheel.open and not Trackpad.isHeld() then wheel:close() end
    if not down then wheel = nil; return end
    -- After dispatch, cancel, blocked opening or a native UI handoff, require
    -- lift and a new touch. Never steal focus while the same contact persists.
    if previous or not enabled() then return end
    local player, data = getSpecificPlayer(0), getJoypadData(0)
    local current = RadialReach.wheels[0]
    if not player or player:isDead() or isGamePaused() or not data
        or data.player ~= 0 or data.isDoingNavigation or getJoypadFocus(0)
        or (current and current.open) or getCell():getDrag(0) then return end
    local native = getPlayerRadialMenu(0)
    if native and native:isReallyVisible() then return end
    wheel = Wheel:new(player, data, Trackpad.isHeld)
    wheel:initialise()
    wheel:instantiate()
    wheel:addToUIManager()
    RadialReach.wheels[0] = wheel
    setJoypadFocus(0, wheel)
    setPlayerButtonsActive(0, false)
    player:setJoypadIgnoreAimUntilCentered(true)
end

function Trackpad.onContactKey(key)
    if key == Keyboard.KEY_SCROLL then Trackpad.update() end
end

function Trackpad.install()
    if installed or not isSteamRunningOnSteamDeck() then return end
    installed = true
    -- Loading while already touching must not open a wheel over startup UI.
    held = isKeyDown(Keyboard.KEY_SCROLL)
    -- GameWindow dispatches keyboard edges before game-state/player input.
    -- Take focus on contact immediately, before the virtual stick can aim.
    -- Keep polling for releases consumed by another UI or focus changes.
    Events.OnKeyStartPressed.Add(Trackpad.onContactKey)
    Events.OnKeyPressed.Add(Trackpad.onContactKey)
    Events.OnTick.Add(Trackpad.update)
end

return Trackpad

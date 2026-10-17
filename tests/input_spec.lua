local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
-- Match Kahlua: Lua's usual next global is absent in the game.
local luaNext = next
next = nil
local Input = require "RadialReach/Input"
local player = F.player(0, {})
local rt, lt, b = false, false, false
local data = { id = 2 }
getJoypadData = function() return data end
isJoypadRTPressed = function() return rt end
isJoypadLTPressed = function() return lt end
JoypadButton = { B = { isDown = function() return b end } }
local listener
Events = { OnTick = {
    Add = function(callback) assert(not listener); listener = callback end,
    Remove = function(callback) assert(listener == callback); listener = nil end,
} }
-- Build 42 does not expose CarController to Lua at all. Both field access
-- and method calls (including getClientControls) fail on the returned object.
local controller = setmetatable({}, {
    __index = function(_, key) error("attempted index of unexposed CarController: " .. key) end,
})
local vehicle = {
    isDriver = function(_, current) return current == player end,
    getController = function() return controller end,
}
local function open(seated)
    local wheel = { playerNum = 0, character = player, controllerId = 2,
        vehicleAtOpen = seated and vehicle, open = true }
    Input.capture(wheel)
    return wheel
end
local function close(wheel)
    wheel.open = false
    Input.close(wheel)
end
local function tick() if listener then listener() end end

local wheel = open(true)
assert(player:isBlockMovement() and not listener,
    "seated capture must block new driving input without accessing CarController or idle polling")
for _, control in ipairs({ "rt", "lt", "b" }) do
    rt, lt, b = control == "rt", control == "lt", control == "b"
    Input.update()
    assert(player:isBlockMovement(), "RT/LT/B must stay blocked while open")
end
close(wheel)
assert(player:isBlockMovement() and listener, "held B cancel must not become vehicle braking")
tick()
assert(player:isBlockMovement(), "held controls must remain captured after closing")
b = false; tick()
assert(not player:isBlockMovement() and not listener, "release must restore driving and remove polling")

wheel = open(true)
rt = true; close(wheel)
local calls = 0
Input.dispatch(wheel, function()
    assert(not player:isBlockMovement(), "native Exit must see the original movement state")
    calls = calls + 1
end)
assert(calls == 1 and player:isBlockMovement(), "native action must run once and retain the RT release guard")
local ok = pcall(Input.dispatch, wheel, function() error("native failure") end)
assert(not ok and player:isBlockMovement(), "callback errors must restore input protection")
rt = false; tick()
assert(not player:isBlockMovement() and not listener)

wheel = open(false)
assert(not player:isBlockMovement(), "on-foot navigation must leave movement dismissal available")
rt = true; close(wheel)
assert(player:isBlockMovement(), "R2 confirmation on foot must not become an attack")
wheel = open(false); close(wheel)
rt = false; tick()
assert(not player:isBlockMovement(), "reopening during a trigger hold must preserve guard ownership")

player:setBlockMovement(true)
wheel = open(true); close(wheel)
assert(player:isBlockMovement(), "closing must preserve a pre-existing movement block")
player:setBlockMovement(false)
wheel = open(true); rt = true; close(wheel)
Input.dispatch(wheel, function() player:setBlockMovement(true) end)
rt = false; tick()
assert(player:isBlockMovement(), "a native UI's new movement block must survive release")
player:setBlockMovement(false)

wheel = open(true); lt = true; close(wheel)
Input.disconnect(2)
assert(not player:isBlockMovement() and not listener, "disconnect must clear protection even with a trigger held")
lt = false
wheel = open(true); rt = true; close(wheel)
data = nil; tick()
assert(not player:isBlockMovement() and not listener, "controller reassignment must clear the old guard")
data = { id = 2 }; rt = false
wheel = open(true); rt = true; player.dead = true; close(wheel)
assert(not player:isBlockMovement() and not listener, "death must clear input ownership immediately")
next = luaNext
print("[RadialReach test] vehicle input isolation, release guards, dispatch and cleanup passed")

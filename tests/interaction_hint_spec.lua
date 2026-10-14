local root = ...
local F = dofile(root .. "/tests/support.lua")
package.preload["ISUI/ISButtonPrompt"] = function() return {} end

local player = F.player(0, {})
function player:getDir() return "north" end
local prompt, calls = nil, 0
ISButtonPrompt = {
    getBestInteractButtonAction = function(self, dir)
        assert(self.player == 0 and dir == "north")
        self:setButtonBindingPrompt(nil, prompt)
    end,
}
HaloTextHelper = { addText = function(_, text) calls = calls + 1; assert(text == prompt) end }

local Hint = require "RadialReach/InteractionHint"
local state = Hint.new()
prompt = "Open window"
Hint.update(state, player, 100, true)
assert(calls == 1 and state.lastLabel == prompt)
Hint.update(state, player, 200, true)
Hint.update(state, player, 500, true)
assert(calls == 1, "unchanged prompt should not spam overhead text")
prompt = "Close window"
Hint.update(state, player, 800, true)
assert(calls == 2 and state.lastLabel == prompt)
Hint.update(state, player, 3900, true)
assert(calls == 3, "unchanged visible prompt should refresh")
Hint.update(state, player, 4200, false)
assert(state.lastLabel == nil and calls == 3, "hidden prompt should not render")
prompt = nil
Hint.update(state, player, 4500, true)
assert(state.lastLabel == nil and calls == 3)
prompt = "Exit vehicle"
local car = {}
player.vehicle = car
Hint.update(state, player, 4800, true)
assert(calls == 4 and state.shownVehicle == car)
Hint.update(state, player, 8000, true)
Hint.update(state, player, 8300, false)
Hint.update(state, player, 8600, true)
assert(calls == 4, "a vehicle hint must appear only once, even after opening the wheel")
player.vehicle = nil
prompt = nil
Hint.update(state, player, 8900, true)
assert(state.shownVehicle == nil)
player.vehicle = car
prompt = "Exit vehicle"
Hint.update(state, player, 9200, true)
assert(calls == 5, "entering a vehicle again should show the hint once")
ISButtonPrompt.getBestInteractButtonAction = function() error("engine changed") end
assert(Hint.label(player) == nil, "engine changes should fail closed")
print("[RadialReach] interaction hint spec passed")

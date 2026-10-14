require "ISUI/ISButtonPrompt"

local InteractionHint = {}
local SCAN_INTERVAL_MS = 250
local REPEAT_INTERVAL_MS = 3000

-- Build 42 keeps the keyboard E choice inside IsoPlayer.doContext(). The
-- controller prompt is the closest read-only native description available to
-- Lua. Run its detector on a throwaway receiver; never invoke its callback.
function InteractionHint.label(player)
    local probe = { player = player:getPlayerNum() }
    setmetatable(probe, { __index = ISButtonPrompt })
    function probe:setButtonBindingPrompt(_, label)
        self.aPrompt = label
    end
    local ok = pcall(ISButtonPrompt.getBestInteractButtonAction, probe, player:getDir())
    if ok then return probe.aPrompt end
    return nil
end

function InteractionHint.new()
    return { nextScan = 0, lastLabel = nil, lastShown = 0, shownVehicle = nil }
end

function InteractionHint.update(state, player, now, visible)
    if now < state.nextScan then return end
    state.nextScan = now + SCAN_INTERVAL_MS
    local vehicle = player and player:getVehicle() or nil
    if not vehicle then state.shownVehicle = nil end

    if not visible or not player or player:isDead() then
        state.lastLabel = nil
        return
    end

    local label = InteractionHint.label(player)
    if not label or label == "" then
        state.lastLabel = nil
        return
    end
    if vehicle then
        if state.shownVehicle ~= vehicle then
            HaloTextHelper.addText(player, label)
            state.shownVehicle = vehicle
        end
    elseif label ~= state.lastLabel or now - state.lastShown >= REPEAT_INTERVAL_MS then
        HaloTextHelper.addText(player, label)
        state.lastShown = now
    end
    state.lastLabel = label
end

return InteractionHint

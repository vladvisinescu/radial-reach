-- Presentation only: navigation and dispatch never wait for these transitions.
local Motion = { OPEN_MS = 300 }
local function progress(now, started, duration)
    local t = math.max(0, math.min(1, (now - started) / duration))
    return t * t * (3 - 2 * t)
end

function Motion.open(state, now)
    state.openStarted = now
end

function Motion.openOpacity(state, now)
    return state.openStarted and 0.40 + 0.60 * progress(now, state.openStarted, Motion.OPEN_MS) or 1
end

return Motion

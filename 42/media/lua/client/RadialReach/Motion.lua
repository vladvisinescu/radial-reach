-- Presentation only: navigation and dispatch never wait for these transitions.
local Motion = { OPEN_MS = 120, PAGE_MS = 100, SELECTION_MS = 80 }
local function progress(now, started, duration)
    local t = math.max(0, math.min(1, (now - started) / duration))
    return t * t * (3 - 2 * t)
end

function Motion.open(state, now)
    state.openStarted = now
end

function Motion.openOpacity(state, now)
    return state.openStarted and 0.65 + 0.35 * progress(now, state.openStarted, Motion.OPEN_MS) or 1
end

function Motion.iconOffset(state, now)
    local opening = state.openStarted and 1 - progress(now, state.openStarted, Motion.OPEN_MS) or 0
    local page = state.pageStarted and 1 - progress(now, state.pageStarted, Motion.PAGE_MS) or 0
    return 3 * math.max(opening, page)
end

function Motion.page(state, now)
    state.pageStarted = now
    state.selected, state.started, state.from = nil, nil, nil
end

function Motion.pageOpacity(state, now)
    return state.pageStarted and 0.75 + 0.25 * progress(now, state.pageStarted, Motion.PAGE_MS) or 1
end

function Motion.selection(state, selected, now)
    if not selected then
        state.selected, state.started, state.from = nil, nil, nil
        return {}
    end
    local weights = {}
    if state.selected then
        local t = progress(now, state.started, Motion.SELECTION_MS)
        for index, value in pairs(state.from) do weights[index] = value * (1 - t) end
        weights[state.selected] = (weights[state.selected] or 0) + t
    end
    if selected ~= state.selected then
        state.selected, state.started, state.from = selected, now, weights
    end
    return weights
end

return Motion

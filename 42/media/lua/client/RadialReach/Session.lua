local Session = {}
Session.DEADZONE = 0.32
Session.CENTER_ZONE = 0.18

function Session.new(entries, x, y)
    return {
        pages = { { title = "QUICK ACCESS", entries = entries } },
        selected = nil, latched = false,
        needsCenter = x * x + y * y > Session.CENTER_ZONE * Session.CENTER_ZONE,
    }
end

function Session.page(session) return session.pages[#session.pages] end

function Session.sample(session, x, y)
    local length = x * x + y * y
    if session.needsCenter then
        if length <= Session.CENTER_ZONE * Session.CENTER_ZONE then session.needsCenter = false end
        return
    end
    if length < Session.DEADZONE * Session.DEADZONE then
        session.selected = nil
        return
    end
    session.latched = true
    local count = #Session.page(session).entries
    if count > 0 then
        -- Choose the drawn sector whose center points closest to the input.
        -- This keeps upper-left mouse and stick selection independent of atan2
        -- and negative-angle remainder behavior in the game Lua runtime.
        local bestIndex, bestDot = nil, nil
        for index = 1, count do
            local direction = (index - 1) * math.pi * 2 / count
            local dot = x * math.sin(direction) - y * math.cos(direction)
            if not bestDot or dot > bestDot then
                bestIndex, bestDot = index, dot
            end
        end
        session.selected = bestIndex
    else
        session.selected = nil
    end
end

function Session.highlighted(session)
    return session.selected and Session.page(session).entries[session.selected] or nil
end

function Session.enter(session)
    local entry = Session.highlighted(session)
    if not entry or entry.enabled == false or not entry.children or #entry.children == 0 then return false end
    session.pages[#session.pages + 1] = { title = entry.label, entries = entry.children }
    session.selected, session.needsCenter = nil, true
    return true
end

function Session.back(session)
    if #session.pages == 1 then return false end
    table.remove(session.pages)
    session.selected, session.needsCenter = nil, true
    return true
end

function Session.dismissOnRelease(session) return not session.latched end

return Session

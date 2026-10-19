local Session = {}
Session.DEADZONE = 0.32
Session.CENTER_ZONE = 0.18

local function page(entries, title)
    local step = math.pi * 2 / math.max(1, #entries)
    local start = -math.pi / 2 - step / 2 + step * (entries.startOffset or 0)
    local angles = {}
    for index = 1, #entries do
        angles[index] = { center = start + (index - 0.5) * step, span = step }
    end
    return { title = title, entries = entries, angles = angles,
        firstAngle = start, step = step, children = {} }
end

function Session.new(entries, x, y)
    return {
        pages = { page(entries, "QUICK ACCESS") },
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
        if not session.restored then session.selected = nil end
        return
    end
    session.restored = nil
    session.latched = true
    local current = Session.page(session)
    local count = #current.entries
    if count > 0 then
        -- Native Kahlua has atan2; Lua used by validation has two-argument atan.
        -- Normalize once so sectors select within their drawn bounds.
        local angle = (math.atan2 or math.atan)(y, x) - current.firstAngle
        if angle < 0 then angle = angle + math.pi * 2 end
        if angle >= math.pi * 2 then angle = angle - math.pi * 2 end
        local edge = 0
        for index = 1, count do
            edge = edge + current.angles[index].span
            if angle < edge or index == count then
                session.selected = index
                if current.entries[index].enabled ~= false then current.selected = index end
                break
            end
        end
    else
        session.selected = nil
    end
end

function Session.highlighted(session)
    return session.selected and Session.page(session).entries[session.selected] or nil
end

function Session.enter(session)
    local entry = Session.highlighted(session)
    if session.needsCenter or not entry or entry.enabled == false or not entry.children or #entry.children == 0 then return false end
    local current = Session.page(session)
    current.selected = session.selected
    local child = current.children[entry]
    if not child or child.entries ~= entry.children then
        child = page(entry.children, entry.label)
        child.category = entry.category or current.category
        current.children[entry] = child
    end
    session.pages[#session.pages + 1] = child
    -- Entering is already explicit confirmation. Keep the current direction
    -- available to select on the child page without a neutral-stick detour.
    session.selected, session.needsCenter = child.selected, false
    session.restored = session.selected ~= nil
    return true
end

function Session.push(session, entries, title, category)
    local current = Session.page(session)
    current.selected = session.selected
    local child = page(entries, title)
    child.category = category
    session.pages[#session.pages + 1] = child
    session.selected, session.needsCenter, session.restored = nil, true, nil
    session.latched = true
end

function Session.back(session)
    if #session.pages == 1 then return false end
    local leaving = table.remove(session.pages)
    if session.selected then leaving.selected = session.selected end
    session.selected, session.needsCenter = Session.page(session).selected, true
    session.restored = session.selected ~= nil
    return true
end

function Session.dismissOnRelease(session) return not session.latched end

return Session

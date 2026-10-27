-- Presentation only: consume the existing page stack without changing focus,
-- selection, provider eligibility or navigation memory.
local Theme = require "RadialReach/Theme"
local Breadcrumbs = {}

local function trimLast(value)
    local last = #value
    while last > 1 and value:byte(last) >= 128 and value:byte(last) < 192 do last = last - 1 end
    return value:sub(1, last - 1)
end

local function fit(value, width, measure)
    if measure(value) <= width then return value end
    if measure("…") > width then return "" end
    repeat value = trimLast(value) until value == "" or measure(value .. "…") <= width
    return value .. "…"
end

function Breadcrumbs.draw(panel, pages, spec)
    if #pages <= 1 then return end
    local center, radius = spec.center, spec.radius
    local manager, font = getTextManager(), UIFont.Small
    local nativeHeight = manager:getFontHeight(font)
    local smallHeight, currentHeight = 11, 14
    local lineX = center - radius * 0.44
    local halfLine = math.sqrt(radius * radius - (lineX - center) ^ 2)
    panel:drawRect(lineX, center - halfLine, 1, halfLine * 2,
        spec.opacity(0.50), Theme.gray[1], Theme.gray[2], Theme.gray[3])
    local textX, safeRadius = lineX + 6, radius - 4

    -- Both the top and bottom corners must fit the circle. Ellipsize complete
    -- UTF-8 characters using the same font/zoom as the final draw.
    local function rowBounds(y, height)
        local offset = math.max(math.abs(y - center), math.abs(y + height - center))
        local halfWidth = math.sqrt(math.max(0, safeRadius * safeRadius - offset * offset))
        local left = math.max(textX, center - halfWidth)
        return left, math.max(0, center + halfWidth - left)
    end
    local function text(value, y, height, color, alpha, x, width)
        if not value or value == "" then return end
        value = tostring(value):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
        local left, available = rowBounds(y, height)
        x = math.max(x or left, left)
        width = math.min(width or available, left + available - x)
        if width <= 0 then return end
        local zoom = height / nativeHeight
        local function measure(label) return manager:MeasureStringX(font, label) * zoom end
        local label = fit(value, width, measure)
        if label ~= "" then
            panel:drawTextZoomed(label, x, y, zoom, color[1], color[2], color[3],
                spec.opacity(alpha), font)
        end
    end
    local function hint(keys, label, y, alpha)
        local height, gap = 15, 4
        local x, available = rowBounds(y, height)
        local right = x + available
        for index, key in ipairs(keys) do
            local texture = Joypad.Texture and Joypad.Texture[key]
            local fallback = key == "RTrigger" and "R2" or key:sub(1, 1)
            local width = texture and height or manager:MeasureStringX(font, fallback) * smallHeight / nativeHeight
            if x + width > right then return end
            if texture then
                panel:drawTextureScaledAspect(texture, x, y, height, height,
                    spec.opacity(alpha), 1, 1, 1)
            else
                text(fallback, y + 2, smallHeight, Theme.light3, alpha, x, width)
            end
            x = x + width + gap
            if index < #keys then
                text("/", y + 2, smallHeight, Theme.light3, alpha, x, 8)
                x = x + 12
            end
        end
        text(label, y + 2, smallHeight, Theme.light3, alpha, x, right - x)
    end

    local y = center - radius * 0.70
    local first = math.max(2, #pages - 2) -- The equipment/sidebar root is implicit.
    for index = first, #pages do
        local current = index == #pages
        local title = tostring(pages[index].title or "")
        if index == first and first > 2 then title = "… " .. title end
        local height = current and currentHeight or smallHeight
        text(title, y, height, current and Theme.light1 or Theme.light3, current and 0.94 or 0.58)
        y = y + height + 2
    end
    y = math.max(y + 4, center - 18)
    text(spec.label, y, currentHeight, spec.notice and Theme.orange or Theme.light1, 0.94)
    y = y + currentHeight + 4
    if spec.status then
        for _, value in ipairs({ spec.status.first or false, spec.status.second or false }) do
            if value then
                text(value.label .. " " .. value.value, y, smallHeight, value.color or Theme.light3, 0.78)
                y = y + smallHeight + 2
            end
        end
    end
    if spec.controller then
        hint({ "AButton", "RTrigger" }, "Confirm", y, spec.canConfirm and 0.82 or 0.25)
        y = y + 17
        if spec.engineHint then
            hint({ "YButton" }, spec.engineHint:gsub("^Y:%s*", ""), y, 0.85)
            y = y + 17
        end
        hint({ "BButton" }, "Back", y, 0.55)
    else
        text("LMB: Confirm", y + 2, smallHeight, Theme.light3, spec.canConfirm and 0.72 or 0.25)
        text("RMB: Back", y + 19, smallHeight, Theme.light3, 0.55)
    end
end

return Breadcrumbs

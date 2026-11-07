local Theme = require "RadialReach/Theme"
local Text = require "RadialReach/Text"
local DismantleSector = {}
local INSET, ICON_SIZE, LABEL_HEIGHT = 5, 56, 14

local function availableSpan(layout, x, top, bottom, start, span)
    top, bottom = top - layout.center, bottom - layout.center
    local farY = math.max(math.abs(top), math.abs(bottom))
    local nearY = math.max(top, -bottom, 0)
    local outer, inner = layout.outer - INSET, layout.inner + INSET
    local half = math.sqrt(math.max(0, outer ^ 2 - farY ^ 2))
    local left, right = -half, half
    if nearY < inner then
        local innerEdge = math.sqrt(inner ^ 2 - nearY ^ 2)
        if x < layout.center then right = math.min(right, -innerEdge) else left = math.max(left, innerEdge) end
    end
    if span < math.pi then
        -- Each divider is a half-plane. Fit both ends of the row inside it.
        for side = 1, 2 do
            local angle = side == 1 and start or start + span
            local sign = side == 1 and 1 or -1
            local nx, ny = -math.sin(angle) * sign, math.cos(angle) * sign
            local distance = INSET - math.min(ny * top, ny * bottom)
            if nx > 0.0001 then
                left = math.max(left, distance / nx)
            elseif nx < -0.0001 then
                right = math.min(right, distance / nx)
            elseif distance > 0 then
                return 0, 0
            end
        end
    end
    return layout.center + left, layout.center + right
end

function DismantleSector.layout(entry, layout, point, start, span)
    local manager, font = getTextManager(), UIFont.Small
    local zoom = LABEL_HEIGHT / manager:getFontHeight(font)
    local function measure(value) return manager:MeasureStringX(font, value) * zoom end
    local function spanAt(y, height)
        return availableSpan(layout, point.x, y, y + height, start, span)
    end
    local labelY = point.y - LABEL_HEIGHT / 2
    local icon
    if entry.texture then
        local limit = math.min(ICON_SIZE, (layout.outer - layout.inner) * 0.52)
        labelY = point.y + limit * 0.20 + 2
        local bottom = labelY - 4
        local function fits(size)
            local left, right = spanAt(bottom - size, size)
            return point.x - size / 2 >= left and point.x + size / 2 <= right
        end
        local size = limit
        if not fits(size) then
            -- Shrinking around the label also moves the icon away from the rim.
            local low, high = 0, limit
            for _ = 1, 6 do
                local middle = (low + high) / 2
                if fits(middle) then low = middle else high = middle end
            end
            size = low
        end
        if size > 0 then icon = { x = point.x - size / 2, y = bottom - size, size = size } end
    end
    local first, second = "", {}
    local left, right = spanAt(labelY, LABEL_HEIGHT)
    local width = right - left
    for word in (entry.displayLabel or entry.label):gmatch("%S+") do
        local nextLine = first == "" and word or first .. " " .. word
        if #second == 0 and (first == "" or measure(nextLine) <= width) then
            first = nextLine
        else
            second[#second + 1] = word
        end
    end
    local secondY = labelY + LABEL_HEIGHT
    local rows = {}
    local function addRow(value, y, startX, endX)
        local available, naturalWidth = endX - startX, measure(value)
        -- Give nearly fitting names a small size adjustment before truncating.
        local scale = naturalWidth > available and math.max(0.85, available / naturalWidth) or 1
        local label = Text.fit(value, available / scale, measure)
        if label ~= "" then
            local textWidth = measure(label) * scale
            local x = math.max(startX, math.min(point.x - textWidth / 2, endX - textWidth))
            rows[#rows + 1] = { label = label, x = x, y = y, zoom = zoom * scale }
        end
    end
    addRow(first, labelY, left, right)
    addRow(table.concat(second, " "), secondY, spanAt(secondY, LABEL_HEIGHT))
    return { icon = icon, rows = rows, font = font }
end

function DismantleSector.draw(panel, entry, content, opacity)
    local icon = content.icon
    if icon then
        -- Aspect2 fits the atlas rectangle around the painted sprite.
        panel:drawTextureScaledAspect2(entry.texture, icon.x, icon.y, icon.size, icon.size,
            opacity(0.95), 1, 1, 1)
    end
    local color = Theme.light1
    for _, row in ipairs(content.rows) do
        panel:drawTextZoomed(row.label, row.x, row.y, row.zoom,
            color[1], color[2], color[3], opacity(0.94), content.font)
    end
end

return DismantleSector

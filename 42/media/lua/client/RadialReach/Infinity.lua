local Theme = require "RadialReach/Theme"
local Infinity = {}

-- Native bitmap fonts omit infinity. Keep rounded loops at a fixed size,
-- rather than stretching the symbol with the large aiming ammo font.
local WIDTH, HEIGHT, SEGMENTS = 14, 8, 32
local INFINITY_POINTS = {}
for index = 0, SEGMENTS do
    local angle = index / SEGMENTS * math.pi * 2
    INFINITY_POINTS[index + 1] = {
        WIDTH / 2 * (1 + math.cos(angle)),
        HEIGHT / 2 * (1 + math.sin(2 * angle)),
    }
end
function Infinity.draw(panel, x, y, side, opacity, fontHeight, color)
    local left = side > 0 and x or x - WIDTH
    local top = y + math.floor((fontHeight - HEIGHT) / 2)
    for pass = 1, 2 do
        local offset = pass == 1 and 1 or 0
        local tint = pass == 1 and Theme.dark0 or color
        local alpha = opacity * (pass == 1 and 0.95 or 1)
        for index = 1, #INFINITY_POINTS - 1 do
            local a, b = INFINITY_POINTS[index], INFINITY_POINTS[index + 1]
            local dx, dy = b[1] - a[1], b[2] - a[2]
            local length = math.sqrt(dx * dx + dy * dy)
            local nx, ny = -dy / length * 0.65, dx / length * 0.65
            panel:drawPolygon(nil,
                left + a[1] + nx + offset, top + a[2] + ny + offset,
                left + b[1] + nx + offset, top + b[2] + ny + offset,
                left + b[1] - nx + offset, top + b[2] - ny + offset,
                left + a[1] - nx + offset, top + a[2] - ny + offset,
                tint[1], tint[2], tint[3], alpha)
        end
    end
end

return Infinity

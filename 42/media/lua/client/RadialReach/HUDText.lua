local HUDText = { color = { 189 / 255, 184 / 255, 173 / 255 } }

function HUDText.draw(panel, value, x, y, color, alpha, alignRight)
    local draw = alignRight and panel.drawTextRight or panel.drawText
    -- Keep floating labels readable against bright terrain with a two-pass shadow.
    draw(panel, value, x + 2, y + 2, 0, 0, 0, alpha * 0.45, UIFont.Small)
    draw(panel, value, x + 1, y + 1, 0, 0, 0, alpha * 0.95, UIFont.Small)
    draw(panel, value, x, y, color[1], color[2], color[3], alpha, UIFont.Small)
end

return HUDText

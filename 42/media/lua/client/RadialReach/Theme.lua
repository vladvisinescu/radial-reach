-- Warm neutrals, sage selection, amber resources and soft red danger.
local function rgb(red, green, blue)
    return { red / 255, green / 255, blue / 255 }
end

return {
    dark0 = rgb(32, 32, 32),
    dark1 = rgb(40, 40, 40),
    dark2 = rgb(60, 56, 54),
    selection = rgb(52, 57, 48),
    light1 = rgb(235, 219, 178),
    light3 = rgb(189, 174, 147),
    gray = rgb(146, 131, 116),
    green = rgb(166, 173, 118),
    orange = rgb(229, 160, 75),
    red = rgb(224, 108, 95),
}

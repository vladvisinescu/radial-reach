-- Gruvbox dark palette: https://github.com/morhetz/gruvbox
local function rgb(red, green, blue)
    return { red / 255, green / 255, blue / 255 }
end

return {
    dark0 = rgb(40, 40, 40),
    dark1 = rgb(60, 56, 54),
    dark2 = rgb(80, 73, 69),
    selection = rgb(92, 96, 50),
    light1 = rgb(235, 219, 178),
    light2 = rgb(213, 196, 161),
    light3 = rgb(189, 174, 147),
    gray = rgb(146, 131, 116),
    red = rgb(251, 73, 52),
    green = rgb(184, 187, 38),
    yellow = rgb(250, 189, 47),
    blue = rgb(131, 165, 152),
    purple = rgb(211, 134, 155),
    aqua = rgb(142, 192, 124),
    orange = rgb(254, 128, 25),
}

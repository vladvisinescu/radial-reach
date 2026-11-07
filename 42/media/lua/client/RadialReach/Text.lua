local Text = {}

function Text.fit(value, width, measure)
    if measure(value) <= width then return value end
    if measure("…") > width then return "" end
    repeat
        -- Remove a complete UTF-8 character.
        local last = #value
        while last > 1 and value:byte(last) >= 128 and value:byte(last) < 192 do last = last - 1 end
        value = value:sub(1, last - 1)
    until value == "" or measure(value .. "…") <= width
    return value .. "…"
end

return Text

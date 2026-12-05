local root = (... and ... ~= "") and ... or "."
assert(loadfile(root .. "/tests/support.lua"))(root)
package.preload["ISUI/ISButtonPrompt"] = function() return true end
UIFont = { NewLarge = "large", NewMedium = "medium" }
getTextManager = function()
    return {
        getFontFromEnum = function(_, font)
            return { getLineHeight = function() return font == UIFont.NewLarge and 26 or 23 end }
        end,
        MeasureStringX = function(_, _, label) return 7 * #label end,
    }
end

local focus, hotbar
local screenWidth = 1280
getFocusForPlayer = function() return focus end
getPlayerScreenLeft = function() return 20 end
getPlayerScreenTop = function() return 50 end
getPlayerScreenWidth = function() return screenWidth end
getPlayerScreenHeight = function() return 800 end
getPlayerHotbar = function() return hotbar end

local vanillaGlyph = { getWidth = function() return 32 end, getHeight = function() return 32 end }
local hints = { { "X", "Interact" }, { "Y", "Inventory" }, { "LB", "Aim" },
    { "A", "Use" }, { "B", "Cancel" }, { "RB", "Sprint" } }
ISButtonPrompt = {
    prerender = function(panel)
        for i, hint in ipairs(hints) do
            local x, y = 16, 600 + 32 * i
            panel:drawTexture(panel["button" .. hint[1]], x, y, 0.9, 1, 1, 1)
            local draw = i <= 3 and panel.drawText or panel.drawTextRight
            draw(panel, hint[2], x + 40, y + 3, 0.8, 0.9, 1, 0.9, UIFont.NewLarge)
        end
        if panel.fail then error("native prompt error") end
        return "vanilla"
    end,
    getTopOf = function() return 738 end,
    drawTexture = function(self, glyph, x, y)
        self.icons[#self.icons + 1] = { glyph = glyph, x = x, y = y }
    end,
    drawText = function(self, label, x, y, r, g, b, alpha, font)
        self.labels[label] = { x = x, y = y, r = r, g = g, b = b, alpha = alpha, font = font }
    end,
}
ISButtonPrompt.drawTextRight = ISButtonPrompt.drawText

require("RadialReach/ControllerPrompts").install()
local setting = PZAPI.ModOptions.Dict.RadialReach.dict.CompactControllerPrompts
local panel = setmetatable({ player = 0, lmargin = 16, rmargin = 16 }, { __index = ISButtonPrompt })
for _, hint in ipairs(hints) do panel["button" .. hint[1]] = setmetatable({}, { __index = vanillaGlyph }) end
local function render()
    panel.icons, panel.labels = {}, {}
    assert(panel:prerender() == "vanilla")
end

-- Standalone Proton sessions report false for Steam Deck detection and may
-- have no saved value for this option on their first run with the new HUD.
render()
assert(#panel.icons == 6 and panel.icons[1].x == 36 and panel.icons[4].x == 1252,
    "standalone controller play must show the inline layout by default, anchored to both margins")
for i, hint in ipairs(hints) do
    local icon, label = panel.icons[i], panel.labels[hint[2]]
    assert(icon.glyph == panel["button" .. hint[1]] and icon.y == 806 and label.y == 810,
        "every native glyph and label must be drawn on the bottom row")
    assert(label.font == UIFont.NewMedium and label.r == 0.8 and label.g == 0.9 and label.b == 1 and label.alpha == 0.9,
        "the compact style must only change the label size and position")
end
assert(panel.icons[2].x > panel.icons[1].x and panel.icons[5].x < panel.icons[4].x, "both groups must grow inward")

hotbar = { isVisible = function() return true end, getX = function() return 200 end,
    getRight = function() return 1100 end, getY = function() return 800 end,
    getBottom = function() return 850 end }
render()
assert(panel.icons[1].y == 761 and panel.icons[6].y == 761, "the row must clear a visible overlapping hotbar")
hotbar = nil
screenWidth = 375
render()
assert(panel.labels.Sprint.font == UIFont.NewLarge and panel.icons[1].x == 16,
    "constrained viewports must keep the original layout rather than overlap or cut off labels")
screenWidth = 1280
focus = { overrideBPrompt = true }
render()
assert(panel.labels.Sprint.font == UIFont.NewLarge, "focused menu hints must keep their native appearance")
focus = nil
setting:setValue(false)
render()
assert(panel.labels.Sprint.font == UIFont.NewLarge, "the option must restore the native HUD on the next render")
setting:setValue(true)
panel.fail = true
assert(not pcall(ISButtonPrompt.prerender, panel) and rawget(panel, "drawTexture") == nil
    and rawget(panel, "drawText") == nil and rawget(panel, "drawTextRight") == nil,
    "temporary draw hooks must be restored even if the native render fails")
print("[KnoxDeck test] inline gameplay prompts on both sides, native glyphs and colors, hotbar clearance and menu isolation passed")

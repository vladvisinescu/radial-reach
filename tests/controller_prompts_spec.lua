local root = (... and ... ~= "") and ... or "."
assert(loadfile(root .. "/tests/support.lua"))(root)
package.preload["ISUI/ISButtonPrompt"] = function() return true end
PZAPI.ModOptions.load = function(self, legacyValue)
    self.Dict.RadialReach.dict.CompactControllerPrompts.value = legacyValue
end
UIFont = { NewLarge = "large", NewMedium = "medium", Small = "small" }
getTextManager = function()
    return {
        getFontFromEnum = function(_, font)
            return { getLineHeight = function() return font == UIFont.NewLarge and 26 or 23 end }
        end,
        getFontHeight = function() return 18 end,
        MeasureStringX = function(_, font, label) return (font == UIFont.Small and 5 or 7) * #label end,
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

local vanillaGlyph = { getWidth = function() return 32 end, getHeight = function() return 32 end,
    getFileNamePrefix = function(self) return self.style or "STEAMDECK" end }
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
        if panel.extraIcon then panel:drawTexture(panel.extraIcon, 0, 0, 1, 1, 1, 1) end
        if panel.fail then error("native prompt error") end
        return "vanilla"
    end,
    getTopOf = function() return 738 end,
    drawTexture = function(self, glyph, x, y)
        self.nativeIcons[#self.nativeIcons + 1] = { glyph = glyph, x = x, y = y }
    end,
    drawTextureScaledAspect = function(self, glyph, x, y)
        self.scaledIcons[#self.scaledIcons + 1] = { glyph = glyph, x = x, y = y }
    end,
    drawSubTexture = function(self, texture, _, _, _, _, x, y, w, h, alpha)
        self.slices[#self.slices + 1] = { texture = texture, x = x, y = y, w = w, h = h, alpha = alpha }
    end,
    drawRect = function(self, x, y, w, h, alpha)
        self.dividers[#self.dividers + 1] = { x = x, y = y, w = w, h = h, alpha = alpha }
    end,
    drawText = function(self, label, x, y, r, g, b, alpha, font)
        self.labels[label] = { x = x, y = y, r = r, g = g, b = b, alpha = alpha, font = font }
    end,
}
function ISButtonPrompt:drawTextRight(label, x, y, r, g, b, alpha, font)
    self:drawText(label, x - getTextManager():MeasureStringX(font, label), y, r, g, b, alpha, font)
end

require("RadialReach/ControllerPrompts").install()
local modOptions = PZAPI.ModOptions
local mode = modOptions.Dict.RadialReach.dict.CompactControllerPrompts
local layout = modOptions.Dict.RadialReach.dict.ControllerHintLayout
local weaponHUD = modOptions.Dict.RadialReach.dict.WeaponHUD
local panel = setmetatable({ player = 0, lmargin = 16, rmargin = 16 }, { __index = ISButtonPrompt })
for _, hint in ipairs(hints) do
    panel["button" .. hint[1]] = setmetatable({ suffix = hint[1] }, { __index = vanillaGlyph })
end
local function render()
    panel.nativeIcons, panel.scaledIcons, panel.labels, panel.slices, panel.dividers = {}, {}, {}, {}, {}
    assert(panel:prerender() == "vanilla")
end

local function assertLabelPadding(stacked)
    local leftEdge, rightEdge = 46, 1284
    for i, hint in ipairs(hints) do
        local label = panel.labels[hint[2]]
        local width = getTextManager():MeasureStringX(label.font, hint[2])
        local right = i > 3
        local cellWidth = 12 + (stacked and (right and 30 or 45) or width)
        local start = right and rightEdge - 36 - cellWidth or leftEdge + 36
        local leading = label.x - start
        local trailing = start + cellWidth - label.x - width
        if stacked then
            assert(math.abs(leading - trailing) <= 1, "stacked labels must center across the whole label column")
        else
            assert(leading == 6 and trailing == 6, "inline labels must have six pixels of padding on both sides")
            if right then rightEdge = start else leftEdge = start + cellWidth end
        end
    end
end

-- Standalone Proton sessions report false for Steam Deck detection.
render()
assert(#panel.slices == 18 and panel.slices[1].x == 46 and panel.slices[18].x + panel.slices[18].w == 1284,
    "the left box must align with the weapon icon rim and the right box with the native margin")
assert(#panel.nativeIcons == 0 and #panel.scaledIcons == 6 and #panel.dividers == 10,
    "each group must be one box with shared borders and an icon divider for every hint")
assert(panel.slices[1].alpha == 0.6 and panel.dividers[1].alpha == 0.2,
    "box frames and dividers must use the quieter treatment")
local hudColor = require("RadialReach/HUDText").color
for _, hint in ipairs(hints) do
    local glyph, label = panel.labels[hint[1]], panel.labels[hint[2]]
    assert(glyph.font == UIFont.Small and glyph.y == 812 and label.y == 812,
        "the Steam Deck glyphs and labels must sit inline")
    assert(label.font == UIFont.Small and label.r == hudColor[1] and label.g == hudColor[2]
        and label.b == hudColor[3] and label.alpha == 0.9,
        "boxed layouts must share the weapon readout's font and color")
end
assert(panel.labels.Y.x > panel.labels.X.x and panel.labels.B.x < panel.labels.A.x, "both inline groups must grow inward")
assertLabelPadding(false)

layout:setValue(2)
render()
assert(panel.slices[1].x == 46, "stacked mode must share the weapon HUD's left edge")
assert(panel.labels.LB.y < panel.labels.Y.y and panel.labels.Y.y < panel.labels.X.y
    and panel.labels.RB.y < panel.labels.B.y and panel.labels.B.y < panel.labels.A.y
    and panel.labels.Y.x == panel.labels.X.x and panel.labels.B.x == panel.labels.A.x,
    "stacked mode must align the icon columns on both sides")
assertLabelPadding(true)
layout:setValue(1)
weaponHUD:setValue(false)
render()
assert(panel.slices[1].x == 36, "disabling the weapon HUD must restore the native left margin")
weaponHUD:setValue(true)
panel.lmargin = 64
render()
assert(panel.slices[1].x == 84, "larger native split-screen margins must preserve clearance")
panel.lmargin = 16
panel.buttonA.style = "PS4"
render()
assert(not panel.labels.A and panel.scaledIcons[5].glyph == panel.buttonA,
    "PlayStation and unrecognized glyphs must keep the original controller symbols")
panel.buttonA.style = nil

hotbar = { isVisible = function() return true end, getX = function() return 200 end,
    getRight = function() return 1100 end, getY = function() return 800 end, getBottom = function() return 850 end }
render()
assert(panel.slices[1].y == 759 and panel.slices[10].y == 759, "both boxes must clear an overlapping hotbar")
hotbar = nil
screenWidth = 375
render()
assert(panel.labels.Interact.y > panel.labels.Inventory.y and #panel.slices == 18,
    "narrow views should use stacked boxes if the inline groups cannot fit")
screenWidth = 160
render()
assert(panel.labels.Sprint.font == UIFont.NewLarge and #panel.slices == 0,
    "if neither boxed layout fits, the native renderer must still supply the full labels")
screenWidth = 1280

mode:setValue(3)
panel.extraIcon = {}
render()
assert(next(panel.labels) == nil and #panel.nativeIcons == 1 and panel.nativeIcons[1].glyph == panel.extraIcon
    and #panel.slices == 0, "Hidden must suppress both groups while preserving unrelated native drawing")
panel.extraIcon = nil
focus = { overrideBPrompt = true }
render()
assert(panel.labels.Sprint.font == UIFont.NewLarge and #panel.nativeIcons == 6,
    "menu hints must still use native drawing even while gameplay hints are hidden")
focus = nil
mode:setValue(1)
render()
assert(panel.labels.Sprint.font == UIFont.NewLarge and #panel.nativeIcons == 6, "Vanilla must restore the native HUD")

modOptions:load(false)
assert(mode:getValue() == 1 and mode.value == nil, "a saved legacy off switch must migrate to Vanilla")
modOptions:load(true)
assert(mode:getValue() == 2 and mode.value == nil, "a saved legacy on switch must migrate to Boxed")
mode:setValue(3)
modOptions:load()
assert(mode:getValue() == 3, "loading a current dropdown selection must not reapply legacy preferences")

mode:setValue(2)
panel.fail = true
assert(not pcall(ISButtonPrompt.prerender, panel) and rawget(panel, "drawTexture") == nil
    and rawget(panel, "drawText") == nil and rawget(panel, "drawTextRight") == nil,
    "temporary draw hooks must be restored even if the native render fails")
print("[KnoxDeck test] vanilla, rounded inline and stacked boxes, hidden hints, menu isolation and preference migration passed")

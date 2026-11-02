local root = (... and ... ~= "") and ... or "."
assert(loadfile(root .. "/tests/support.lua"))(root)
local Breadcrumbs = require "RadialReach/Breadcrumbs"
UIFont = { Small = "Small" }
Joypad = { Texture = { AButton = "A", BButton = "B", YButton = "Y", RTrigger = "R2" } }
local fontHeight = 14
getTextManager = function() return {
    getFontHeight = function() return fontHeight end,
    MeasureStringX = function(_, _, text) return assert(utf8.len(text)) * fontHeight / 2 end,
} end
local center, radius = 270, 89.8 -- The actual 1280x800 wheel center disk.
local panel = { texts = {}, icons = {}, lines = {} }
local function inside(x, y)
    assert((x - center) ^ 2 + (y - center) ^ 2 <= radius ^ 2 + 0.001,
        "all content corners must stay within the circle")
end
function panel:drawRect(x, y, width, height, alpha)
    inside(x, y); inside(x, y + height)
    inside(x + width, y); inside(x + width, y + height)
    self.lines[#self.lines + 1] = { x = x, y = y, height = height, alpha = alpha }
end
function panel:drawTextZoomed(text, x, y, zoom, _, _, _, alpha)
    local width = getTextManager():MeasureStringX(UIFont.Small, text) * zoom
    inside(x, y); inside(x + width, y)
    inside(x, y + fontHeight * zoom); inside(x + width, y + fontHeight * zoom)
    self.texts[#self.texts + 1] = { value = text, x = x, y = y,
        width = width, height = fontHeight * zoom, alpha = alpha }
end
function panel:drawTextureScaledAspect(texture, x, y, width, height, alpha)
    inside(x, y); inside(x + width, y)
    inside(x, y + height); inside(x + width, y + height)
    self.icons[#self.icons + 1] = { texture = texture, alpha = alpha }
end
local function find(value)
    for _, text in ipairs(panel.texts) do if text.value == value then return text end end
end
local pages = { { title = "QUICK ACCESS" }, { title = "Nearby" }, { title = "Debug" },
    { title = "Vehicles" }, { title = "Doors" } }
local spec = { center = center, radius = radius, controller = true, canConfirm = true,
    opacity = function(alpha) return alpha end, label = "Unlock" }
Breadcrumbs.draw(panel, pages, spec)
assert(not find("QUICK ACCESS") and not find("Nearby") and find("… Debug"),
    "omit the implicit root and collapse ancestors before the last three pages")
local ancestor, current, action = find("Vehicles"), find("Doors"), find("Unlock")
assert(ancestor.height == 11 and current.height == 14 and current.alpha > ancestor.alpha)
assert(ancestor.x == current.x and current.x == action.x
    and math.abs(current.x - panel.lines[1].x - 6) < 0.001,
    "all rows must align six pixels from the vertical rail")
assert(not find("/") and find("Confirm") and find("Back") and #panel.icons == 2
    and panel.icons[1].texture == "R2" and panel.icons[2].texture == "B",
    "confirmation must show only the R2 glyph, with no A badge or separator")
assert(find("Confirm").height >= 16 and find("Back").height >= 16
    and find("Confirm").y >= center + 25 and find("Back").y >= center + 50,
    "nested controls must use larger text in the lower part of the center disk")
local line = panel.lines[1]
assert(math.abs((line.x - center) ^ 2 + (line.y - center) ^ 2 - radius ^ 2) < 0.001
    and math.abs(line.y + line.height / 2 - center) < 0.001,
    "both ends of the rail must touch the circle")
local seenCurrent = current.value
panel.texts, panel.icons = {}, {}
spec.label, spec.canConfirm = nil, false
Breadcrumbs.draw(panel, pages, spec)
assert(find(seenCurrent) and not find("Unlock") and panel.icons[1].alpha == 0.25,
    "neutral preserves ancestry and dims confirmation without implying execution")

-- Long localized labels, large configured fonts, status rows and seated engine
-- hints must all remain bounded; a trimmed UTF-8 label must remain valid text.
for _, height in ipairs({ 14, 20, 28 }) do
    fontHeight = height
    panel.texts, panel.icons = {}, {}
    local longPages = { { title = "ROOT" }, { title = string.rep("équipement日本語", 15) },
        { title = string.rep("Réparation", 15) }, { title = string.rep("Portière", 15) } }
    spec.label, spec.canConfirm, spec.engineHint = string.rep("Déverrouiller", 15), true, "Y: Start engine"
    spec.status = { first = { label = "Ammo", value = "12/30" }, second = { label = "Cond", value = "85%" } }
    Breadcrumbs.draw(panel, longPages, spec)
    assert(#panel.icons == 3 and find("Back"), "status rows must leave room for R2, Y and Back")
    assert(panel.texts[1].value:sub(-3) == "…" and utf8.len(panel.texts[1].value))
    for index, a in ipairs(panel.texts) do
        for other = index + 1, #panel.texts do
            local b = panel.texts[other]
            assert(a.y + a.height <= b.y + 0.001 or b.y + b.height <= a.y + 0.001
                or a.x + a.width <= b.x or b.x + b.width <= a.x,
                "the stack, action, status and shortcut text must not overlap")
        end
    end
end
fontHeight = 14
panel.texts, panel.icons = {}, {}
spec.controller, spec.engineHint, spec.status = false, nil, nil
Breadcrumbs.draw(panel, pages, spec)
assert(find("LMB: Confirm") and find("RMB: Back") and #panel.icons == 0,
    "mouse pages must use mouse hints rather than controller badges")
assert(find("LMB: Confirm").height >= 16 and find("LMB: Confirm").y >= center + 25,
    "mouse controls must share the larger, lowered hint layout")
panel.texts, panel.icons = {}, {}
Breadcrumbs.draw(panel, { { title = "ROOT" } }, spec)
assert(#panel.texts == 0 and #panel.icons == 0, "root suggestions retain their existing presentation")
spec.label = "Lock\nDoor"
Breadcrumbs.draw(panel, { { title = "ROOT" }, { title = "Seat\nFront" } }, spec)
assert(find("Lock Door") and find("Seat Front"),
    "native multiline labels must become a single bounded breadcrumb/action row")
print("[KnoxDeck test] persistent ancestry, chord endpoints, UTF-8/font bounds and shortcut/status layouts passed")

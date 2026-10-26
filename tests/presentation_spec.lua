local root = (... and ... ~= "") and ... or "."
assert(loadfile(root .. "/tests/support.lua"))(root)
local Motion = require "RadialReach/Motion"
local motion = {}
assert(Motion.openOpacity(motion, 0) == 1 and Motion.iconOffset(motion, 0) == 0)
Motion.open(motion, 0)
assert(Motion.openOpacity(motion, 0) == 0.65 and Motion.iconOffset(motion, 0) == 3,
    "opening must begin readable with only a tiny content offset")
assert(Motion.openOpacity(motion, 60) > 0.65 and Motion.openOpacity(motion, 60) < 1
    and Motion.iconOffset(motion, 60) == 1.5)
assert(Motion.openOpacity(motion, 120) == 1 and Motion.iconOffset(motion, 120) == 0
    and Motion.iconOffset(motion, 10000) == 0,
    "opening must settle completely without ongoing motion")
assert(Motion.pageOpacity(motion, 0) == 1)
Motion.page(motion, 100)
assert(Motion.iconOffset(motion, 100) == 3 and Motion.iconOffset(motion, 150) == 1.5
    and Motion.iconOffset(motion, 200) == 0,
    "navigation during opening must stay within three pixels and settle on time")
assert(Motion.pageOpacity(motion, 100) == 0.75
    and Motion.pageOpacity(motion, 150) > 0.75
    and Motion.pageOpacity(motion, 200) == 1,
    "page fades must finish in 100ms with no ongoing animation")
assert(next(Motion.selection(motion, 1, 200)) == nil)
assert(math.abs(Motion.selection(motion, 1, 240)[1] - 0.5) < 0.001)
assert(Motion.selection(motion, 1, 280)[1] == 1)
local previous = Motion.selection(motion, 2, 280)
assert(previous[1] == 1 and not previous[2])
local middle = Motion.selection(motion, 2, 320)
assert(middle[1] == 0.5 and middle[2] == 0.5,
    "selection tint must transfer smoothly without changing selection state")
assert(Motion.selection(motion, 2, 360)[2] == 1)
assert(next(Motion.selection(motion, nil, 361)) == nil,
    "neutral must clear selection visuals immediately")
Motion.page(motion, 400)
assert(motion.selected == nil and motion.from == nil)

getTexture = function(path) return { path = path } end
local Icons = require "RadialReach/Icons"
local Theme = require "RadialReach/Theme"
local panel, draws = {}, {}
function panel:drawRect(x, y, width, height, alpha, red, green, blue)
    draws[#draws + 1] = true
    assert(x >= 79 and y >= 79 and x + width <= 121 and y + height <= 121)
    assert(red == Theme.light1[1] and green == Theme.light1[2] and blue == Theme.light1[3] and alpha == 0.65)
end
function panel:drawPolygon(_, ...)
    local values = {...}
    draws[#draws + 1] = true
    for i = 1, 8 do assert(values[i] >= 79 and values[i] <= 121) end
    assert(values[9] == Theme.light1[1] and values[10] == Theme.light1[2]
        and values[11] == Theme.light1[3] and values[12] == 0.65)
end
function panel:drawTextureScaledAspect(texture, x, y, width, height, alpha, red, green, blue)
    if texture.path == "media/textures/RadialReach/VehicleKey.png"
        or texture.path == "media/textures/RadialReach/EssentialsMultitool.png"
        or texture.path == "media/textures/RadialReach/ZomBoyDevice.png" then
        draws[#draws + 1] = true
        assert(x == 79 and y == 79 and width == 42 and height == 42)
        assert(red == 1 and green == 1 and blue == 1 and alpha == 0.65,
            "Painted shortcuts must preserve their native colors inside the same icon canvas")
    else
        self:drawRect(x, y, width, height, alpha, red, green, blue)
    end
end
for _, kind in ipairs({ "food", "context", "vehicle", "more", "essentials", "firstaid", "reload", "smoke", "zomboy" }) do
    draws = {}
    assert(Icons.draw(panel, kind, 100, 100, 42, Theme.light1, 0.65) and #draws > 0,
        "all category and navigation icons must share a centered 42px canvas")
end
assert(Icons.kind({category = "food", texture = {}}) == "food")
assert(Icons.kind({action = "zomboy", label = "Zom-Boy"}) == "zomboy")
for _, kind in ipairs({ "vehicle", "essentials", "zomboy" }) do
    assert(Icons.isPainted(kind), "approved painted shortcuts must share vehicle opacity")
end
assert(not Icons.isPainted("firstaid"), "existing monochrome symbols must retain their quiet opacity")
assert(Icons.kind({children = {{}}, label = "More actions", navigation = "more"}) == "more")
assert(Icons.kind({children = {{}}, label = "Gardening"}) == nil,
    "text-only context categories must keep their identifying names")
assert(Icons.kind({children = {{}}, label = "Craft", texture = {}}) == nil,
    "native submenu icons must not be replaced with a generic navigation symbol")
assert(Icons.kind({action = "food", item = {}, texture = {}}) == nil,
    "actual food and equipment entries must retain their native item textures")
assert(Icons.kind({category = "optionalModCategory", texture = {}}) == nil,
    "unknown categories must fall back to the native icon or label")
local normalGetTexture = getTexture
getTexture = function() return nil end
package.loaded["RadialReach/Icons"] = nil
local fallback = require "RadialReach/Icons"
for _, kind in ipairs({ "vehicle", "essentials", "zomboy" }) do
    draws = {}
    assert(not fallback.isPainted(kind) and fallback.draw(panel, kind, 100, 100, 42, Theme.light1, 0.65)
        and #draws > 0, "missing textures must preserve readable bounded category fallbacks")
end
getTexture = normalGetTexture
print("[RadialReach test] finite presentation transitions and shared category icons passed")

local root = (... and ... ~= "") and ... or "."
assert(loadfile(root .. "/tests/support.lua"))(root)
getTexture = function(path) return { path = path } end
local Icons = require "RadialReach/Icons"
local Theme = require "RadialReach/Theme"
local Providers = require "RadialReach/Providers"
for _, entry in ipairs({
    {label = "More vehicle actions", children = {{}}},
    {action = "vehicle"}, {action = "context"}, {action = "essentials"},
    {action = "foodMenu"}, {action = "foodPortions"}, {action = "reload"},
    {action = "firstaid"}, {action = "extensionRoot"}, {action = "extensionMenu"},
}) do
    assert(Providers.opensMenu(entry) and Icons.kind(entry) ~= "more",
        "opening a submenu must not imply overflow styling")
end
for _, label in ipairs({"More vehicle actions", "More actions", "More items", "More extensions"}) do
    assert(Icons.kind({label = label, navigation = "more", category = "vehicle", texture = {}}) == "more",
        "explicit overflow must take priority over category artwork and textures")
end
for _, entry in ipairs({{action = "equipment"}, {action = "food"}, {action = "smoke"},
    {action = "sidebar"}, {enabled = false, slot = 1}}) do
    assert(not Providers.opensMenu(entry), "direct actions and empty slots must retain their presentation")
end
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
local native = { path = "provider-native" }
assert(Icons.suggestionTexture({kind = "extension", entry = {texture = native}}) == native,
    "suggestions must preserve provider-supplied action artwork")
assert(Icons.suggestionTexture({kind = "rvExit"}).path == "media/textures/rvInteriorExit.png")
assert(Icons.suggestionTexture({kind = "rvEnter"}).path == "media/textures/rvInteriorEnter.png")
assert(Icons.suggestionTexture({kind = "rvRoomLight"}).path == "Item_LightBulb")
assert(Icons.suggestionTexture({kind = "shortcutChoices", choices = {{kind = "dismantle"}}}).path == "Item_Hammer")
local dismantle = {kind = "dismantle", entry = {texture = native}}
assert(Icons.suggestionTexture(dismantle) == native, "a single target shows its icon")
assert(Icons.suggestionTexture({kind = "shortcutChoices", choices = {
    dismantle, {kind = "dismantle"}}}).path == "Item_Hammer", "a dismantle chooser represents the action")
assert(not Icons.suggestionTexture({kind = "shortcutChoices", choices = {
    {kind = "dismantle"}, {kind = "toggleLight"}}}), "mixed choosers must use the generic list symbol")
assert(not Icons.suggestionTexture({kind = "unknown"}), "unknown suggestions must use the list fallback")
local normalGetTexture = getTexture
getTexture = function() return nil end
package.loaded["RadialReach/Icons"] = nil
local fallback = require "RadialReach/Icons"
for _, kind in ipairs({ "vehicle", "essentials", "zomboy" }) do
    draws = {}
    assert(not fallback.isPainted(kind) and fallback.draw(panel, kind, 100, 100, 42, Theme.light1, 0.65)
        and #draws > 0, "missing textures must preserve readable bounded category fallbacks")
end
assert(not fallback.suggestionTexture({kind = "rvExit"}), "missing native artwork must allow the list fallback")
getTexture = function(path)
    if path == "media/textures/rvInteriorExit.png" or path == "media/textures/rvInteriorEnter.png" then return nil end
    return normalGetTexture(path)
end
package.loaded["RadialReach/Icons"] = nil
local olderRV = require "RadialReach/Icons"
assert(olderRV.suggestionTexture({kind = "rvExit"}).path == "media/ui/vehicles/vehicle_exit.png")
assert(olderRV.suggestionTexture({kind = "rvEnter"}).path == "media/ui/vehicles/vehicle_changeseats.png")
getTexture = normalGetTexture
print("[RadialReach test] shared category icons passed")

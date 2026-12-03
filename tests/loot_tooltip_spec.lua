local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local nails = F.item("Base.Nails")
local bag = F.item("Base.Bag", "InventoryContainer", "Bag")
bag.name = "Backpack"
bag.inventory = F.container({ F.item("Base.Nails"), F.item("Base.Nails") })
local player = F.player(0, { nails, bag }, { bag })
local loot = F.data[0].lootInventory.inventoryPane
loot.player = 0
UIFont = { Small = "Small" }
ISContextMenu = {}
getTextManager = function() return {
    getFontHeight = function(_, font) assert(font == "NativeTooltip"); return 12 end,
    MeasureStringX = function(_, _, text) return #text * 6 end,
} end
getCore = function() return {
    getScreenWidth = function() return 1280 end,
    getScreenHeight = function() return 800 end,
} end
local nativeCalls, nativeWidth = 0, 120
-- Follow native ISToolTipInv's measure -> position -> background -> item order.
function ISToolTipInv:render()
    nativeCalls = nativeCalls + 1
    if ISContextMenu.instance and ISContextMenu.instance.visibleCheck then return end
    self.tooltip:setX(1210)
    self.tooltip:setY(700)
    self:setX(1210)
    self:setY(700)
    self:setWidth(nativeWidth)
    self:setHeight(80)
    if self.throw then error("native failure") end
    self:drawRect(0, 0, self.width, self.height, 0.5, 0, 0, 0)
    self:drawRectBorder(0, 0, self.width, self.height)
    self.nativeItemX, self.nativeItemY = self.tooltip:getX(), self.tooltip:getY()
    return "NATIVE"
end
local LootTooltip = require "RadialReach/LootTooltip"
local rows = LootTooltip.rows(player, nails, F.now)
assert(#rows == 1 and rows[1].text == "Carried: 3 (Backpack 2, Inventory 1)")
local other = LootTooltip.rows(player, F.item("Other.Nails"), F.now)
assert(#other == 1 and other[1].text == "Carried: 0",
    "same-named other types must never inherit a carried count")
local singleLocation = LootTooltip.rows(player, bag, F.now)
assert(singleLocation[1].text == "Carried: 1 (Inventory)",
    "single-location summaries must avoid repeating the same count")
local scans = F.scans
LootTooltip.install()
local wrapped = ISToolTipInv.render
LootTooltip.install()
assert(wrapped == ISToolTipInv.render)
local panel = setmetatable({ item = nails, owner = loot, followMouse = true, tooltip = {} },
    { __index = ISToolTipInv })
function panel.tooltip:getFont() return "NativeTooltip" end
for _, target in ipairs({panel, panel.tooltip}) do
    function target:setX(value) self.x = value end
    function target:setY(value) self.y = value end
    function target:getX() return self.x end
    function target:getY() return self.y end
    function target:setWidth(value) self.width = value end
    function target:setHeight(value) self.height = value end
end
function panel:drawRect(x, y, width, height)
    if x == 0 then self.backgroundWidth, self.backgroundHeight = width, height end
end
function panel:drawRectBorder(_, _, width, height)
    self.borderWidth, self.borderHeight = width, height
end
function panel:setStencilRect() end
function panel:clearStencilRect() end
function panel:drawText(text, x, y, red, green, blue, alpha, font)
    self.texts = self.texts or {}
    self.texts[#self.texts + 1] = text
    assert(x == 8 and y >= 75 and y + 12 <= self.height - 5)
    assert(red == 1 and green == 1 and blue == 1 and alpha == 1 and font == "NativeTooltip",
        "carried text must match the native tooltip font and ordinary white text")
end
local ownDraw = panel.drawRect
assert(panel:render() == "NATIVE" and panel.drawRect == ownDraw)
assert(panel.texts[1] == "Carried: 3" and panel.backgroundHeight == panel.borderHeight
    and panel.backgroundHeight == 116 and panel.borderWidth == 120,
    "counts must live inside the extended native tooltip background and border")
assert(panel.x + panel.width < 1280 and panel.y + panel.height < 800
    and panel.nativeItemX == panel.x and panel.nativeItemY == panel.y,
    "screen-edge clamping must move native content together with its footer")
assert(panel:render() == "NATIVE" and panel.height == 116 and F.scans == scans,
    "repeated tooltip rendering must reuse the cache and never accumulate height")
nativeWidth = 280
panel.texts = {}
panel:render()
assert(#panel.texts == 1 and panel.texts[1] == rows[1].text and panel.height == 92
    and panel.width == nativeWidth,
    "a fitting summary must use one native-spaced line without widening the tooltip")
nativeWidth = 120
ISContextMenu.instance = { visibleCheck = true }
panel.texts = {}
panel:render()
assert(#panel.texts == 0 and panel.drawRect == ownDraw)
ISContextMenu.instance = nil
panel.owner = F.data[0].playerInventory.inventoryPane
panel.texts = {}
panel:render()
assert(#panel.texts == 0 and panel.height == 80, "only loot tooltips gain the carried footer")
local getFixturePlayerData = getPlayerData
function getPlayerData(id)
    assert(type(id) == "number", "vanilla getPlayerData requires a numeric player ID")
    return getFixturePlayerData(id)
end
panel.owner = { player = "attachment" }
assert(panel:render() == "NATIVE" and #panel.texts == 0 and panel.height == 80,
    "tooltips from other panels must still render when their player field is nonnumeric")
panel.owner, panel.throw = loot, true
assert(not pcall(panel.render, panel) and panel.drawRect == ownDraw,
    "native render failures must restore the instance drawing method")
assert(nativeCalls >= 5)
print("[RadialReach test] compact native carried tooltip, cache reuse and screen bounds passed")

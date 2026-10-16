local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Theme = require "RadialReach/Theme"
local nails = F.item("Base.Nails")
local other = F.item("Other.Nails")
function nails:isFavorite() return self.favorite end
local bag = F.item("Base.Bag", "InventoryContainer", "Bag")
bag.inventory = F.container({ nails })
local player = F.player(0, { bag })
local dots, texts = {}, {}
ISInventoryPane = {}
function ISInventoryPane:refreshContainer() return "REFRESH" end
function ISInventoryPane:drawRect(x, y, width, height, alpha, red, green, blue)
    dots[#dots + 1] = { x = x, y = y, width = width, height = height, color = {red, green, blue} }
end
function ISInventoryPane:drawText(text, x, y, ...)
    texts[#texts + 1] = {text = text, x = x, y = y, args = {...}}
    return "TEXT"
end
function ISInventoryPane:renderdetails(dragged)
    if self.throw then error("native failure") end
    -- Includes a separator and a same-named item with a different full type.
    self.items = { {type = "separator"}, {items = {nails}}, {items = {other}} }
    local padding = self.padding or 8
    local x = self.column2 + padding
    if self.padding and nails.favorite then x = x + math.floor(self.fontHgt * 0.5) + 2 end
    self:drawText("Header", self.column2 + padding, self.headerHgt + 2, 1, 1, 1, 1)
    self:drawText("Nai...", x, self.headerHgt + self.itemHgt + 2, 0.7, 0.8, 0.9, 0.6)
    self:drawText("Category", self.column3 + padding, self.headerHgt + self.itemHgt + 2, 1, 1, 1, 1)
    self:drawText("Nails", self.column2 + padding, self.headerHgt + self.itemHgt * 2 + 2, 1, 1, 1, 1)
    if self.throwAfterDraw then error("native failure after drawing") end
    return "DETAILS"
end
local LootDots = require "RadialReach/LootDots"
LootDots.install()
local render = ISInventoryPane.renderdetails
LootDots.install()
assert(ISInventoryPane.renderdetails == render, "install must remain idempotent")
local loot = setmetatable({ player = 0, column2 = 40, column3 = 190,
    headerHgt = 0, itemHgt = 22, fontHgt = 16 }, {__index = ISInventoryPane})
F.data[0].lootInventory.inventoryPane = loot
for _, variant in ipairs({ "vanilla", "CleanUI", "CleanUI favorite" }) do
    loot.padding = variant ~= "vanilla" and 3 or nil
    nails.favorite = variant == "CleanUI favorite"
    dots, texts = {}, {}
    assert(loot:renderdetails(false) == "DETAILS")
    assert(#dots == 1, variant .. " must annotate exactly the carried item row")
    assert(dots[1].x == loot.column2 + (loot.padding or 8) - 6
        and dots[1].color[1] == Theme.green[1]
        and dots[1].y == loot.itemHgt + 2 + loot.fontHgt / 2 - 1.5,
        "dot must follow the row and stay before the name or favorite star")
    assert(texts[2].text == "Nai..." and texts[2].args[1] == 0.7
        and texts[2].args[4] == 0.6,
        "truncated names and native colors must pass through unchanged")
end
local scans = F.scans
for _ = 1, 50 do loot:renderdetails(false) end
assert(F.scans == scans, "rendering must reuse the on-demand index")
local before = #dots
loot:renderdetails(true)
assert(#dots == before, "dragged overlays must remain unannotated")
local own = setmetatable({ player = 0, column2 = 40, column3 = 190,
    headerHgt = 0, itemHgt = 22, fontHgt = 16, padding = 3 }, {__index = ISInventoryPane})
own:renderdetails(false)
assert(#dots == before, "own inventory must remain unannotated")
loot.throwAfterDraw = true
assert(not pcall(loot.renderdetails, loot, false) and not loot.radialReachTypes,
    "native failure must clear the render-only carried index reference")
print("[RadialReach test] vanilla/CleanUI loot dots, favorites and native text preservation passed")

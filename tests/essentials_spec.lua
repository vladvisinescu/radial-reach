local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Essentials = require "RadialReach/Essentials"
local Inventory = require "RadialReach/Inventory"
local apple = F.item("Base.Apple", "Food")
local cigarette = F.item("Base.CigaretteSingle", "Food")
cigarette.hunger, cigarette.tags, cigarette.required = 0, { smokable = true }, { "Lighter" }
local lighter = F.item("Base.Lighter")
local bandage = F.item("Base.Bandage")
local gun = F.item("Base.Pistol", "HandWeapon")
gun.ranged, gun.maxAmmo, gun.ammoType = true, 15, "Base.Bullets9mm"
local bullet = F.item("Base.Bullets9mm")
local bag = F.item("Base.Bag")
bag.inventory = F.container({ cigarette, lighter, bandage })
local player = F.player(0, { apple, gun, bullet, bag })
player.primary = gun
local wound = { injured = true }
function wound:HasInjury() return self.injured end
function wound:bandaged() return false end
function wound:stitched() return false end
function wound:getSplintFactor() return 0 end
function wound:getType() return "Left hand" end
player.bodyParts = { wound }
BodyPartType = { getDisplayName = function(part) return part end }
local calls = { eat = {}, reload = 0, treat = 0 }
ISInventoryPaneContextMenu = {
    eatItem = function(...) calls.eat[#calls.eat + 1] = { ... } end,
    doReloadMenuForWeapon = function(current, item, menu)
        assert(current == player and item == gun)
        local option = menu:addOption("Native gun action", current, function() end, item)
        option.notAvailable = gun.noNativeAction
    end,
}
ISReloadWeaponAction.BeginAutomaticReload = function(current, item)
    assert(current == player and item == gun)
    calls.reload = calls.reload + 1
end
local originalGet = function() error("no real context menu should be opened") end
ISContextMenu.get = originalGet
local treatment = function(handler, empty, itemType)
    assert(handler.bodyPart == wound and handler.panel.character == player
        and empty == nil and itemType == "Base.Bandage",
        "native handler identity, patient and nil argument positions must survive dispatch")
    calls.treat = calls.treat + 1
end
ISHealthPanel.doBodyPartContextMenu = function(panel, part)
    local menu = ISContextMenu.get()
    assert(not menu:getIsVisible(), "medical collection must not give focus to a context menu")
    local handler = { panel = panel, bodyPart = part, Type = "HApplyBandage", supplies = false }
    function handler:checkItem(item) if item == bandage then self.supplies = true end end
    panel:checkItems({ handler })
    if handler.supplies and part:HasInjury() then
        local category = menu:addOption("Bandage")
        local sub = menu:getNew(menu)
        menu:addSubMenu(category, sub)
        sub:addOption("Clean bandage", handler, treatment, nil, "Base.Bandage").itemForTexture = bandage
    end
    local cheat = menu:addOption("Cheat")
    local cheatMenu = menu:getNew(menu)
    menu:addSubMenu(cheat, cheatMenu)
    cheatMenu:addOption("Heal everything", nil, function() error("medical cheats must be excluded") end)
end

local function entries(entry) return Essentials.entries(player, entry, 100) end
local function page() return entries({ action = "essentials" }) end
local main = page()
assert(#main == 4 and main[1].action == "firstaid" and main[2].action == "reload"
    and main[3].action == "foodMenu" and main[4].action == "smoke",
    "one Essentials page must expose all four choices in stable positions")
assert(main[4].enabled and not main[4].children and main[4].item == cigarette,
    "smoking must be a direct action and find cigarettes and ignition in bags")
assert(#calls.eat == 0 and calls.reload == 0 and calls.treat == 0,
    "opening menus must not perform actions")
assert(Essentials.available(player, main[4], 100))
Essentials.execute(player, main[4])
assert(#calls.eat == 1 and calls.eat[1][1] == cigarette and calls.eat[1][2] == 1
    and calls.eat[1][5] == nil, "one Smoke confirmation must use one native full-cigarette action")
lighter.uses = 0
assert(not page()[4].enabled and not Essentials.available(player, main[4], 100))
Essentials.execute(player, main[4])
assert(#calls.eat == 1, "an exhausted ignition source must block dispatch as well as menu availability")
lighter.uses = 1
table.remove(bag.inventory.values, 2)
assert(not page()[4].enabled and not Essentials.available(player, main[4], 100),
    "dropping the lighter while the wheel is open must invalidate smoking")
table.insert(bag.inventory.values, lighter)
assert(page()[4].enabled)
table.remove(bag.inventory.values, 1)
Essentials.execute(player, main[4])
assert(not page()[4].enabled and #calls.eat == 1, "a dropped cigarette must never dispatch")
table.insert(bag.inventory.values, cigarette)
player.foodEaten = 3
assert(page()[4].enabled and Essentials.available(player, main[4], 100),
    "smoking must not inherit the food-fullness gate")
player.foodEaten = 0

local foods = entries(main[3])
assert(#foods == 1 and foods[1].item == apple, "smokables must stay out of the Food submenu")
local portions = entries(foods[1])
assert(#portions == 3 and portions[2].portion == 0.5 and portions[3].portion == 0.25)
Essentials.execute(player, portions[2])
assert(#calls.eat == 2 and calls.eat[2][1] == apple and calls.eat[2][2] == 0.5
    and calls.eat[2][5] == 50, "half portions must preserve native portion and recipe-percentage arguments")
apple.hunger = -0.01
assert(not Essentials.available(player, portions[2], 100),
    "a portion that is no longer large enough must reject stale confirmation")
apple.hunger = -0.1
player.foodEaten = 3
assert(not Essentials.available(player, portions[1], 100) and #entries(main[3]) == 0
    and not page()[3].enabled, "a too-full player must not see food that cannot currently be eaten")
player.foodEaten = 0

local carried = player.inventory.values
local meat = F.item("Base.Steak", "Food")
meat.cookable, meat.dangerousUncooked = true, true
bag.inventory.values[#bag.inventory.values + 1] = meat
assert(#entries(main[3]) == 1, "raw meat in bags must be hidden while ready-to-eat fruit stays visible")
meat.cooked = true
assert(#entries(main[3]) == 2, "cooking carried food must make it available on the next menu build")
local meatPortion = entries({ action = "foodPortions", item = meat })[1]
assert(meatPortion and Essentials.available(player, meatPortion, 100))
for _, flags in ipairs({ { cooked = false }, { burnt = true }, { rotten = true }, { knownPoison = true } }) do
    meat.cooked, meat.burnt, meat.rotten, meat.knownPoison = true, false, false, false
    for key, value in pairs(flags) do meat[key] = value end
    assert(#entries(main[3]) == 1 and #entries({ action = "foodPortions", item = meat }) == 0,
        "ineligible food must be omitted from item and portion menus")
    local before = #calls.eat
    Essentials.execute(player, meatPortion)
    assert(not Essentials.available(player, meatPortion, 100) and #calls.eat == before,
        "food becoming ineligible while the wheel is open must never dispatch")
end
meat.cooked, meat.burnt, meat.rotten, meat.knownPoison = false, false, false, false
player.inventory.values = { meat }
assert(not page()[3].enabled and #entries(main[3]) == 0,
    "carrying only raw food must leave Food empty and dim")
meat.dangerousUncooked = false
assert(#entries(main[3]) == 0, "uncooked cooking ingredients must be hidden even without a danger flag")
meat.cookable, meat.dangerousUncooked = false, true
assert(#entries(main[3]) == 0, "the native dangerous-uncooked flag must also prevent eating")
meat.cooked = true
assert(page()[3].enabled and #entries(main[3]) == 1)
meat.required = { "MissingUtensil" }
assert(not page()[3].enabled and #entries(main[3]) == 0,
    "food missing its required carried item must be hidden")
player.inventory.values = carried
table.remove(bag.inventory.values)

local reload = entries(main[2])
assert(reload[1].label == "Reload" and reload[1].nativeCommand == ISReloadWeaponAction.BeginAutomaticReload)
Essentials.execute(player, reload[1])
assert(calls.reload == 1, "Reload must use the native automatic reload action")
player.primary = nil
assert(not page()[2].enabled and not Essentials.available(player, reload[1], 100))
Essentials.execute(player, reload[1])
assert(calls.reload == 1, "switching held weapons must invalidate an already-open reload choice")
player.primary = gun
table.remove(player.inventory.values, 3)
assert(not Essentials.available(player, reload[1], 100), "losing compatible ammo must invalidate Reload")
table.insert(player.inventory.values, bullet)
gun.ammo = gun.maxAmmo
assert(not Essentials.available(player, reload[1], 100), "a full gun must not offer automatic reload")
gun.ammo = 0
gun.noNativeAction = true
assert(not entries(main[2])[2].enabled, "disabled native gun choices must remain disabled")
gun.noNativeAction = false
gun.magazineType = "Base.Magazine"
assert(entries(main[2])[1].label ~= "Reload", "a magazine gun needs a magazine before automatic reload")
gun.bestMagazine = F.item("Base.Magazine")
gun.bestMagazine.ammo = 5
assert(entries(main[2])[1].label == "Reload", "a loaded spare magazine permits native automatic reload")
gun.bestMagazine, gun.magazineType = nil, nil

local parts = entries(main[1])
assert(ISContextMenu.get == originalGet and #parts == 1 and parts[1].label == "Left hand"
    and #parts[1].children == 1 and parts[1].children[1].label == "Bandage",
    "medical options must stay inside the wheel and exclude cheat branches")
local medical = parts[1].children[1].children[1]
assert(Essentials.available(player, medical, 100))
Essentials.execute(player, medical)
assert(calls.treat == 1 and ISContextMenu.get == originalGet)
wound.injured = false
assert(not page()[1].enabled and not Essentials.available(player, medical, 100),
    "a healed body part must invalidate the native treatment choice")
wound.injured = true
table.remove(bag.inventory.values, 1) -- Bandage
Essentials.execute(player, medical)
assert(calls.treat == 1, "medical confirmation must recheck carried supplies")
ISHealthPanel.doBodyPartContextMenu = function() error("native builder failed") end
local originalPrint, logged = print, nil
print = function(message) logged = message end
local failed = entries(main[1])
print = originalPrint
assert(#failed == 0 and ISContextMenu.get == originalGet and logged:find("native builder failed", 1, true),
    "failed medical collection must restore the native context-menu hook")

local many = {}
for index = 1, 18 do many[index] = F.item("Base.Food" .. index, "Food") end
player.inventory.values = many
local paged = entries(main[3])
assert(#paged == 8 and paged[8].navigation == "more" and #paged[8].children == 8,
    "large food inventories must paginate while the Essentials page stays at four choices")
player.vehicle = {}
assert(#entries({ action = "essentials" }) == 0 and not Essentials.available(player, portions[1], 100))
player.vehicle, player.dead = nil, true
assert(not Essentials.available(player, main[4], 100))
assert(Inventory.states[0], "inventory access must remain on demand")
print("[RadialReach test] Essentials menus, native medical/reload actions, portions and smoking gates passed")

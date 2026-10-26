require "ISUI/ISInventoryPaneContextMenu"
require "ISUI/ISContextMenu"
require "XpSystem/ISUI/ISHealthPanel"
require "TimedActions/ISReloadWeaponAction"
local Inventory = require "RadialReach/Inventory"
local Essentials = {}
local menus = { essentials = true, firstaid = true, reload = true,
    foodMenu = true, foodPortions = true }

-- A data-only receiver for the installed B42 menu builders. No native menu is
-- displayed, registered with the UI manager, or given controller focus.
local function menu()
    local result = { options = {} }
    function result:addOption(name, target, command, ...)
        local option = { name = name, target = target, onSelect = command, args = { ... } }
        self.options[#self.options + 1] = option
        return option
    end
    function result:getNew() return menu() end
    function result:addSubMenu(option, child) option.child = child end
    function result:isEmpty() return #self.options == 0 end
    function result:setVisible() end
    function result:getIsVisible() return false end
    return result
end

local function pages(entries, title)
    if #entries <= 8 then return entries end
    local first, rest = {}, {}
    for index = 1, 7 do first[index] = entries[index] end
    for index = 8, #entries do rest[#rest + 1] = entries[index] end
    first[8] = { label = "More " .. title, navigation = "more", children = pages(rest, title) }
    return first
end

local function sortedItems(state, predicate)
    local result = {}
    for item in pairs(state.items) do
        if predicate(item) then result[#result + 1] = item end
    end
    table.sort(result, function(left, right)
        if left:getDisplayName() ~= right:getDisplayName() then
            return left:getDisplayName() < right:getDisplayName()
        end
        return tostring(left:getID()) < tostring(right:getID())
    end)
    return result
end

local function requiredItem(state, item)
    local types = item:getRequireInHandOrInventory()
    if not types then return true end
    for index = 0, types:size() - 1 do
        local fullType = moduleDotType(item:getModule(), types:get(index))
        for candidate in pairs(state.items) do
            if candidate:getFullType() == fullType and candidate:getCurrentUsesFloat() > 0 then return true end
        end
    end
    return false
end

local function openingRecipe(player, item)
    local name = item:getOpeningRecipe()
    if not name then return nil end
    local recipe = getScriptManager():getCraftRecipe(name)
    if not recipe then return nil end
    local logic = HandcraftLogic.new(player, nil, nil)
    logic:setContainers(ISInventoryPaneContextMenu.getContainers(player))
    logic:setRecipeFromContextClick(recipe, item)
    return logic:canPerformCurrentRecipe() and recipe or nil
end

local function canEat(player, state, item)
    if not state.items[item] or not instanceof(item, "Food") or item:getHungerChange() >= 0
        or ((item:isIsCookable() or item:isbDangerousUncooked()) and not item:isCooked())
        or item:isBurnt() or item:isRotten() or player:isKnownPoison(item)
        or player:getMoodles():getMoodleLevel(MoodleType.FOOD_EATEN) >= 3
        or not requiredItem(state, item) then return false end
    return not item:getScriptItem():isCantEat() or openingRecipe(player, item) ~= nil
end

local function edibleItems(player, state)
    return sortedItems(state, function(item) return canEat(player, state, item) end)
end

local function portions(player, state, item)
    if not canEat(player, state, item) then return {} end
    local recipe = openingRecipe(player, item)
    local base = math.abs(item:getBaseHunger() * 100) + 0.001
    local hunger = math.abs(item:getHungerChange() * 100) + 0.001
    local result = {}
    for _, choice in ipairs({ { "ContextMenu_Eat_All", 1 },
        { "ContextMenu_Eat_Half", 0.5 }, { "ContextMenu_Eat_Quarter", 0.25 } }) do
        local amount = choice[2]
        if amount == 1 or recipe or (hunger >= (amount == 0.5 and 2 or 4) and hunger >= base * amount) then
            result[#result + 1] = { label = getText(choice[1]), action = "food", item = item,
                portion = amount, texture = item:getTex() }
        end
    end
    return result
end

local function smokeItem(state)
    local candidates = sortedItems(state, function(item)
        return instanceof(item, "Food") and item:hasTag(ItemTag.SMOKABLE)
            and not item:getScriptItem():isCantEat() and item:getRequireInHandOrInventory() ~= nil
            and requiredItem(state, item)
    end)
    return candidates[1]
end

local function heldGun(player)
    local item = player:getPrimaryHandItem()
    return item and instanceof(item, "HandWeapon") and item:isRanged() and not item:isBroken() and item or nil
end

local function needsCare(part)
    return part:HasInjury() or part:bandaged() or part:stitched() or part:getSplintFactor() > 0
end

local function canReload(state, gun, player)
    if ISReloadWeaponAction.disableReloading or gun:getCurrentAmmoCount() >= gun:getMaxAmmo()
        or not gun:getAmmoType() then return false end
    local bullets = (state.types[gun:getAmmoType():getItemKey()] or 0) > 0
    if not gun:getMagazineType() then return bullets and not gun:isJammed() end
    local magazine = gun:getBestMagazine(player)
    if gun:isContainsClip() then return bullets or (magazine and magazine:getCurrentAmmoCount() > 0) or false end
    return magazine and (bullets or magazine:getCurrentAmmoCount() > 0) or false
end

local function healthMenu(player, state, bodyPart)
    local result = menu()
    -- B42 keeps its treatment handlers local to ISHealthPanel. Ask that native
    -- builder to populate an invisible receiver, using carried supplies only.
    local panel = setmetatable({ character = player, getAbsoluteX = function() return 0 end,
        getAbsoluteY = function() return 0 end, checkItems = function(_, handlers)
            for _, item in ipairs(sortedItems(state, function() return true end)) do
                for _, handler in ipairs(handlers) do handler:checkItem(item) end
            end
        end }, { __index = ISHealthPanel })
    local get = ISContextMenu.get
    ISContextMenu.get = function() return result end
    local ok, message = pcall(ISHealthPanel.doBodyPartContextMenu, panel, bodyPart, 0, 0)
    ISContextMenu.get = get
    if not ok then error(message) end
    return result
end

local function nativeMenu(player, state, kind, item, bodyPart)
    local ok, result = pcall(function()
        if kind == "health" then return healthMenu(player, state, bodyPart) end
        local receiver = menu()
        if canReload(state, item, player) then
            receiver:addOption("Reload", player, ISReloadWeaponAction.BeginAutomaticReload, item)
        end
        ISInventoryPaneContextMenu.doReloadMenuForWeapon(player, item, receiver)
        return receiver
    end)
    if ok then return result end
    print("[RadialReach] Essentials menu build failed: " .. tostring(result))
end

local function convert(source, kind, item, bodyPart, path)
    local result = {}
    if not source then return result end
    for index, option in ipairs(source.options) do
        local nextPath = {}
        for position, step in ipairs(path) do nextPath[position] = step end
        nextPath[#nextPath + 1] = { index = index, name = option.name }
        local entry = { label = tostring(option.name), enabled = not option.notAvailable and not option.isDisabled,
            texture = option.iconTexture or (option.itemForTexture and option.itemForTexture:getTex()) }
        if option.child then
            entry.children = convert(option.child, kind, item, bodyPart, nextPath)
        elseif option.onSelect and (kind ~= "health" or (option.target and option.target.bodyPart == bodyPart)) then
            entry.action, entry.nativeKind, entry.item, entry.bodyPart = "essentialsOption", kind, item, bodyPart
            entry.nativePath, entry.nativeCommand, entry.nativeArgs = nextPath, option.onSelect, option.args
            entry.nativeTarget = kind == "health" and option.target.Type or option.target
        end
        -- Exclude native medical cheat options, including their empty parents.
        if entry.action or (entry.children and #entry.children > 0) then result[#result + 1] = entry end
    end
    return pages(result, "actions")
end

function Essentials.isMenu(entry) return entry and menus[entry.action] == true end

local function hasEnabledAction(entries)
    for _, entry in ipairs(entries) do
        if entry.enabled ~= false and (entry.action or
            (entry.children and hasEnabledAction(entry.children))) then return true end
    end
    return false
end

function Essentials.hasActions(player, now, state)
    if player:isDead() or player:getVehicle() then return false end
    -- Reuse the root build's fresh inventory snapshot. Check only on demand;
    -- a wound or held gun alone does not imply a usable native action.
    state = state or Inventory.get(player, now, true)
    if #edibleItems(player, state) > 0 or smokeItem(state) then return true end
    local gun = heldGun(player)
    if gun and hasEnabledAction(convert(nativeMenu(player, state, "reload", gun),
        "reload", gun, nil, {})) then return true end
    local parts = player:getBodyDamage():getBodyParts()
    for index = 0, parts:size() - 1 do
        local part = parts:get(index)
        if needsCare(part) and hasEnabledAction(convert(nativeMenu(player, state, "health", nil, part),
            "health", nil, part, {})) then return true end
    end
    return false
end

function Essentials.entries(player, entry, now)
    if player:isDead() or player:getVehicle() then return {} end
    local state = Inventory.get(player, now, true)
    if entry.action == "essentials" then
        local smoke, gun = smokeItem(state), heldGun(player)
        local injured, parts = false, player:getBodyDamage():getBodyParts()
        for index = 0, parts:size() - 1 do if needsCare(parts:get(index)) then injured = true; break end end
        return {
            { label = "First aid", category = "firstaid", action = "firstaid", enabled = injured },
            { label = "Reload", category = "reload", action = "reload", enabled = gun ~= nil, item = gun },
            { label = "Food", category = "food", action = "foodMenu", enabled = #edibleItems(player, state) > 0 },
            { label = "Smoke", category = "smoke", action = "smoke", enabled = smoke ~= nil, item = smoke },
        }
    elseif entry.action == "foodMenu" then
        local result = {}
        for _, item in ipairs(edibleItems(player, state)) do
            result[#result + 1] = { label = item:getDisplayName(), action = "foodPortions", item = item,
                texture = item:getTex(), enabled = true }
        end
        return pages(result, "food")
    elseif entry.action == "foodPortions" then
        return portions(player, state, entry.item)
    elseif entry.action == "reload" then
        if heldGun(player) ~= entry.item or not state.items[entry.item] then return {} end
        return convert(nativeMenu(player, state, "reload", entry.item), "reload", entry.item, nil, {})
    elseif entry.action == "firstaid" then
        local result = {}
        local parts = player:getBodyDamage():getBodyParts()
        for index = 0, parts:size() - 1 do
            local part = parts:get(index)
            if needsCare(part) then
                local children = convert(nativeMenu(player, state, "health", nil, part), "health", nil, part, {})
                if #children > 0 then
                    result[#result + 1] = { label = BodyPartType.getDisplayName(part:getType()), children = children }
                end
            end
        end
        return pages(result, "body parts")
    end
    return {}
end

function Essentials.available(player, entry, now)
    entry.preparedEssentialsOption = nil
    if player:isDead() or player:getVehicle() then return false end
    local state = Inventory.get(player, now, true)
    if entry.action == "smoke" then
        local item = entry.item
        return state.items[item] and instanceof(item, "Food") and item:hasTag(ItemTag.SMOKABLE)
            and not item:getScriptItem():isCantEat() and item:getRequireInHandOrInventory() ~= nil
            and requiredItem(state, item) or false
    elseif entry.action == "food" then
        for _, option in ipairs(portions(player, state, entry.item)) do
            if option.portion == entry.portion then return true end
        end
        return false
    elseif entry.action ~= "essentialsOption" then return false end
    if entry.nativeKind == "reload" and (heldGun(player) ~= entry.item or not state.items[entry.item]) then return false end
    if entry.nativeKind == "health" then
        local found, parts = false, player:getBodyDamage():getBodyParts()
        for index = 0, parts:size() - 1 do if parts:get(index) == entry.bodyPart then found = true end end
        if not found then return false end
    end
    local current = nativeMenu(player, state, entry.nativeKind, entry.item, entry.bodyPart)
    local selected
    for index, step in ipairs(entry.nativePath) do
        selected = current and current.options[step.index]
        if not selected or selected.name ~= step.name or selected.notAvailable or selected.isDisabled then return false end
        if index < #entry.nativePath then current = selected.child end
    end
    if not selected or selected.onSelect ~= entry.nativeCommand then return false end
    if entry.nativeKind == "health" then
        if not selected.target or selected.target.Type ~= entry.nativeTarget
            or selected.target.bodyPart ~= entry.bodyPart then return false end
    elseif selected.target ~= entry.nativeTarget then return false end
    for index = 1, 10 do if selected.args[index] ~= entry.nativeArgs[index] then return false end end
    entry.preparedEssentialsOption = selected
    return true
end

function Essentials.execute(player, entry)
    -- Rebuild again at dispatch: UI close/release hooks can change inventory.
    if not Essentials.available(player, entry, getTimestampMs()) then return end
    if entry.action == "food" or entry.action == "smoke" then
        ISInventoryPaneContextMenu.eatItem(entry.item, entry.portion or 1, player:getPlayerNum(),
            entry.action == "food" and openingRecipe(player, entry.item) or nil,
            entry.action == "food" and entry.portion * 100 or nil)
    else
        local option = entry.preparedEssentialsOption
        entry.preparedEssentialsOption = nil
        ISContextMenu.globalPlayerContext = player:getPlayerNum()
        option.onSelect(option.target, unpack(option.args, 1, 10))
    end
end

return Essentials

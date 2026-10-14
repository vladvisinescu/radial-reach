require "Context/ISContextManager"
require "ISUI/ISContextMenu"
local Context = {}

local function objectsFor(player)
    local prompts = getButtonPrompts(player:getPlayerNum())
    local objects = prompts and prompts:getInteractOptionsButtonObjects(nil)
    if not objects then return nil end
    -- ISButtonPrompt reuses its LuaList, so snapshot the array before asking
    -- it for targets again. Engine objects stay in this transient client UI.
    local result = {}
    for index, object in ipairs(objects.items) do result[index] = object end
    return result
end

local function sameObjects(left, right)
    if not right or #left ~= #right then return false end
    for index, object in ipairs(left) do if right[index] ~= object then return false end end
    return true
end

local function hideMenu(menu)
    if not menu then return end
    menu:hideSelfAndChildren2()
    -- Keep vanilla's pooled root registered for later native menus. The
    -- temporary submenus need no UI updates while our radial displays them.
    for _, child in pairs(menu.instanceMap or {}) do child:removeFromUIManager() end
end

local function buildMenu(player, objects)
    local square = player:getCurrentSquare()
    if not square then return nil end
    local playerNum = player:getPlayerNum()
    local x = isoToScreenX(playerNum, square:getX(), square:getY(), square:getZ())
    local y = isoToScreenY(playerNum, square:getX(), square:getY(), square:getZ())
    if getNumActivePlayers() > 1 then
        x = x - getPlayerScreenWidth(playerNum) / 4
        y = y - getPlayerScreenHeight(playerNum) / 4
    end
    return ISContextManager.getInstance().createWorldMenu(playerNum, nil, objects, x, y)
end

local function pages(entries)
    if #entries <= 8 then return entries end
    local first, rest = {}, {}
    for index = 1, 7 do first[index] = entries[index] end
    for index = 8, #entries do rest[#rest + 1] = entries[index] end
    first[8] = { label = "More actions", children = pages(rest) }
    return first
end

local function convert(menu, objects, path, seen)
    if seen[menu] then return {} end
    seen[menu] = true
    local entries = {}
    for index, option in ipairs(menu.options) do
        if not option.isDefaultOption and option.name and option.name ~= "" then
            local nextPath = {}
            for position, step in ipairs(path) do nextPath[position] = step end
            nextPath[#nextPath + 1] = { index = index, name = option.name }
            local entry = { label = tostring(option.name), texture = option.iconTexture,
                enabled = not option.notAvailable and not option.isDisabled }
            if option.onSelect then
                entry.action, entry.contextPath, entry.contextObjects = "contextOption", nextPath, objects
                -- Keep the source callback and target for optional action ranking.
                -- Dispatch still rebuilds the native menu in prepare().
                entry.contextCommand, entry.contextTarget = option.onSelect, option.param1
                entry.contextCategory, entry.contextKind = option.param2, option.param3
            end
            local child = option.subOption and menu:getSubMenu(option.subOption)
            if child then
                entry.children = convert(child, objects, nextPath, seen)
                if #entry.children == 0 then entry.children = nil end
            end
            if not entry.action and not entry.children then entry.enabled = false end
            entries[#entries + 1] = entry
        end
    end
    seen[menu] = nil
    return pages(entries)
end

function Context.entries(player)
    local objects = objectsFor(player)
    if not objects then return {} end
    local menu
    local ok, result = pcall(function()
        menu = buildMenu(player, objects)
        if not menu then return {} end
        return convert(menu, objects, {}, {})
    end)
    hideMenu(menu)
    if not ok then
        print("[RadialReach] Context menu build failed: " .. tostring(result))
        return {}
    end
    return result
end

function Context.prepare(player, entry)
    entry.preparedContextOption = nil
    local objects = objectsFor(player)
    if not entry.contextPath or not sameObjects(entry.contextObjects, objects) then return false end
    local menu
    local ok, option = pcall(function()
        menu = buildMenu(player, objects)
        local current, selected = menu, nil
        for index, step in ipairs(entry.contextPath) do
            selected = current and current.options[step.index]
            if not selected or selected.name ~= step.name or selected.notAvailable or selected.isDisabled then
                return nil
            end
            if index < #entry.contextPath then
                current = selected.subOption and current:getSubMenu(selected.subOption)
            end
        end
        if not selected or not selected.onSelect or selected.notAvailable or selected.isDisabled then return nil end
        local copy = { onSelect = selected.onSelect, target = selected.target }
        for index = 1, 10 do copy["param" .. index] = selected["param" .. index] end
        return copy
    end)
    hideMenu(menu)
    if not ok or not option then return false end
    entry.preparedContextOption = option
    return true
end

function Context.execute(player, entry)
    local option = entry.preparedContextOption
    entry.preparedContextOption = nil
    if not option then return end
    -- Match ISContextMenu's native dispatch, preserving target and nil argument
    -- positions, including mod-added actions and vanilla authority paths.
    ISContextMenu.globalPlayerContext = player:getPlayerNum()
    local ok, errorMessage = pcall(function()
        option.onSelect(option.target, option.param1, option.param2, option.param3,
            option.param4, option.param5, option.param6, option.param7, option.param8,
            option.param9, option.param10)
    end)
    if not ok then print("[RadialReach] Context action failed: " .. tostring(errorMessage)) end
end

return Context

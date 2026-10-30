require "Context/ISContextManager"
require "ISUI/ISContextMenu"
local Context = {}

local function objectsFor(player, surrounding)
    local prompts = getButtonPrompts(player:getPlayerNum())
    if not prompts then return nil end
    local result, seen = {}, {}
    local function add(direction)
        local objects = prompts:getInteractOptionsButtonObjects(direction)
        for _, object in ipairs(objects and objects.items or {}) do
            if not seen[object] then
                seen[object], result[#result + 1] = true, object
            end
        end
    end
    -- Use the game's adjacent interact targeting, including its wall rules.
    -- Its LuaList is reused, so copy each direction before asking for another.
    add(nil)
    if surrounding and IsoDirections and IsoDirections.fromIndex then
        for index = 0, 7 do add(IsoDirections.fromIndex(index)) end
    end
    return #result > 0 and result or nil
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
    -- Native world-menu construction clears this player's drag cursor. Do not
    -- build it while placement/building owns that cursor, even for suggestions.
    if getCell():getDrag(playerNum) then return nil end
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
    first[8] = { label = "More actions", navigation = "more", children = pages(rest) }
    return first
end

-- Decode the native stand-up wrapper for classification only. Dispatch keeps
-- the original wrapper and all of its arguments, including nil positions.
function Context.describe(option)
    local result = { command = option.onSelect, receiver = option.target, args = {} }
    for index = 1, 10 do result.args[index] = option["param" .. index] end
    if ISContextMenu.onGetUpAndThen and result.command == ISContextMenu.onGetUpAndThen then
        result.command, result.receiver = option.param1, option.param2
        for index = 1, 10 do result.args[index] = option["param" .. (index + 2)] end
    end
    return result
end

-- Native options can rebuild plain-Lua argument records/arrays each time.
-- Compare their contents while keeping engine userdata identity exact. Bound
-- traversal and handle cycles so an optional provider cannot stall confirmation.
local function sameTarget(left, right, seen, budget, depth)
    if left == right then return true end
    if type(left) ~= "table" or type(right) ~= "table" or depth > 8 then return false end
    if seen[left] then return seen[left] == right end
    seen[left] = right
    for key, value in pairs(left) do
        budget.remaining = budget.remaining - 1
        if budget.remaining < 0 or not sameTarget(value, right[key], seen, budget, depth + 1) then return false end
    end
    for key in pairs(right) do
        budget.remaining = budget.remaining - 1
        if budget.remaining < 0 or left[key] == nil then return false end
    end
    return true
end

local function convert(menu, objects, path, seen, surrounding)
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
                local description = Context.describe(option)
                entry.contextDescription, entry.contextRawCommand = description, option.onSelect
                entry.contextCommand, entry.contextTarget = description.command, description.args[1]
                entry.contextCategory, entry.contextKind = description.args[2], description.args[3]
                entry.contextSurrounding = surrounding
            end
            local child = option.subOption and menu:getSubMenu(option.subOption)
            if child then
                entry.children = convert(child, objects, nextPath, seen, surrounding)
                if #entry.children == 0 then entry.children = nil end
            end
            if not entry.action and not entry.children then entry.enabled = false end
            entries[#entries + 1] = entry
        end
    end
    seen[menu] = nil
    return pages(entries)
end

function Context.entries(player, surrounding)
    local objects = objectsFor(player, surrounding)
    if not objects then return {} end
    local menu
    local ok, result = pcall(function()
        menu = buildMenu(player, objects)
        if not menu then return {} end
        return convert(menu, objects, {}, {}, surrounding)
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
    local objects = objectsFor(player, entry.contextSurrounding)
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
        if selected.onSelect ~= entry.contextRawCommand then return nil end
        local fresh, original = Context.describe(selected), entry.contextDescription
        if fresh.command ~= original.command then return nil end
        if entry.contextValidate then
            -- Curated providers can identify transient native receiver tables
            -- semantically; ordinary imports retain engine objects and record contents.
            if not entry.contextValidate(fresh) then return nil end
        else
            local seen, budget = {}, { remaining = 256 }
            if not sameTarget(original.receiver, fresh.receiver, seen, budget, 0) then return nil end
            for index = 1, 10 do
                local before, after = original.args[index], fresh.args[index]
                local beforeType, afterType = type(before), type(after)
                if (beforeType == "table" or beforeType == "userdata"
                    or afterType == "table" or afterType == "userdata")
                    and not sameTarget(before, after, seen, budget, 0) then return nil end
            end
        end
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

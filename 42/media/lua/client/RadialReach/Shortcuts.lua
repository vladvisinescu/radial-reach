require "ISUI/ISDisassembleMenu"
local Context = require "RadialReach/Context"
local Vehicle = require "RadialReach/Vehicle"
local Inventory = require "RadialReach/Inventory"
local Shortcuts = {}

local function matches(command, owner, name)
    return owner and owner[name] ~= nil and command == owner[name]
end

local function same(left, right)
    return left and right and left.kind == right.kind and left.target == right.target
        and left.item == right.item and left.state == right.state and left.source == right.source
end

local function distance(player, target)
    local square = target and target.getSquare and target:getSquare()
    local origin = player:getCurrentSquare()
    if not square or not origin or square:getZ() ~= origin:getZ() then return nil end
    local x = player.getX and player:getX() or origin:getX() + 0.5
    local y = player.getY and player:getY() or origin:getY() + 0.5
    return (square:getX() + 0.5 - x)^2 + (square:getY() + 0.5 - y)^2
end

local function dismantleTexture(moveProps)
    -- The isometric view puts east down-right and south down-left.
    local faces = moveProps.getFaces and moveProps:getFaces() or {}
    return (faces.E and getTexture(faces.E)) or (faces.S and getTexture(faces.S))
        or (moveProps.spriteName and moveProps.spriteName ~= "" and getTexture(moveProps.spriteName)) or nil
end

local function waterContainer(player, item)
    if not item or not item.getDisplayCategory or not item.getFluidContainer then return false end
    local category = item:getDisplayCategory()
    if category ~= "Water" and category ~= "WaterContainer" then return false end
    local fluid = item:getFluidContainer()
    if not fluid or fluid:getFreeCapacity() <= 0 or fluid:isInputLocked()
        or not (fluid:isEmpty() or fluid:isWaterOnlySource()) then return false end
    local state = Inventory.get(player, getTimestampMs())
    return state and state.items[item] == true
end

local function pry(player, description)
    local mod, utils = STA_PryOpen_ISContextMenu, STA_PryOpen_Utils
    if not mod or not utils or not matches(description.command, mod, "onPrySelect") then return nil end
    local target = description.receiver
    if type(target) ~= "table" or target.player ~= player then return nil end
    local category = utils.getTargetCategory(target)
    if not category or not utils.isCategoryEnabled(category)
        or not utils.findUsableCrowbar(player) or not utils.meetsStrengthRequirement(player, category) then return nil end
    if target.type == "world" and target.obj and utils.isLockedWorldObject(target.obj)
        and not utils.isBarricadedForPlayer(target.obj, player) then
        return { kind = "pry", label = "Pry open", target = target.obj }
    elseif target.type == "vehicle" and target.part and target.part:getDoor()
        and target.part:getDoor():isLocked() then
        return { kind = "pry", label = "Pry open", target = target.vehicle, item = target.part }
    end
end

function Shortcuts.describe(player, description)
    local command, args = description.command, description.args
    local world = ISWorldObjectContextMenu
    if matches(command, world, "onUnbarricade")
        or matches(command, world, "onUnbarricadeMetal")
        or matches(command, world, "onUnbarricadeMetalBar") then
        local target = args[1]
        local barricade = target and target.getBarricadeForCharacter and target:getBarricadeForCharacter(player)
        if barricade then
            local metal, bars = barricade:isMetal(), barricade:isMetalBar()
            if (metal and matches(command, world, "onUnbarricadeMetal"))
                or (bars and matches(command, world, "onUnbarricadeMetalBar"))
                or (not metal and not bars and barricade:getNumPlanks() > 0
                    and matches(command, world, "onUnbarricade")) then
                return { kind = "unbarricade", label = "Unbarricade", target = target,
                    state = barricade, source = command }
            end
        end
    elseif matches(command, world, "onClimbThroughWindow") then
        local window = args[1]
        if window and window.canClimbThrough and window:canClimbThrough(player) then
            return { kind = "climbWindow", label = "Climb through window", target = window }
        end
    elseif matches(command, world, "onToggleLight") then
        local light = args[1]
        if light and light:canSwitchLight() then
            local active = light:isActivated()
            return { kind = "toggleLight", label = active and "Turn off light" or "Turn on light",
                target = light, state = active }
        end
    elseif matches(command, world, "onActivateGenerator") then
        local generator, enable = args[2], args[1]
        if generator and type(enable) == "boolean" and generator:isActivated() ~= enable
            and generator:getFuel() > 0 and generator:getCondition() > 0
            and (not enable or generator:isConnected()) then
            return { kind = "toggleGenerator", label = enable and "Turn on generator" or "Turn off generator",
                target = generator, state = enable }
        end
    elseif matches(command, ISDisassembleMenu, "disassemble") then
        local data = args[1]
        if data and data.moveProps and data.resultScrap and data.resultScrap.canScrap
            and (not data.moveProps.scrapUseTool or (data.resultScrap.haveTool and data.resultScrap.haveTool2))
            and ISMoveableDefinitions and Perks then
            local definition = ISMoveableDefinitions:getInstance().getScrapDefinition(data.moveProps.material)
            if definition and (definition.perk == Perks.Electricity or definition.perk == Perks.Woodwork) then
                return { kind = "dismantle", label = "Dismantle nearby item", target = data.object }
            end
        end
    elseif matches(command, world, "onTakeWater") then
        -- Never dispatch Fill All: its list can include pots or other unwanted vessels.
        local item = args[3]
        if (not args[2] or #args[2] == 0) and waterContainer(player, item) then
            return { kind = "fillWater", label = "Fill water container", target = args[1], item = item }
        end
    elseif matches(command, ISVehiclePartMenu, "onTakeFuelNew") then
        local part, item = args[1], args[3]
        if part and item and (not args[2] or #args[2] == 0) then
            return { kind = "siphonGas", label = "Siphon gas", target = part:getVehicle(), item = item, source = part }
        end
    elseif matches(command, ISVehiclePartMenu, "onTakeGasoline") then
        local part = args[1]
        if part then return { kind = "siphonGas", label = "Siphon gas", target = part:getVehicle(), source = part } end
    elseif matches(command, ISVehiclePartMenu, "onPumpGasoline") then
        local part = args[1]
        local pump = part and ISVehiclePartMenu.getNearbyFuelPump(part:getVehicle())
        if pump and pump:getPipedFuelAmount() > 0 then
            return { kind = "refuelPump", label = "Refuel from pump", target = part:getVehicle(), source = pump }
        end
    end
    return pry(player, description)
end

local function flatten(entries, visit)
    for _, entry in ipairs(entries) do
        if entry.enabled ~= false then
            visit(entry)
            if entry.children then flatten(entry.children, visit) end
        end
    end
end

function Shortcuts.collect(player, opening)
    if player:getVehicle() or (player.isBlockMovement and player:isBlockMovement()) then return {} end
    local found = {}
    local function add(entry, description, vehicle)
        if not description then return end
        local candidate = Shortcuts.describe(player, description)
        if not candidate then return end
        candidate.distance = distance(player, candidate.target)
        if not candidate.distance then return end
        for _, existing in ipairs(found) do if same(existing, candidate) then return end end
        if candidate.kind == "dismantle" and not entry.texture then
            entry.texture = dismantleTexture(description.args[1].moveProps)
        end
        candidate.entry, candidate.shortcut = entry, true
        candidate.hint = "Y: Confirm"
        candidate.optionLabel = candidate.kind == "dismantle" and entry.label
            or candidate.item and candidate.item.getDisplayName and candidate.item:getDisplayName()
            or candidate.label
        local function validate(fresh)
            return same(candidate, Shortcuts.describe(player, fresh))
        end
        if vehicle then
            entry.vehicleValidate = function(command)
                return validate({ command = command[1], receiver = command[2],
                    args = { command[3], command[4], command[5], command[6], command[7] } })
            end
        else
            entry.contextValidate = validate
        end
        found[#found + 1] = candidate
    end
    local contextEntries = Context.entries(player, true)
    if opening then opening.contextEntries = contextEntries end
    flatten(contextEntries, function(entry)
        if entry.action == "contextOption" then add(entry, entry.contextDescription, false) end
    end)
    if ISVehicleMenu.showRadialMenu and Vehicle.available(player) then
        local entries = Vehicle.entries(player)
        if opening then opening.vehicleEntries = entries end
        flatten(entries, function(entry)
            local command = entry.vehicleArguments
            if command then
                add(entry, { command = command[1], receiver = command[2],
                    args = { command[3], command[4], command[5], command[6], command[7] } }, true)
            end
        end)
    end
    table.sort(found, function(a, b)
        if a.distance ~= b.distance then return a.distance < b.distance end
        if a.kind ~= b.kind then return a.kind < b.kind end
        return a.optionLabel < b.optionLabel
    end)
    return found
end

local function pages(entries)
    if #entries <= 8 then return entries end
    local first, rest = {}, {}
    for i = 1, 7 do first[i] = entries[i] end
    for i = 8, #entries do rest[#rest + 1] = entries[i] end
    first[8] = { label = "More items", navigation = "more", children = pages(rest) }
    return first
end

function Shortcuts.menu(candidates)
    local entries = {}
    for _, candidate in ipairs(candidates) do
        local entry = candidate.entry
        entry.displayLabel = candidate.optionLabel
        entry.dismantleTarget = candidate.kind == "dismantle" or nil
        entries[#entries + 1] = entry
    end
    return pages(entries)
end

local function package(candidates, label)
    if #candidates == 1 then return candidates[1] end
    return { kind = "shortcutChoices", label = label, hint = "Y: Choose item",
        shortcut = true, choices = candidates, children = Shortcuts.menu(candidates) }
end

function Shortcuts.pick(player, found, dismantle)
    local filtered = {}
    for _, candidate in ipairs(found or Shortcuts.collect(player)) do
        if (candidate.kind == "dismantle") == (dismantle == true) then
            filtered[#filtered + 1] = candidate
        end
    end
    found = filtered
    if #found == 0 then return nil end
    local grouped, order, nearest = {}, {}, {}
    for _, candidate in ipairs(found) do
        local kind = candidate.kind
        if not grouped[kind] then
            grouped[kind], nearest[kind] = {}, candidate.target
            order[#order + 1] = kind
        end
        -- Electrical/carpentry disassembly explicitly lists every eligible nearby object.
        -- Other shortcuts choose the nearest target, retaining container choices.
        if kind == "dismantle" or candidate.target == nearest[kind] then
            grouped[kind][#grouped[kind] + 1] = candidate
        end
    end
    local choices = {}
    for _, kind in ipairs(order) do
        choices[#choices + 1] = package(grouped[kind], grouped[kind][1].label)
    end
    if #choices == 1 then
        if dismantle then choices[1].hint = choices[1].children and "X: Choose item" or "X: Dismantle" end
        return choices[1]
    end
    local entries = {}
    for _, candidate in ipairs(choices) do
        if candidate.children then
            entries[#entries + 1] = { label = candidate.label, children = candidate.children }
        else
            candidate.entry.displayLabel = candidate.label
            entries[#entries + 1] = candidate.entry
        end
    end
    return { kind = "shortcutChoices", label = "Nearby shortcuts", hint = "Y: Choose action",
        shortcut = true, choices = found, children = pages(entries) }
end

function Shortcuts.refresh(player, candidate)
    Inventory.get(player, getTimestampMs(), true)
    local found = Shortcuts.collect(player)
    local allowed = {}
    for _, fresh in ipairs(found) do
        for _, original in ipairs(candidate.choices) do
            if same(original, fresh) then allowed[#allowed + 1] = fresh; break end
        end
    end
    if #allowed == 0 then return false end
    if candidate.label == "Nearby shortcuts" then
        local fresh = Shortcuts.pick(player, allowed)
        candidate.children = fresh.children or Shortcuts.menu(allowed)
    else
        candidate.children = Shortcuts.menu(allowed)
    end
    candidate.choices = allowed
    return true
end

return Shortcuts

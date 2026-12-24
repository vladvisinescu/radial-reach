local Dismantle = {}
local skills = { "electrical", "carpentry", "welding" }

local function skillFor(props, result)
    if not props or not result or not result.canScrap or not ISMoveableDefinitions or not Perks then return end
    if props.scrapUseTool and not (result.haveTool and result.haveTool2) then return end
    local definition = ISMoveableDefinitions:getInstance().getScrapDefinition(props.material)
    if not definition or not definition.perk then return end
    if definition.perk == Perks.Electricity then return "electrical" end
    if definition.perk == Perks.Woodwork then return "carpentry" end
    if definition.perk == Perks.MetalWelding then return "welding" end
end

local function anchor(props, object)
    if not props.isMultiSprite then return object end
    -- Build 42 reuses its grid cache. Keep only the first physical world object,
    -- which is the same from every part of this particular furnishing.
    local grid = props:getSpriteGridInfo(object:getSquare(), true)
    return grid and grid[1] and grid[1].object
end

function Dismantle.describe(data)
    if not data or not data.object then return end
    local skill = skillFor(data.moveProps, data.resultScrap)
    if not skill then return end
    local target = anchor(data.moveProps, data.object)
    if target then
        return { kind = "dismantle", label = "Dismantle nearby item", target = target, skill = skill }
    end
end

function Dismantle.groups(candidates)
    local entries = {}
    for _, skill in ipairs(skills) do
        local targets, count = {}, 0
        for _, candidate in ipairs(candidates) do
            if candidate.skill == skill then
                targets[candidate.target] = true
                count = count + 1
            end
        end
        if count > 1 then
            local label = "All " .. skill
            entries[#entries + 1] = { action = "dismantleAll", skill = skill, targets = targets,
                label = label, displayLabel = label .. " (" .. count .. ")", count = count }
        end
    end
    return entries
end

function Dismantle.prepare(entry, fresh)
    entry.preparedBatch = nil
    local batch = {}
    for _, candidate in ipairs(fresh) do
        if candidate.skill == entry.skill and entry.targets[candidate.target] then
            local data = candidate.entry.contextDescription.args[1]
            batch[#batch + 1] = { object = data.object, square = data.square, anchor = candidate.target }
        end
    end
    if #batch == 0 then return false end
    entry.preparedBatch = batch
    return true
end

local function queueNext(player, batch, index, skill)
    if player:isDead() or player:getVehicle() then return end
    local item = batch[index]
    local object, square = item.object, item.square
    if square and object:getSquare() == square and square:getObjects():contains(object) then
        local props = ISMoveableSpriteProps.fromObject(object)
        if props and anchor(props, object) == item.anchor then
            local result, chance, perkName = props:canScrapObject(player)
            if result.craftValid and skillFor(props, result) == skill then
                ISDisassembleMenu.disassemble(player, { object = object, square = square, moveProps = props,
                    resultScrap = result, chance = chance, perkName = perkName })
            end
        end
    end
    -- Native walking can clear pending actions. Schedule the next callback
    -- after this object's walk/equip/scrap, inside the game's cancellable queue.
    if batch[index + 1] then
        ISTimedActionQueue.queueActions(player, queueNext, batch, index + 1, skill)
    end
end

function Dismantle.execute(player, entry)
    local batch = entry.preparedBatch
    entry.preparedBatch = nil
    if not batch then return end
    if player:isSitting() then ISTimedActionQueue.add(ISWaitWhileGettingUp:new(player)) end
    ISTimedActionQueue.queueActions(player, queueNext, batch, 1, entry.skill)
end

return Dismantle

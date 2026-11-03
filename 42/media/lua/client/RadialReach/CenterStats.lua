local CenterStats = {}

local function percent(value, scale)
    if type(value) ~= "number" then return nil end
    return math.max(0, math.min(100, math.floor(value * scale + 0.5)))
end

-- Read only the four local character values shown in the neutral center.
-- No native menu, world scan, inventory traversal or retained player state.
function CenterStats.read(player)
    local result = {}
    local body = player.getBodyDamage and player:getBodyDamage()
    if body and body.getOverallBodyHealth then
        result.health = percent(body:getOverallBodyHealth(), 1)
    end
    local stats = player.getStats and player:getStats()
    if stats and CharacterStat then
        if CharacterStat.ENDURANCE then
            result.stamina = percent(stats:get(CharacterStat.ENDURANCE), 100)
        end
        if CharacterStat.HUNGER then
            result.hunger = percent(stats:get(CharacterStat.HUNGER), 100)
        end
        if CharacterStat.THIRST then
            result.thirst = percent(stats:get(CharacterStat.THIRST), 100)
        end
    end
    return result
end

return CenterStats

local ZomBoy = {}

local function supports(capability, method)
    local api = ZomBoyAPI
    return type(api) == "table" and type(api.hasCapability) == "function"
        and api.hasCapability(capability) and type(api[method]) == "function"
end

function ZomBoy.enabled()
    return supports("terminal.open", "canOpenTerminal") and supports("terminal.open", "openTerminal")
end

function ZomBoy.available(player)
    return player and player:getPlayerNum() == 0 and not player:isDead() and ZomBoy.enabled()
        and ZomBoyAPI.canOpenTerminal(player:getPlayerNum()) == true or false
end

function ZomBoy.radarCount(player)
    if not player or not supports("radar.read", "getRadarSummary") then return nil end
    local summary = ZomBoyAPI.getRadarSummary(player:getPlayerNum())
    local count = type(summary) == "table" and tonumber(summary.count) or nil
    if count and count == count and count > 0 and count < math.huge then return math.floor(count) end
    return nil
end

function ZomBoy.reserve(entries, player)
    if player:getPlayerNum() ~= 0 or not ZomBoy.enabled() then return end
    local target
    for index = #entries, 1, -1 do
        local entry = entries[index]
        if entry.slot and entry.enabled == false and not entry.action then
            target = target or index
            if entry.slot == 9 then target = index; break end
        end
    end
    -- Borrow an unassigned sector, preferring slot 9 beside Essentials. A fully
    -- assigned hotbar gets one extra sector; saved shortcuts are never hidden.
    entries[target or (#entries + 1)] = { label = "Zom-Boy", placeholder = "Zom-Boy",
        action = "zomboy", enabled = ZomBoy.available(player) }
end

function ZomBoy.execute(player)
    if not ZomBoy.available(player) then return end
    return ZomBoyAPI.openTerminal(player:getPlayerNum())
end

return ZomBoy

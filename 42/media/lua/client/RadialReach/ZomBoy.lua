local ZomBoy = {}

function ZomBoy.enabled()
    local mods = getActivatedMods and getActivatedMods()
    if not mods then return false end
    for index = 0, mods:size() - 1 do
        if mods:get(index) == "ZomBoy" then return true end
    end
    return false
end

function ZomBoy.available(player)
    -- Zom-Boy's existing open command targets the primary local player.
    return player:getPlayerNum() == 0 and not player:isDead() and ZomBoy.enabled()
        and type(ZomBoyUI) == "table" and type(ZomBoyUI.open) == "function"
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
    -- Borrow an unassigned sector, preferring slot 9 beside Food. A fully
    -- assigned hotbar gets one extra sector; saved shortcuts are never hidden.
    entries[target or (#entries + 1)] = { label = "Zom-Boy", placeholder = "Zom-Boy",
        action = "zomboy", enabled = ZomBoy.available(player) }
end

function ZomBoy.execute(player)
    if not ZomBoy.available(player) then return end
    -- Delegate only the existing open command. Zom-Boy owns device checks,
    -- window lifecycle and controller focus; do not import its UI modules.
    ZomBoyUI.open()
end

return ZomBoy

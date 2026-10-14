local Data = {}

local function add(rows, enabled, kind, value)
    if value ~= nil and (not enabled or enabled(kind)) then
        rows[#rows + 1] = { kind = kind, value = tostring(value) }
    end
end

local function shortPercent(value)
    if type(value) ~= "number" then return nil end
    return math.max(0, math.min(100, math.floor(value * 100 + 0.5)))
end

local function equippedWeapon(player)
    local primary = player:getPrimaryHandItem()
    if primary and primary.IsWeapon and primary:IsWeapon() then return primary end
    local secondary = player:getSecondaryHandItem()
    if secondary and secondary.IsWeapon and secondary:IsWeapon() then return secondary end
    return nil
end

local function radarCount(now)
    -- Zom-Boy is optional. Read its latest published count only; never invoke
    -- its scanner or require its files from Radial Reach.
    local ui = ZomBoyUI
    if not ui or not ui.modules or ui.modules.RADAR ~= true then return nil end
    local tier = ui.moduleTiers and tonumber(ui.moduleTiers.RADAR) or 0
    if tier < 1 then return nil end
    local count = tonumber(ui.nearbyZombieCount)
    if not count or count <= 0 then return nil end
    local last = tier >= 2 and ui.lastNearbyZombieScanMs or ui.lastBasicRadarScanMs
    local maxAge = tier >= 2 and 3000 or 7000
    if not last or last <= 0 or now - last < 0 or now - last > maxAge then return nil end
    return math.floor(count)
end

local function equippedLight(player)
    local primary, secondary = player:getPrimaryHandItem(), player:getSecondaryHandItem()
    local function activeLight(item)
        if item and item.canEmitLight and item:canEmitLight()
            and item.isActivated and item:isActivated() then
            return item
        end
    end
    return activeLight(primary) or activeLight(secondary)
end

local function lightCharge(item)
    if not item then return nil end
    if instanceof(item, "DrainableComboItem") and item.getCurrentUsesFloat then
        return shortPercent(item:getCurrentUsesFloat())
    end
    if item.getDeviceData then
        local device = item:getDeviceData()
        if device and device.getIsBatteryPowered and device.getHasBattery
            and device.getPower and device:getIsBatteryPowered()
            and device:getHasBattery() then
            return shortPercent(device:getPower())
        end
    end
    return nil
end

function Data.rows(player, now, enabled)
    local rows = {}
    local weapon = equippedWeapon(player)
    if weapon then
        if weapon.isRanged and weapon:isRanged() and weapon.getMaxAmmo
            and (weapon:getMaxAmmo() or 0) > 0 then
            local loaded = weapon:getCurrentAmmoCount() or 0
            if weapon:haveChamber() and weapon:isRoundChambered() then loaded = loaded + 1 end
            add(rows, enabled, "ammo", math.max(0, loaded))
            if weapon.isJammed and weapon:isJammed() then
                add(rows, enabled, "jam", "JAM")
            end
            if weapon.isSelectFire and weapon:isSelectFire() and weapon.getFireMode then
                local mode = weapon:getFireMode()
                if mode == "Auto" or mode == "Burst" or mode == "Single"
                    or mode == "Safe" then
                    add(rows, enabled, "fireMode", string.upper(mode))
                end
            end
        end
        if weapon.getCondition and weapon.getConditionMax then
            local current, maximum = weapon:getCondition(), weapon:getConditionMax()
            if current and maximum and maximum > 0 and current / maximum < 0.9 then
                add(rows, enabled, "condition", shortPercent(current / maximum))
            end
        end
    end
    add(rows, enabled, "light", lightCharge(equippedLight(player)))

    local body = player.getBodyDamage and player:getBodyDamage()
    if body then
        if body.getOverallBodyHealth then
            local health = body:getOverallBodyHealth()
            if health and health < 90 then
                add(rows, enabled, "health", math.max(0, math.floor(health + 0.5)))
            end
        end
        if body.getNumPartsBleeding then
            local bleeding = body:getNumPartsBleeding()
            if bleeding and bleeding > 0 then
                add(rows, enabled, "bleeding", math.floor(bleeding))
            end
        end
    end

    local stats = player.getStats and player:getStats()
    if stats and CharacterStat then
        local endurance = CharacterStat.ENDURANCE and stats:get(CharacterStat.ENDURANCE)
        if endurance and endurance < 0.3 then
            add(rows, enabled, "endurance", shortPercent(endurance))
        end
        local hunger = CharacterStat.HUNGER and stats:get(CharacterStat.HUNGER)
        if hunger and hunger > 0.5 then
            add(rows, enabled, "hunger", shortPercent(hunger))
        end
        local thirst = CharacterStat.THIRST and stats:get(CharacterStat.THIRST)
        if thirst and thirst > 0.5 then
            add(rows, enabled, "thirst", shortPercent(thirst))
        end
        local moodles = player.getMoodles and player:getMoodles()
        if CharacterStat.FATIGUE and MoodleType and MoodleType.TIRED and moodles
            and moodles:getMoodleLevel(MoodleType.TIRED) >= 3 then
            local fatigue = stats:get(CharacterStat.FATIGUE)
            if type(fatigue) == "number" and (not enabled or enabled("sleep")) then
                rows[#rows + 1] = { kind = "sleep",
                    fill = math.max(0, math.min(1, fatigue)) }
            end
        end
    end
    local count = radarCount(now)
    add(rows, enabled, "radar", count)
    return rows
end

return Data

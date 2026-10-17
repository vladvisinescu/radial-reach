local Data = {}

local function add(rows, enabled, kind, value, critical, severity)
    if value ~= nil and (not enabled or enabled(kind)) then
        rows[#rows + 1] = { kind = kind, value = tostring(value), critical = critical or false,
            severity = severity or (critical and "critical" or "normal") }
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

local function seriousWound(body)
    if not body.getBodyParts then return nil end
    local parts = body:getBodyParts()
    if not parts then return nil end
    local wound
    for i = 0, parts:size() - 1 do
        local part = parts:get(i)
        if part:bitten() then return "BITE" end
        if part:haveBullet() then wound = wound or "BULLET" end
        if part:isDeepWounded() then wound = wound or "DEEP" end
        if part:getFractureTime() > 0 then wound = wound or "FRACTURE" end
    end
    return wound
end

local function zombieTargetsPlayer(zombie, player)
    return zombie and zombie.getTarget and zombie:getTarget() == player
end

local function isTargeted(player)
    if player.getLastTargettedBy
        and zombieTargetsPlayer(player:getLastTargettedBy(), player) then return true end
    if not player.getSpottedList then return false end
    local spotted = player:getSpottedList()
    if not spotted then return false end
    for i = 0, spotted:size() - 1 do
        local object = spotted:get(i)
        if instanceof(object, "IsoZombie") and zombieTargetsPlayer(object, player) then
            return true
        end
    end
    return false
end

function Data.rows(player, now, enabled)
    local rows = {}
    local godMode = player.isGodMod and player:isGodMod()
    local unlimitedEndurance = player.isUnlimitedEndurance and player:isUnlimitedEndurance()
    local weapon = equippedWeapon(player)
    if weapon then
        if weapon.isRanged and weapon:isRanged() and weapon.getMaxAmmo
            and (weapon:getMaxAmmo() or 0) > 0 then
            local loaded = weapon:getCurrentAmmoCount() or 0
            if weapon:haveChamber() and weapon:isRoundChambered() then loaded = loaded + 1 end
            local capacity = weapon:getMaxAmmo() + (weapon:haveChamber() and 1 or 0)
            if player.isUnlimitedAmmo and player:isUnlimitedAmmo() then
                add(rows, enabled, "ammo", "∞")
            else
                add(rows, enabled, "ammo", math.max(0, loaded),
                    loaded <= 0 or loaded / capacity <= 0.15,
                    loaded <= 0 and "critical" or loaded / capacity <= 0.25 and "warning" or "normal")
            end
            if weapon.isJammed and weapon:isJammed() then
                add(rows, enabled, "jam", "JAM", true)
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
            if current and maximum and maximum > 0 and current / maximum < 0.2 then
                add(rows, enabled, "condition", shortPercent(current / maximum), false,
                    current <= 0 and "critical" or "warning")
            end
        end
    end
    local charge = lightCharge(equippedLight(player))
    add(rows, enabled, "light", charge, false, charge and charge <= 20 and "warning" or "normal")

    local body = player.getBodyDamage and player:getBodyDamage()
    if body and not godMode then
        if body.getOverallBodyHealth then
            local health = body:getOverallBodyHealth()
            if health and health < 90 then
                add(rows, enabled, "health", math.max(0, math.floor(health + 0.5)),
                    health <= 30, health <= 30 and "critical" or "warning")
            end
        end
        if body.getNumPartsBleeding then
            local bleeding = body:getNumPartsBleeding()
            if bleeding and bleeding > 0 then
                add(rows, enabled, "bleeding", math.floor(bleeding),
                    bleeding >= 2 or (body.isNeckBleeding and body:isNeckBleeding()), "critical")
            end
        end
        if not enabled or enabled("wound") then
            add(rows, enabled, "wound", seriousWound(body), true)
        end
    end

    local stats = player.getStats and player:getStats()
    if stats and CharacterStat then
        local endurance = CharacterStat.ENDURANCE and stats:get(CharacterStat.ENDURANCE)
        if endurance and endurance < 0.3 and not unlimitedEndurance then
            add(rows, enabled, "endurance", shortPercent(endurance), false, "warning")
        end
        local hunger = CharacterStat.HUNGER and stats:get(CharacterStat.HUNGER)
        if hunger and hunger > 0.5 then
            add(rows, enabled, "hunger", shortPercent(hunger), false, "warning")
        end
        local thirst = CharacterStat.THIRST and stats:get(CharacterStat.THIRST)
        if thirst and thirst > 0.5 then
            add(rows, enabled, "thirst", shortPercent(thirst), false, "warning")
        end
        local moodles = player.getMoodles and player:getMoodles()
        if MoodleType and MoodleType.TIRED and moodles
            and moodles:getMoodleLevel(MoodleType.TIRED) >= 3 then
            add(rows, enabled, "sleep", "SLEEP", false, "warning")
        end
    end
    local count = radarCount(now)
    add(rows, enabled, "radar", count)
    if (not enabled or enabled("threat")) and isTargeted(player) then
        add(rows, enabled, "threat", "TARGET", true)
    end
    return rows
end

function Data.stationaryRows(rows)
    local critical = {}
    for _, row in ipairs(rows) do
        if row.critical then critical[#critical + 1] = row end
    end
    return critical
end

return Data

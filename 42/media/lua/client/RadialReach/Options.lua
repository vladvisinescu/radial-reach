require "PZAPI/ModOptions"

local modOptions = PZAPI.ModOptions:create("RadialReach", "Radial Reach")
local sectors = {
    hideHotbar = modOptions:addTickBox("HideHotbar", "Hide vanilla hotbar", false,
        "Keep saved hotbar slots and number-key shortcuts active"),
    food = modOptions:addTickBox("FoodSector", "Show Food sector", true),
    context = modOptions:addTickBox("ContextSector", "Show Nearby actions sector", true),
    vehicle = modOptions:addTickBox("VehicleSector", "Show Vehicle sector", true),
    sideStatus = modOptions:addTickBox("SideStatus", "Show side status", true,
        "Compact conditional indicators beside the character"),
    sideStatusQuickHide = modOptions:addTickBox("SideStatusQuickHide",
        "Side: hide after 5 seconds", false,
        "When off, ordinary side status fades after 20 seconds"),
    ammo = modOptions:addTickBox("SideAmmo", "Side: ammo", true),
    jam = modOptions:addTickBox("SideJam", "Side: weapon jam", true),
    fireMode = modOptions:addTickBox("SideFireMode", "Side: fire mode", true),
    condition = modOptions:addTickBox("SideCondition", "Side: low weapon condition", true),
    light = modOptions:addTickBox("SideLight", "Side: active light charge", true),
    health = modOptions:addTickBox("SideHealth", "Side: low health", true),
    bleeding = modOptions:addTickBox("SideBleeding", "Side: bleeding", true),
    endurance = modOptions:addTickBox("SideEndurance", "Side: low endurance", true),
    hunger = modOptions:addTickBox("SideHunger", "Side: high hunger", true),
    thirst = modOptions:addTickBox("SideThirst", "Side: high thirst", true),
    sleep = modOptions:addTickBox("SideSleep", "Side: need sleep", true),
    radar = modOptions:addTickBox("SideRadar", "Side: Zom-Boy radar contacts", true),
    threat = modOptions:addTickBox("SideThreat", "Side: zombie targeting you", true),
    wound = modOptions:addTickBox("SideWound", "Side: serious wound", true),
}

local Options = {}

function Options.enabled(sector)
    return sectors[sector]:getValue()
end

return Options

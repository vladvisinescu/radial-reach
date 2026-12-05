require "PZAPI/ModOptions"

local modOptions = PZAPI.ModOptions:create("RadialReach", "Knox Deck")
local appearance = modOptions:addComboBox("Appearance", "Visual preset",
    "Changes wheel contrast, warning prominence and side-status opacity; indicator switches stay independent")
appearance:addItem("Quiet")
appearance:addItem("Balanced", true)
appearance:addItem("High visibility")
modOptions:addDescription(
    "Quiet: Softer wheel contrast, subtler warnings, dimmer side status. <LINE> " ..
    "Balanced (default): Standard contrast and brightness. <LINE> " ..
    "High visibility: Stronger contrast, clearer warnings, brighter side status.")
local profiles = {
    { contrast = 0.80, warning = 0.65, sideText = 0.45, sideIcon = 0.80 },
    { contrast = 1, warning = 1, sideText = 0.60, sideIcon = 1 },
    { contrast = 1.28, warning = 2, sideText = 0.95, sideIcon = 1 },
}
local sectors = {
    weaponHUD = modOptions:addTickBox("WeaponHUD", "Bottom-left weapon display", true,
        "Replace native held-item widgets with a quiet weapon, loaded/capacity and off-hand display"),
    sidebarWheel = modOptions:addTickBox("SidebarWheel", "Sidebar wheel for small-screen controllers",
        isSteamRunningOnSteamDeck(),
        "R1 switches wheels during controller play. Default on for Steam Deck."),
    showSidebarIcons = modOptions:addTickBox("ShowSidebarIcons", "Show left sidebar icons", false,
        "Keep the sidebar buttons visible and clickable while the controller wheel is enabled"),
    sidebarIconOpacity = modOptions:addSlider("SidebarIconOpacity", "Sidebar icon opacity",
        10, 100, 5, 60, "Icon opacity when showing the left sidebar alongside the controller wheel"),
    hideHotbar = modOptions:addTickBox("HideHotbar", "Hide vanilla hotbar", false,
        "Keep saved hotbar slots and number-key shortcuts active"),
    hideGameVersion = modOptions:addTickBox("HideGameVersion", "Hide game version number", false,
        "Hide the version text in the bottom-right corner during play"),
    compactControllerPrompts = modOptions:addTickBox("CompactControllerPrompts", "Compact gameplay controller hints",
        isSteamRunningOnSteamDeck(), "Show smaller labels in two groups along the bottom edge during play"),
    food = modOptions:addTickBox("FoodSector", "Show Essentials sector", true,
        "First aid, held-weapon reload actions, food portions and smoking"),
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

function Options.visual()
    return profiles[appearance:getValue()] or profiles[2]
end

function Options.enabled(sector)
    return sectors[sector]:getValue()
end

function Options.sidebarIconOpacity()
    return sectors.sidebarIconOpacity:getValue() / 100
end

return Options

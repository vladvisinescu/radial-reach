local Visibility = require "RadialReach/SidebarVisibility"
local Sidebar = {}
local labels = { invBtn = "IGUI_InventoryTooltip", healthBtn = "IGUI_HealthTooltip",
    craftingBtn = "IGUI_CraftingTooltip", buildBtn = "IGUI_Build_Name",
    movableBtn = "IGUI_MovableTooltip", searchBtn = "UI_investigate_area_window_title",
    zoneBtn = "IGUI_Zone_Name", farmingZoneBtn = "UI_FZ_SubMenu",
    mapBtn = "IGUI_ViewMap", debugBtn = "IGUI_DebugMenu",
    arfBtn = "IGUI_ARFRecording", lwTeamButton = "IGUI_LW_SideButton" }
local modes = { { "pickup", "IGUI_Pickup", "movableIconPickup" },
    { "place", "IGUI_Place", "movableIconPlace" },
    { "rotate", "IGUI_Rotate", "movableIconRotate" },
    { "scrap", "IGUI_Scrap", "movableIconScrap" },
    { "repair", "IGUI_Repair", "moveableIconRepair" } }

local function panelFor(player)
    local data = getPlayerData(player:getPlayerNum())
    return data and data.equipped
end
local function paginate(entries)
    if #entries <= 8 then return entries end
    local first, rest = {}, {}
    for i, entry in ipairs(entries) do
        if i <= 7 then first[i] = entry else rest[#rest + 1] = entry end
    end
    first[8] = { label = "More", navigation = "more", children = paginate(rest) }
    return first
end
local function entry(panel, field, label, texture)
    local button = panel[field]
    return { label = label, texture = texture or button.image,
        enabled = button.enable ~= false, action = "sidebar", sidebarPanel = panel,
        sidebarField = field, sidebarButton = button }
end

function Sidebar.entries(player)
    local panel, entries = panelFor(player), {}
    if not panel then return entries end
    for _, field in ipairs(Visibility.fields) do
        local button = panel[field]
        if button and Visibility.visible(panel, button) then
            local label = labels[field] and getText(labels[field]) or button.internal or field
            for _, tooltip in ipairs(panel.mouseOverList or {}) do
                if tooltip.object == button then label = tooltip.displayString; break end
            end
            -- Living World draws its icon itself instead of assigning ISButton.image.
            local texture = field == "lwTeamButton" and button.picture or nil
            local choice = entry(panel, field, label, texture)
            if field == "movableBtn" then
                choice.action, choice.children = nil, {}
                for _, mode in ipairs(modes) do
                    local child = entry(panel, field, getText(mode[2]), panel[mode[3]])
                    child.sidebarMode = mode[1]
                    choice.children[#choice.children + 1] = child
                end
            elseif field == "mapBtn" then
                choice.action, choice.children = nil, {}
                local map = entry(panel, field, getText("IGUI_ViewMap"))
                map.sidebarMap = "world"
                choice.children[1] = map
                if ISMiniMap.IsAllowed() then
                    local mini = entry(panel, field, getText("IGUI_ToggleMinimap"))
                    mini.sidebarMap = "mini"
                    choice.children[2] = mini
                end
            end
            entries[#entries + 1] = choice
        end
    end
    return paginate(entries)
end

function Sidebar.available(player, choice)
    local panel = panelFor(player)
    if not Visibility.active(player:getPlayerNum()) or player:isDead()
        or panel ~= choice.sidebarPanel or panel[choice.sidebarField] ~= choice.sidebarButton then return false end
    local button = choice.sidebarButton
    if not Visibility.visible(panel, button) or button.enable == false then return false end
    if choice.sidebarMode then return not player:getVehicle() end
    if choice.sidebarMap then
        return ISWorldMap.IsAllowed() and (choice.sidebarMap ~= "mini" or ISMiniMap.IsAllowed())
    end
    return button.onclick ~= nil
end

function Sidebar.execute(player, choice)
    if not Sidebar.available(player, choice) then return end
    if choice.sidebarMode then
        local playerNum = player:getPlayerNum()
        local cursor = getCell():getDrag(playerNum)
        if cursor and not cursor.isMoveableCursor then return end
        if not cursor then
            cursor = ISMoveableCursor:new(player)
            getCell():setDrag(cursor, playerNum)
        end
        cursor:setMoveableMode(choice.sidebarMode)
    elseif choice.sidebarMap == "mini" then
        ISMiniMap.ToggleMiniMap(player:getPlayerNum())
    else
        local button = choice.sidebarButton
        local args = button.onClickArgs or {}
        button.onclick(button.target, button, args[1], args[2], args[3], args[4])
    end
end
return Sidebar

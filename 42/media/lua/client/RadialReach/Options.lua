require "PZAPI/ModOptions"

local modOptions = PZAPI.ModOptions:create("RadialReach", "Radial Reach")
local sectors = {
    food = modOptions:addTickBox("FoodSector", "Show Food sector", true),
    context = modOptions:addTickBox("ContextSector", "Show Nearby actions sector", true),
    vehicle = modOptions:addTickBox("VehicleSector", "Show Vehicle sector", true),
}

local Options = {}

function Options.enabled(sector)
    return sectors[sector]:getValue()
end

return Options

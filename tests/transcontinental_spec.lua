local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Vehicle = require "RadialReach/Vehicle"
local player = F.player(0, {})
local truck = { hook = "TranscontinentalHitch" }
function truck:getScript()
    return { getAttachmentById = function(_, id) return id == self.hook end }
end
player.nearVehicle = truck
local zoom = {}
getTexture = function(path) assert(path == "media/ui/ZoomIn.png"); return zoom end
local menu = { slices = {} }
function menu:isReallyVisible() return false end
function menu:clear() self.slices = {} end
function menu:addToUIManager() error("native radial must stay hidden") end
getPlayerRadialMenu = function() return menu end
setJoypadFocus = function() error("native radial must not take focus") end
local builds, queued, dispatched = 0, {}, nil
TranscontinentalHitchAction = { new = function(_, current, towing, trailer, hook, trailerHook)
    return { player = current, truck = towing, trailer = trailer, hook = hook, trailerHook = trailerHook }
end }
local trailer = { name = "Ford trailer" }
-- Mirror the installed optional mod: each build adds a new closure that owns
-- the freshly discovered truck/trailer/hook arguments and queues its timed action.
ISVehicleMenu.showRadialMenu = function(current)
    builds = builds + 1
    menu:clear()
    if F.removed then return end
    local generation, currentTrailer = builds, trailer
    menu.slices[1] = { text = "Attach " .. currentTrailer.name, texture = F.texture or zoom,
        command = { function()
            dispatched = generation
            queued[#queued + 1] = TranscontinentalHitchAction:new(current, truck, currentTrailer,
                "TranscontinentalHitch", "TranscontinentalHitchtrailer")
        end, F.argument or current, F.extraArgument } }
end
local function entry() return Vehicle.entries(player)[1] end
local candidate = entry()
assert(candidate.transcontinentalHitch == TranscontinentalHitchAction)
assert(Vehicle.prepare(player, candidate), "a newly created hitch closure must revalidate")
Vehicle.execute(candidate)
assert(dispatched == builds and #queued == 1 and queued[1].player == player
    and queued[1].truck == truck and queued[1].trailer == trailer
    and queued[1].hook == "TranscontinentalHitch"
    and queued[1].trailerHook == "TranscontinentalHitchtrailer",
    "dispatch must queue the mod's timed action through the fresh closure")
Vehicle.execute(candidate)
assert(#queued == 1, "a prepared hitch callback must be consumed only once")

local function rejected(message)
    assert(not Vehicle.prepare(player, candidate), message)
    Vehicle.execute(candidate)
    assert(#queued == 1, "failed revalidation must clear the previously prepared hitch")
end
assert(Vehicle.prepare(player, candidate))
F.removed = true; rejected("a hitch no longer offered by the mod must be rejected"); F.removed = nil
trailer = { name = "Different trailer" }
rejected("a changed displayed trailer must not be selected silently")
trailer = queued[1].trailer
F.texture = {}; rejected("a different action icon must not bypass callback checks"); F.texture = nil
F.argument = {}; rejected("a different player argument must be rejected"); F.argument = nil
F.extraArgument = {}; rejected("a different callback signature must be rejected"); F.extraArgument = nil
player.nearVehicle = {}; rejected("changing the nearby truck must reject the old hitch")
player.nearVehicle = truck
truck.hook = nil; rejected("removing the truck's supported hitch must reject dispatch")
truck.hook = "trailerTruck"
assert(Vehicle.prepare(player, candidate), "the mod's alternate truck hook must remain supported")
local installedHitch = TranscontinentalHitchAction
TranscontinentalHitchAction = nil; rejected("removing the optional mod must reject its old action")
assert(not entry().transcontinentalHitch, "the mod must remain optional")
TranscontinentalHitchAction = installedHitch
player.vehicle = truck; rejected("entering the truck must reject an on-foot hitch action")
player.vehicle = nil
assert(#queued == 1, "availability checks must never queue hitch actions")
print("[RadialReach test] optional Transcontinental hitch closures and fresh dispatch passed")

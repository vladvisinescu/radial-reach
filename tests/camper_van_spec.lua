local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local CenterAction = require "RadialReach/CenterAction"
local player = F.player(0, {})
local vehicle, other = {}, {}
local accessible, capable, opened, reads = true, true, 0, 0
local function provider()
    return {
        hasCapability = function(name) return capable and name == "dashboard.open" end,
        canOpenDashboard = function(who, target)
            assert(who == player and target == vehicle)
            reads = reads + 1
            return accessible
        end,
        openDashboard = function(who, target)
            assert(who == player and target == vehicle)
            opened = opened + 1
            return true
        end,
    }
end
assert(not CenterAction.forOpening(player), "missing optional provider must leave no suggestion")
CamperVanUIAPI = provider()
player.nearVehicle = vehicle
local action = CenterAction.forOpening(player)
assert(action and action.kind == "camperDashboard" and opened == 0 and reads == 1)
assert(CenterAction.prepare(player, action))
CenterAction.execute(player, action)
assert(opened == 1, "confirmation opens only the selected camper")
accessible = false
assert(not CenterAction.prepare(player, action) and not CenterAction.forOpening(player))
CenterAction.execute(player, action)
assert(opened == 1, "lost access must also be rejected at dispatch")
accessible = true
player.nearVehicle = other
assert(not CenterAction.prepare(player, action), "changing nearby vehicle invalidates the shortcut")
player.nearVehicle = vehicle
CamperVanUIAPI = provider()
assert(not CenterAction.prepare(player, action), "provider replacement invalidates the shortcut")
capable = false
assert(not CenterAction.forOpening(player), "shared API alone must not imply client capability")
capable = true
player.vehicle = vehicle
action = CenterAction.forOpening(player)
assert(action and CenterAction.prepare(player, action), "dashboard must also work from a supported seat")
player.blockedMovement = true
assert(not CenterAction.prepare(player, action) and not CenterAction.forOpening(player))
player.blockedMovement, player.dead = false, true
assert(not CenterAction.prepare(player, action) and not CenterAction.forOpening(player))
player.dead, player.vehicle = false, nil
NomadWheelsAPI = {
    hasCapability = function() return true end,
    getExitEligibility = function() return nil end,
    getEntryEligibility = function() return {vehicleId=1, scriptName="Base.Van", interiorInstance=1} end,
}
assert(CenterAction.forOpening(player).kind == "rvEnter", "existing RV suggestion retains priority")
NomadWheelsAPI, CamperVanUIAPI = nil, nil
assert(not CenterAction.prepare(player, action) and not CenterAction.forOpening(player))
print("[RadialReach test] optional camper dashboard, seated access, stale targets and RV priority passed")

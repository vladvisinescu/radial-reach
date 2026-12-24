local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local CenterAction = require "RadialReach/CenterAction"
local player = F.player(0, {})
local other = F.player(1, {})
local entered, exited, toggled, builds = 0, 0, 0, 0
local texture, grey = {}, {}
getTexture = function(path) return path:find("Grey", 1, true) and grey or texture end
local selectedMap, inside, offered, disabled = true, false, true, false
local canonical, instance = "Base.VanChevy", 3
local roomLights = {}
local room = { getLightSwitches = function() return F.list(roomLights) end }
local square = { getX = function() return 10 end, getY = function() return 20 end,
    getZ = function() return 0 end, getRoom = function() return room end }
player.getCurrentSquare = function() return square end
local vehicle = {}
player.nearVehicle = vehicle
local radial = { slices = {}, isReallyVisible = function() return false end,
    addToUIManager = function() error("capturing a native menu must not show it") end,
    clear = function(self) self.slices = {} end }
getPlayerRadialMenu = function() return radial end
setJoypadFocus = function() error("capturing a native menu must not take focus") end
NomadWheelsAPI = {
    hasCapability = function() return true end,
    getPlayerContext = function()
        if selectedMap and inside then return {vehicleName=canonical, interiorInstance=instance} end
    end,
    getExitEligibility = function() return NomadWheelsAPI.getPlayerContext() end,
    getEntryEligibility = function()
        if selectedMap and not inside and offered and not disabled then
            return {vehicleId=42, scriptName="Base.VanChevy", interiorInstance=instance}
        end
    end,
    requestEnter = function(who) assert(who == player); entered = entered + 1 end,
    requestExit = function(who) assert(who == player); exited = exited + 1 end,
}
-- The migrated shortcut must never reconstruct the native radial.
ISVehicleMenu.showRadialMenu = function() builds = builds + 1; radial.slices = {} end
local y, x = CenterAction.forOpening(player)
assert(y and y.kind == "rvEnter" and not x and entered == 0,
    "an actually offered RV action must become Y without dispatch or duplicate capture")
assert(y.label == "Nomad Wheels" and y.hint == "Y: Enter RV")
assert(CenterAction.prepare(player, y))
CenterAction.execute(player, y)
assert(entered == 1, "enter through the freshly captured native RV callback")
disabled = true
assert(not CenterAction.prepare(player, y), "danger/access changes that grey the action must invalidate Y")
y = CenterAction.forOpening(player)
assert(not y, "a grey RV action is not an available shortcut")
disabled, offered = false, false
assert(not CenterAction.forOpening(player), "nearby supported vehicle alone must never fabricate entry")
offered = true
y = CenterAction.forOpening(player)
instance = 4
assert(not CenterAction.prepare(player, y), "changed target identity rejects stale confirmation")
instance = 3
selectedMap = false
assert(not CenterAction.prepare(player, y) and not CenterAction.forOpening(player),
    "an enabled mod without its interior map is insufficient")
selectedMap, inside = true, true
player.nearVehicle = nil
local function light(x)
    return {active = false, index = 0,
        getSquare = function() return {getX = function() return x end,
            getY = function() return 20 end, getZ = function() return 0 end} end,
        getObjectIndex = function(self) return self.index end,
        canSwitchLight = function(self) return not self.unavailable end,
        isActivated = function(self) return self.active end}
end
local near, far = light(12), light(17)
roomLights = {far, near}
ISWorldObjectContextMenu.onToggleLight = function(_, target, playerNum)
    assert(target == near and playerNum == 0)
    target.active = not target.active
    toggled = toggled + 1
end
y, x = CenterAction.forOpening(player)
assert(y.kind == "rvExit" and x.kind == "rvRoomLight" and x.target == near
    and x.hint == "X: Light on" and exited == 0 and toggled == 0,
    "inside an RV, Y exits and X targets the nearest switch in the loaded room without needing adjacent objects")
assert(y.label == "Nomad Wheels" and x.label == y.label and y.hint == "Y: Exit RV")
assert(CenterAction.prepare(player, x))
CenterAction.execute(player, x)
assert(toggled == 1 and near.active and not CenterAction.prepare(player, x),
    "light action uses vanilla and rejects changed toggle intent")
y, x = CenterAction.forOpening(player)
assert(x.hint == "X: Light off")
near.index = -1
assert(not CenterAction.prepare(player, x), "removed switch must not dispatch")
near.index, near.unavailable = 0, true
assert(not CenterAction.prepare(player, x), "unavailable switch must not dispatch")
near.unavailable = false
roomLights = {far}
assert(not CenterAction.prepare(player, x), "switch membership must be rechecked")
roomLights = {near, far}
instance = 4
assert(not CenterAction.prepare(player, y) and not CenterAction.prepare(player, x),
    "moving to a different interior invalidates both actions")
instance = 3
assert(CenterAction.prepare(player, y))
CenterAction.execute(player, y)
assert(exited == 1, "exit through the RV mod's guarded server request")
inside = false
assert(not CenterAction.prepare(player, y) and not CenterAction.prepare(player, x))
inside = true
roomLights = {}
y, x = CenterAction.forOpening(player)
assert(y.kind == "rvExit" and not x, "no loaded room switch means no fabricated light or dismantle shortcut")
player.dead = true
assert(not CenterAction.prepare(player, y))
player.dead, player.blockedMovement = false, true
assert(not CenterAction.prepare(player, y))
player.blockedMovement = false
NomadWheelsAPI = nil
assert(not CenterAction.forOpening(player), "optional integration must disappear completely without the RV mod")
print("[RadialReach test] optional RV entry/exit, room light, fresh eligibility and native dispatch passed")

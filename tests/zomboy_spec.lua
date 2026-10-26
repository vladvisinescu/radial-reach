local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local Providers = require "RadialReach/Providers"
local Session = require "RadialReach/Session"
local player = F.player(0, {})
player.nearVehicle = {}
local hotbar = F.hotbars[0]
local opens, worn = 0, true
getActivatedMods = function() error("Optional integration must not inspect mod ID strings") end
ZomBoyUI = setmetatable({}, {__index=function() error("Do not read Zom-Boy internals") end})
local function publish()
    ZomBoyAPI={hasCapability=function(cap) return cap=="terminal.open" end,
        canOpenTerminal=function(num) return num==0 and worn end,
        openTerminal=function(num) assert(num==0 and worn);opens=opens+1;return true end}
end
F.prompts[0].available = true
local function shortcut(entries)
    for index, entry in ipairs(entries) do
        if entry.action == "zomboy" then return entry, index end
    end
end
local original = Providers.build(player, 100)
assert(not shortcut(original) and #original==11,"Missing API must leave the wheel unchanged with empty Essentials hidden")
publish()
local entries = Providers.build(player, 100)
local entry,index=shortcut(entries)
assert(entry and entry.enabled and #entries==#original and original[index].slot==9
    and hotbar.attachedItems[9]==nil,"Borrow an unassigned sector without changing saved assignments")
assert(Providers.available(player,entry,100))
local session=Session.new(entries,0,0)
local angle=session.pages[1].angles[index].center
Session.sample(session,math.cos(angle),math.sin(angle))
assert(Session.highlighted(session)==entry)
for position,current in ipairs(entries) do
    if current.action=="context" then
        assert(math.abs(session.pages[1].angles[position].center-math.pi/2)<0.0001)
    end
end
Providers.execute(player,entry,"controller");Providers.execute(player,entry,"mouse")
assert(opens==2,"Both inputs must use the public open command")
player.vehicle={};assert(Providers.available(player,entry,101));player.vehicle=nil
worn=false
assert(not Providers.available(player,entry,102) and not shortcut(Providers.build(player,102)).enabled)
Providers.execute(player,entry)
assert(opens==2,"Removing the device must disable and revalidate a stale shortcut")
worn=true;player.dead=true
Providers.execute(player,entry);assert(opens==2);player.dead=nil
ZomBoyAPI=nil
assert(not Providers.available(player,entry,103) and not shortcut(Providers.build(player,103)))
Providers.execute(player,entry);assert(opens==2)
ZomBoyAPI={hasCapability=function() return false end}
assert(not shortcut(Providers.build(player,104)),"Old APIs must omit unsupported integration")
publish();ZomBoyAPI.openTerminal=nil
assert(not shortcut(Providers.build(player,105)),"Incomplete APIs must be ignored safely")
publish()
for slot=9,1,-1 do
    local item=F.item("Base.Item"..slot,"InventoryItem","Tool")
    player.inventory.values[#player.inventory.values+1]=item;hotbar.attachedItems[slot]=item
    entries=Providers.build(player,110+slot)
    assert(shortcut(entries) and #entries==(slot==1 and 12 or 11))
    for assigned,assignedItem in pairs(hotbar.attachedItems) do
        local found=false
        for _,current in ipairs(entries) do if current.slot==assigned and current.item==assignedItem then found=true end end
        assert(found,"Optional access must preserve every native assignment")
    end
end
local second=F.player(1,{})
assert(not shortcut(Providers.build(second,140)) and not Providers.available(second,entry,140))
ZomBoyAPI=nil
assert(#Providers.build(player,150)==11)
print("[RadialReach test] Optional public Zom-Boy API, worn-device revalidation and guarded dispatch passed")

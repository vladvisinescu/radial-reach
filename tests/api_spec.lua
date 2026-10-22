local root = (... and ... ~= "") and ... or "."
local F = assert(loadfile(root .. "/tests/support.lua"))(root)
local API = require "KnoxDeck_API"
local Providers = require "RadialReach/Providers"
local Session = require "RadialReach/Session"
local Center = require "RadialReach/CenterAction"
local player = F.player(0, {})
local calls, executed, target, allowed = 0, 0, "vehicle:7", true
local function state()
    calls = calls+1; return {available=allowed, targetKey=target, disabledReason="Move closer"}
end
local function execute(_, key) assert(key == target); executed=executed+1 end
assert(not API.registerAction("bad", {}))
assert(not API.registerAction("Example.sparse", {label="Bad",getState=state,children={
    [1]={id="Example.valid",label="Valid",getState=state,execute=execute},named={}}}),
    "malformed child arrays must fail atomically")
assert(API.registerAction("Example.menu", {label="Example", getState=state, children={
    {id="Example.open", label="Open", getState=state, execute=execute, suggestionPriority=10},
    {id="Example.failed", label="Failed", getState=function() error("unavailable") end, execute=execute},
}}))
assert(not API.registerAction("Example.open", {label="duplicate", getState=state, execute=execute}))
assert(calls == 0, "registration must never execute provider callbacks")
local snapshots = API.getActions(player)
assert(snapshots[1].children[2].enabled == true) -- deterministic ID order: failed then open
assert(snapshots[1].children[1].enabled == false)
snapshots[1].label="changed"
assert(API.getActions(player)[1].label == "Example")
local suggestion = assert(Center.pick(player, {}))
assert(suggestion.kind == "extension" and suggestion.entry.id == "Example.open")
assert(Center.prepare(player,suggestion))
Center.execute(player,suggestion)
assert(executed == 1)
target="vehicle:8"
assert(not Center.prepare(player,suggestion), "changed target prevents stale execution")
assert(not API._execute(player,suggestion.entry) and executed == 1)
target="vehicle:7"; allowed=false
assert(not Center.prepare(player,suggestion))
allowed=true
local rootEntries = Providers.build(player, F.now)
local gateway
for _,entry in ipairs(rootEntries) do if entry.action == "extensionRoot" then gateway=entry end end
assert(gateway and Providers.isMenu(gateway))
local menu = Providers.menuEntries(player,gateway,F.now)
assert(#menu == 1 and menu[1].action == "extensionMenu")
local session = Session.new(menu,0,0)
session.selected=1
assert(Session.enter(session) and #Session.page(session).entries == 2)
assert(Session.back(session) and session.needsCenter, "extension submenus preserve controller back/neutral behavior")
local before = calls
assert(API.unregisterAction("Example.menu"))
assert(not API._execute(player,suggestion.entry) and executed == 1 and calls == before,
    "unregister invalidates open menus before calling removed providers")
assert(API.registerAction("Example.menu", {label="Replacement",getState=state,execute=execute}))
assert(not API._prepare(player,suggestion.entry))
API.unregisterAction("Example.menu")
-- Bound root growth independently of extension count; every saved equipment entry survives.
local filled = {}
for i=1,12 do filled[i]={action="equipment",slot=i,item={}} end
for i=1,25 do assert(API.registerAction("Overflow.action"..i,{label="Action "..i,getState=state,execute=execute})) end
API._reserve(filled)
assert(#filled == 13 and filled[13].action == "extensionRoot")
for i=1,12 do assert(filled[i].action == "equipment" and filled[i].slot == i) end
local page = API._entries(player)
local total=0
while page do
    assert(#page <= 12)
    local more
    for _,entry in ipairs(page) do if entry.navigation == "more" then more=entry.children else total=total+1 end end
    page=more
end
assert(total == 25)
assert(API.registerAction("Failure.execute",{label="Failure",getState=state,execute=function() error("isolated") end}))
local failure
for _,entry in ipairs(API.getActions(player)) do if entry.id == "Failure.execute" then failure=entry end end
assert(not API._execute(player,failure))
print("[KnoxDeck test] bounded extension pages, retained equipment, copied snapshots, stale targets, callback isolation and navigation passed")

getTexture=function() error("missing icon resource") end
assert(API.registerAction("Example.icon",{label="Icon",icon="invalid",getState=state,execute=execute}))
assert(API._entries(player), "missing icon resources cannot break extension pages")

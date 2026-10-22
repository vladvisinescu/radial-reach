local api = require "KnoxDeck_API"
-- Optional Zom-Boy example: its public boundary checks device ownership/access.
local function state(player)
    local zb = ZomBoyAPI
    local ready = zb and zb.hasCapability("terminal.open") and zb.canOpenTerminal(player:getPlayerNum())
    return {available=ready == true, targetKey="terminal:" .. player:getPlayerNum(), disabledReason="Wear a Zom-Boy"}
end
local function open(player)
    if state(player).available then return ZomBoyAPI.openTerminal(player:getPlayerNum()) end
    return false
end
if api.hasCapability("actions.register") then
    api.registerAction("KnoxDeckExample.terminal", {label="Terminal shortcut", getState=state,
        execute=open, suggestionPriority=5})
    api.registerAction("KnoxDeckExample.tools", {label="Example tools", getState=state, children={
        {id="KnoxDeckExample.open", label="Open terminal", getState=state, execute=open},
    }})
end

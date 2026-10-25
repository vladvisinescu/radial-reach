local root=arg[1] or "."
local hidden=false
package.loaded["RadialReach/Options"]={enabled=function(key) assert(key=="hideHotbar");return hidden end}
local nativeCalls=0
local visibilityWrites={}
ISHotbar={update=function(self,argument)
    nativeCalls=nativeCalls+1
    assert(argument=="native argument")
    -- Vanilla keeps visibility unchanged with a controller connected, except
    -- for conditions such as driving. It may also return early for an action.
    if self.driving then self:setVisible(false) end
    if not self.busy then self.toolRender:setVisible(self.hovering or false) end
    return "native result"
end}
function ISHotbar:isVisible() return self.visible end
function ISHotbar:setVisible(value)
    visibilityWrites[#visibilityWrites+1]=value
    self.visible=value
end
local visibility=dofile(root.."/42/media/lua/client/RadialReach/HotbarVisibility.lua")
visibility.install()
local function hotbar(visible)
    return setmetatable({visible=visible,
        toolRender={setVisible=function(self,value) self.visible=value end},
        tooltipRender={setVisible=function(self,value) self.visible=value end}}, {__index=ISHotbar})
end
local function update(bar)
    local before=nativeCalls
    assert(ISHotbar.update(bar,"native argument")=="native result")
    assert(nativeCalls==before+1,"Native updates must run exactly once per wrapper call")
end
local bar=hotbar(true)
update(bar);assert(bar.visible and bar.radialReachHotbarVisible==nil)
hidden=true;bar.hovering=true
update(bar);assert(not bar.visible and not bar.toolRender.visible)
update(bar);assert(not bar.visible and bar.radialReachHotbarVisible==true)
hidden=false;update(bar)
assert(bar.visible and bar.toolRender.visible and bar.radialReachHotbarVisible==nil,
    "Disabling Hide Hotbar must restore a controller player's originally visible bar")
hidden=true;update(bar);bar.driving=true;update(bar)
hidden=false;update(bar);assert(not bar.visible,"Driving must keep native visibility hidden")
local nativeHidden=hotbar(false)
hidden=true;update(nativeHidden);hidden=false;update(nativeHidden)
assert(not nativeHidden.visible,"A bar already hidden by vanilla must stay hidden")
local other=hotbar(true)
hidden=true;update(other);update(nativeHidden)
hidden=false;update(nativeHidden);update(other)
assert(other.visible and not nativeHidden.visible,"Each player's visibility must restore independently")
hidden=true;update(other);other.busy=true
hidden=false;update(other)
assert(other.visible and not other.toolRender.visible,"Restoring the bar must not revive a stale tooltip")

-- Clean Hot Bar may reveal after our update, or from OnTick/OnPreUIDraw.
-- Observe actual visibility writes so a transient show followed by a hide fails.
local wrappedUpdate=ISHotbar.update
ISHotbar.update=function(self,...)
    local result=wrappedUpdate(self,...)
    if self.revealAfterUpdate then self:setVisible(true) end
    return result
end
local flashing=hotbar(true)
flashing.revealAfterUpdate=true
visibilityWrites={}
hidden=true
update(flashing)
assert(not flashing.visible,"A later update wrapper must not reveal a hidden hotbar")
flashing:setVisible(true)
assert(not flashing.visible,"An event outside update must not reveal a hidden hotbar")
update(flashing)
for _,value in ipairs(visibilityWrites) do
    assert(not value,"Hide Hotbar must never submit a transient visible frame")
end
flashing.revealAfterUpdate=false
hidden=false;update(flashing)
assert(flashing.visible,"Turning hiding off must restore the latest external visibility request")
hidden=true;update(flashing);flashing:setVisible(false)
hidden=false;update(flashing)
assert(not flashing.visible,"An external hide while suppressed must survive restoration")
hidden=true;update(flashing)
hidden=false;flashing:setVisible(true);update(flashing)
assert(flashing.visible,"An external change after disabling hiding must replace saved state")
hidden=true
flashing.tooltipRender.visible=true
update(flashing)
assert(not flashing.tooltipRender.visible,"Custom hotbar tooltips must hide with the panel")
print("[RadialReach test] Hotbar suppression, late visibility requests and native restoration passed")

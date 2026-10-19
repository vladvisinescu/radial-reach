local root=arg[1] or "."
local hidden=false
package.loaded["RadialReach/Options"]={enabled=function(key) assert(key=="hideHotbar");return hidden end}
local nativeCalls=0
ISHotbar={update=function(self,argument)
    nativeCalls=nativeCalls+1
    assert(argument=="native argument")
    -- Vanilla keeps visibility unchanged with a controller connected, except
    -- for conditions such as driving. It may also return early for an action.
    if self.driving then self:setVisible(false) end
    if not self.busy then self.toolRender:setVisible(self.hovering or false) end
    return "native result"
end}
local visibility=dofile(root.."/42/media/lua/client/RadialReach/HotbarVisibility.lua")
visibility.install()
local function hotbar(visible)
    return {visible=visible,isVisible=function(self) return self.visible end,
        setVisible=function(self,value) self.visible=value end,
        toolRender={setVisible=function(self,value) self.visible=value end}}
end
local function update(bar) assert(ISHotbar.update(bar,"native argument")=="native result") end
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
assert(nativeCalls==15,"Native updates must run exactly once per wrapper call")
print("[RadialReach test] Controller hotbar visibility restoration and native hiding passed")

local root = (... and ... ~= "") and ... or "."
package.path = root .. "/42/media/lua/client/?.lua;" .. package.path
isSteamRunningOnSteamDeck = function() return false end
getTexture = function(path) return { path = path } end
ISEquippedItem = { prerender = function() end }
local F = { now = 100, scans = 0, players = {}, data = {}, hotbars = {}, prompts = {} }
for _, name in ipairs({ "ISUI/ISInventoryPaneContextMenu", "ISUI/ISInventoryPane",
    "ISUI/ISPanelJoypad", "ISUI/ISPanel", "Hotbar/ISHotbar", "ISUI/ISDPadWheels", "ISUI/Gamepad/JoyPadSetup",
    "ISUI/ISUIHandler", "ISUI/ISEquippedItem", "Context/ISContextManager", "ISUI/ISContextMenu",
    "Vehicles/ISUI/ISVehicleMenu", "ISUI/ISWorldObjectContextMenu",
    "ISUI/ISToolTipInv", "ISUI/ISDisassembleMenu", "PZAPI/ModOptions", "XpSystem/ISUI/ISHealthPanel",
    "TimedActions/ISReloadWeaponAction" }) do
    package.preload[name] = function() return {} end
end
PZAPI = { ModOptions = { Data = {}, Dict = {} } }
function PZAPI.ModOptions:create(id, name)
    local options = { modOptionsID = id, name = name, dict = {} }
    function options:addTickBox(optionId, label, value)
        local option = { id = optionId, name = label, value = value }
        function option:getValue() return self.value end
        function option:setValue(newValue) self.value = newValue end
        self.dict[optionId] = option
        return option
    end
    function options:addDescription(text)
        self.descriptions = self.descriptions or {}
        self.descriptions[#self.descriptions + 1] = text
    end
    function options:addSlider(optionId, label, min, max, step, value)
        return self:addTickBox(optionId, label, value)
    end
    function options:addComboBox(optionId, label)
        local option = { id = optionId, name = label, selected = 1, values = {} }
        function option:getValue() return self.selected end
        function option:setValue(newValue) self.selected = newValue end
        function option:addItem(name, selected)
            self.values[#self.values + 1] = name
            if selected then self.selected = #self.values end
        end
        self.dict[optionId] = option
        return option
    end
    self.Dict[id] = options
    self.Data[#self.Data + 1] = options
    return options
end
instanceof = function(value, class) return value and value.kind == class end
ISToolTipInv = { render = function() end }
ISPanel = {}
function ISPanel:derive()
    local class = {}; class.__index = class
    return setmetatable(class, { __index = self })
end
function ISPanel.new(class, x, y, width, height)
    return setmetatable({ x = x, y = y, width = width, height = height,
        javaObject = { setConsumeMouseEvents = function(self, value) self.consume = value end } }, class)
end
function ISPanel:initialise() end
function ISPanel:instantiate() end
function ISPanel:backMost() self.backmost = true end
function ISPanel:addToUIManager() self.managed = true end
function ISPanel:setX(x) self.x = x end
function ISPanel:setY(y) self.y = y end
function ISPanel:setHeight(height) self.height = height end
function ISPanel:drawRect(x, y, width, height, alpha, red, green, blue)
    self.rects = self.rects or {}
    self.rects[#self.rects + 1] = { x = x, y = y, width = width, height = height,
        alpha = alpha, red = red, green = green, blue = blue }
end
function ISPanel:drawPolygon() end
function ISPanel:drawText(value, x, y, red, green, blue, alpha, font)
    self.texts = self.texts or {}
    self.texts[#self.texts + 1] = { value = value, x = x, y = y, side = "left",
        red = red, green = green, blue = blue, alpha = alpha, font = font }
end
function ISPanel:drawTextRight(value, x, y, red, green, blue, alpha, font)
    self.texts = self.texts or {}
    self.texts[#self.texts + 1] = { value = value, x = x, y = y, side = "right",
        red = red, green = green, blue = blue, alpha = alpha, font = font }
end
getTimestampMs = function() return F.now end
getSpecificPlayer = function(index) return F.players[index] end
getPlayerData = function(index) return F.data[index] end
getPlayerHotbar = function(index) return F.hotbars[index] end
getButtonPrompts = function(index) return F.prompts[index] end
ISVehicleMenu = { getVehicleToInteractWith = function(player)
    return player:getVehicle() or player.nearVehicle
end }
ISWorldObjectContextMenu = {}
ISHealthPanel = {}
ISContextMenu = {}
ISReloadWeaponAction = {}
getText = function(key) return key end
ItemTag = { SMOKABLE = "smokable" }
moduleDotType = function(module, name)
    return name:find(".", 1, true) and name or module .. "." .. name
end
getPlayerScreenLeft = function() return 0 end
getPlayerScreenTop = function() return 0 end
getPlayerScreenWidth = function() return 1280 end
getPlayerScreenHeight = function() return 800 end
isGamePaused = function() return F.paused or false end
getNumActivePlayers = function() return 1 end
isoToScreenX = function(_, x) return x end
isoToScreenY = function(_, _, y) return y end

function F.list(values)
    return { size = function() return #values end,
        get = function(_, index) return values[index + 1] end,
        getItemByIndex = function(_, index) return values[index + 1] end }
end
function F.container(items)
    return { values = items, getItems = function(self) F.scans = F.scans + 1; return F.list(self.values) end }
end
function F.item(fullType, kind, category)
    local item = { fullType = fullType, kind = kind or "InventoryItem", name = fullType,
        category = category or "Weapon", id = fullType, broken = false }
    function item:getFullType() return self.fullType end
    function item:getDisplayName() return self.name end
    function item:getTex() return nil end
    function item:getID() return self.id end
    function item:getDisplayCategory() return self.category end
    function item:IsWeapon() return self.category == "Weapon" or self.category == "ToolWeapon" end
    function item:isBroken() return self.broken end
    function item:getMaxDamage() return self.maxDamage or 1 end
    function item:isRanged() return self.ranged or false end
    function item:getCurrentAmmoCount() return self.ammo or 0 end
    function item:getMaxAmmo() return self.maxAmmo or 0 end
    function item:getAmmoType() return self.ammoType and { getItemKey = function() return self.ammoType end } end
    function item:getMagazineType() return self.magazineType end
    function item:isContainsClip() return self.containsClip or false end
    function item:getBestMagazine() return self.bestMagazine end
    function item:isJammed() return self.jammed or false end
    function item:haveChamber() return self.chamber or false end
    function item:isRoundChambered() return self.chambered or false end
    function item:getCondition() return self.condition or 10 end
    function item:getConditionMax() return self.maxCondition or 10 end
    function item:getInventory() return self.inventory end
    function item:getHungerChange() return self.hunger or -0.1 end
    function item:getBaseHunger() return self.baseHunger or self:getHungerChange() end
    function item:isIsCookable() return self.cookable or false end
    function item:isbDangerousUncooked() return self.dangerousUncooked or false end
    function item:isCooked() return self.cooked or false end
    function item:isBurnt() return self.burnt or false end
    function item:isRotten() return self.rotten or false end
    function item:getRequireInHandOrInventory() return self.required and F.list(self.required) or nil end
    function item:getModule() return self.fullType:match("^([^.]+)") end
    function item:getCurrentUsesFloat() return self.uses or 1 end
    function item:hasTag(tag) return self.tags and self.tags[tag] or false end
    function item:getOpeningRecipe() return self.opening end
    function item:getScriptItem()
        return { isCantEat = function() return self.cantEat end,
            getOpeningRecipe = function() return self.opening end }
    end
    return item
end
function F.player(index, items, worn)
    local player = { inventory = F.container(items), worn = worn or {}, index = index, aim = 0 }
    function player:getPlayerNum() return self.index end
    function player:getInventory() return self.inventory end
    function player:getWornItems() return F.list(self.worn) end
    function player:getPrimaryHandItem() return self.primary end
    function player:getSecondaryHandItem() return self.secondary end
    function player:isDead() return self.dead end
    function player:getVehicle() return self.vehicle end
    function player:getBodyDamage() return { getBodyParts = function() return F.list(self.bodyParts or {}) end } end
    function player:getUseableVehicle() return self.nearVehicle end
    function player:isBlockMovement() return self.blockedMovement or false end
    function player:setBlockMovement(value) self.blockedMovement = value end
    function player:getMoodles()
        return { getMoodleLevel = function() return self.foodEaten or 0 end }
    end
    function player:isKnownPoison(item) return item.knownPoison or false end
    function player:getCurrentSquare()
        return { getX = function() return 10 end, getY = function() return 20 end, getZ = function() return 0 end }
    end
    function player:setJoypadIgnoreAimUntilCentered() self.aim = self.aim + 1 end
    F.players[index] = player
    local function inventoryPage()
        return { inventoryPane = {}, isReallyVisible = function() return false end }
    end
    F.data[index] = { playerInventory = inventoryPage(), lootInventory = inventoryPage() }
    F.hotbars[index] = { attachedItems = {}, equips = 0, activations = 0,
        isAllowedToActivateSlot = function(self) return self.allowed ~= false end,
        equipItem = function(self, item) self.equips = self.equips + 1; self.equipped = item end,
        activateSlot = function(self, slot)
            self.activations = self.activations + 1
            self.activatedSlot = slot
            local item = self.attachedItems[slot]
            if item.activatable and not instanceof(item, "HandWeapon") then
                item.activated = not item.activated
            else
                self:equipItem(item)
            end
        end }
    F.prompts[index] = { calls = 0,
        getInteractOptionsButtonObjects = function(self) return self.available and { items = self.objects or {} } or nil end,
        interact = function(self) self.calls = self.calls + 1 end }
    return player
end
MoodleType = { FOOD_EATEN = "FOOD_EATEN" }
F.cell = { getDrag = function(_, playerNum) return F.drag and F.drag[playerNum] end }
getCell = function() return F.cell end
return F

-- Small client-only extension boundary. No callbacks run while the wheel is closed.
KnoxDeckAPI = KnoxDeckAPI or {}
local API = KnoxDeckAPI
API.API_VERSION = "1.0.0"
local roots, nodes, revision, count = {}, {}, 0, 0
local capabilities = { ["actions.register"] = true, ["actions.submenus"] = true,
    ["suggestions.register"] = true }
local function idValid(id)
    return type(id) == "string" and #id <= 80 and id:match("^[%w][%w_.%-]+%.[%w_.%-]+$") ~= nil
end
local function finite(n) return type(n) == "number" and n == n and math.abs(n) < math.huge end
local function copy(t)
    if type(t) ~= "table" then return t end
    local result = {}; for k,v in pairs(t) do result[k] = copy(v) end; return result
end
function API.getVersion() return API.API_VERSION end
function API.hasCapability(name) return capabilities[name] == true end
function API.getCapabilities() return copy(capabilities) end
function API.registerAction(id, definition)
    local pending, size = {}, 0
    local function validate(key, def, depth)
        if depth > 3 or not idValid(key) or nodes[key] or pending[key] or type(def) ~= "table"
            or type(def.label) ~= "string" or #def.label == 0 or #def.label > 48
            or (def.icon ~= nil and (type(def.icon) ~= "string" or #def.icon > 160))
            or type(def.getState) ~= "function" or (def.order ~= nil and not finite(def.order))
            or (def.suggestionPriority ~= nil and not finite(def.suggestionPriority)) then return nil end
        size = size + 1
        if count + size > 64 then return nil end
        local node = {id=key, label=def.label, icon=def.icon, order=def.order or 100,
            getState=def.getState, execute=def.execute, suggestionPriority=def.suggestionPriority,
            generation=revision+1}
        pending[key] = node
        if def.children ~= nil then
            if type(def.children) ~= "table" or #def.children < 1 or #def.children > 12
                or def.execute ~= nil or def.suggestionPriority ~= nil then return nil end
            local entries = 0
            for index in pairs(def.children) do
                if type(index) ~= "number" or index < 1 or index > #def.children
                    or index ~= math.floor(index) then return nil end
                entries = entries + 1
            end
            if entries ~= #def.children then return nil end
            node.children = {}
            for _, child in ipairs(def.children) do
                if type(child) ~= "table" then return nil end
                local entry = validate(child.id, child, depth+1)
                if not entry then return nil end
                node.children[#node.children+1] = entry
            end
        elseif type(def.execute) ~= "function" then return nil end
        return node
    end
    local node = validate(id, definition, 1)
    if not node then return false, "invalid_duplicate_or_limit" end
    revision = revision + 1
    roots[id] = node
    for key,value in pairs(pending) do nodes[key] = value end
    count = count + size
    return true
end
function API.unregisterAction(id)
    if not roots[id] then return false, "unknown_root" end
    local function remove(node)
        for _,child in ipairs(node.children or {}) do remove(child) end
        nodes[node.id] = nil; count = count-1
    end
    remove(roots[id]); roots[id] = nil; revision = revision+1
    return true
end
local function state(node, player)
    local ok, value = pcall(node.getState, player)
    if not ok or type(value) ~= "table" then return {available=false, disabledReason="Provider unavailable"} end
    local key = value.targetKey
    return { available=value.available == true and type(key) == "string" and #key > 0 and #key <= 128,
        targetKey=type(key) == "string" and key:sub(1,128) or nil,
        disabledReason=type(value.disabledReason) == "string" and value.disabledReason:sub(1,96) or "Unavailable" }
end
local function ordered(source)
    local result = {}; for _,node in pairs(source) do result[#result+1] = node end
    table.sort(result, function(a,b) return a.order == b.order and a.id < b.id or a.order < b.order end)
    return result
end
-- Presentation snapshots never expose callbacks, engine objects or the registry.
function API.getActions(player)
    local function snapshot(source, gates)
        local result = {}
        for _,node in ipairs(ordered(source)) do
            local current = state(node, player)
            local entry = { id=node.id, label=node.label, icon=node.icon, generation=node.generation,
                enabled=current.available, targetKey=current.targetKey, disabledReason=current.disabledReason,
                gates=copy(gates), suggestionPriority=node.suggestionPriority }
            if node.children and current.available then
                local inherited = copy(gates)
                inherited[#inherited+1] = {id=node.id,generation=node.generation,targetKey=current.targetKey}
                entry.children = snapshot(node.children, inherited)
            end
            result[#result+1] = entry
        end
        return result
    end
    return snapshot(roots, {})
end
local function matches(player, entry)
    local node = nodes[entry.id]
    if not node or node.generation ~= entry.generation then return false end
    local current = state(node, player)
    return current.available and current.targetKey == entry.targetKey
end
function API._prepare(player, entry)
    if not player or player:isDead() then return false end
    for _,gate in ipairs(entry.gates or {}) do if not matches(player,gate) then return false end end
    return matches(player,entry)
end
function API._execute(player, entry)
    if not API._prepare(player,entry) then return false, "stale_or_unavailable" end
    local node = nodes[entry.id]
    if not node or node.children then return false, "not_action" end
    local ok, result = pcall(node.execute, player, entry.targetKey)
    if not ok then print("[KnoxDeck] API action failed: " .. entry.id .. " // " .. tostring(result)) end
    return ok and result ~= false
end
local function paginate(entries)
    if #entries <= 12 then return entries end
    local page, rest = {}, {}
    for index,entry in ipairs(entries) do
        if index <= 11 then page[#page+1] = entry else rest[#rest+1] = entry end
    end
    page[12] = {label="More extensions", navigation="more", children=paginate(rest)}
    return page
end
local function wheelEntries(entries)
    for _,entry in ipairs(entries) do
        entry.action = entry.children and "extensionMenu" or "extension"
        if entry.icon and getTexture then
            local ok, texture = pcall(getTexture, entry.icon)
            if ok then entry.texture = texture end
        end
        if entry.children then entry.children = wheelEntries(entry.children) end
    end
    return paginate(entries)
end
function API._entries(player) return wheelEntries(API.getActions(player)) end
function API._reserve(entries)
    if count == 0 then return end
    local index
    for i=#entries,1,-1 do
        if entries[i].slot and entries[i].enabled == false and not entries[i].action then index=i; break end
    end
    entries[index or #entries+1] = {label="Extensions", action="extensionRoot", category="context"}
end
function API._suggestion(player)
    if count == 0 then return nil end
    local best
    local function visit(entries)
        for _,entry in ipairs(entries) do
            if entry.enabled and entry.suggestionPriority and not entry.children then
                if not best or entry.suggestionPriority > best.suggestionPriority then best=entry end
            end
            if entry.children then visit(entry.children) end
        end
    end
    visit(API._entries(player))
    if best then return {kind="extension", label=best.label, entry=best} end
end
return API

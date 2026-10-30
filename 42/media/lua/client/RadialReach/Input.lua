local Input = {}
local guards = {}
local watching = false

function Input.ownsMovementBlock(player)
    local guard = guards[player:getPlayerNum()]
    return guard ~= nil and guard.character == player and guard.ownsBlock and guard.wheel.open
end

-- Build 42's CarController reads RT, LT, B and steering directly, without
-- consulting setPlayerButtonsActive. BaseVehicle honors isBlockMovement for
-- new input samples. CarController is not exposed to Lua, even via its getter;
-- do not inspect it or try to reset its stored controls here.
local function held(guard)
    local data = getJoypadData(guard.playerNum)
    return data and data.id == guard.controllerId and
        (isJoypadRTPressed(data.id) or isJoypadLTPressed(data.id)
            or JoypadButton.B:isDown(data.id))
end

local function release(guard)
    if guard.ownsBlock then guard.character:setBlockMovement(false) end
    guards[guard.playerNum] = nil
    if watching then
        -- Build 42's Kahlua has pairs, but no global next function.
        for _ in pairs(guards) do return end
        Events.OnTick.Remove(Input.update)
        watching = false
    end
end

local function create(wheel)
    local data = getJoypadData(wheel.playerNum)
    local guard = { character = wheel.character, playerNum = wheel.playerNum,
        controllerId = data and data.id, wheel = wheel,
        ownsBlock = not wheel.character:isBlockMovement() }
    guards[wheel.playerNum] = guard
    wheel.inputGuard = guard
    if guard.ownsBlock then wheel.character:setBlockMovement(true) end
    return guard
end

function Input.capture(wheel)
    if not wheel.vehicleAtOpen and not guards[wheel.playerNum] then return end
    local guard = guards[wheel.playerNum]
    if guard and guard.character ~= wheel.character then release(guard); guard = nil end
    if not guard then guard = create(wheel) end
    guard.wheel = wheel
    wheel.inputGuard = guard
    if guard.ownsBlock then wheel.character:setBlockMovement(true) end
end

function Input.update()
    for _, guard in pairs(guards) do
        if not guard.wheel.open and (guard.character:isDead() or not held(guard)) then
            release(guard)
        end
    end
end

function Input.close(wheel)
    local guard = wheel.inputGuard
    -- On foot a confirming RT can become an attack as soon as focus clears.
    if not guard and wheel.controllerId and isJoypadRTPressed(wheel.controllerId) then
        guard = create(wheel)
    end
    if guard and guard.wheel == wheel and (guard.character:isDead() or not held(guard)) then
        release(guard)
    elseif guard and not watching then
        Events.OnTick.Add(Input.update)
        watching = true
    end
end

function Input.disconnect(id)
    for _, guard in pairs(guards) do
        if guard.controllerId == id then release(guard) end
    end
end

-- Native Exit checks isBlockMovement itself. Remove only our own block for
-- synchronous dispatch, then protect the remaining trigger/button hold again.
function Input.dispatch(wheel, callback, ...)
    local guard = guards[wheel.playerNum]
    if not guard or not guard.ownsBlock then return callback(...) end
    guard.character:setBlockMovement(false)
    local ok, result = pcall(callback, ...)
    if guards[wheel.playerNum] == guard then
        if guard.character:isBlockMovement() then
            guard.ownsBlock = false -- native UI took responsibility for blocking
        else
            guard.character:setBlockMovement(true)
        end
    end
    if not ok then error(result) end
    return result
end

return Input

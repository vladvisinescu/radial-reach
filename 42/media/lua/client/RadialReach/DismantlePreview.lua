local DismantlePreview = {}

local function fromGrid(grid)
    if not grid then return nil end
    local parts = {}
    local left, top, right, bottom = math.huge, math.huge, -math.huge, -math.huge
    -- Match vanilla's tile preview order and project each tile onto the screen.
    for z = 0, grid:getLevels() - 1 do
        for y = 0, grid:getHeight() - 1 do
            for x = 0, grid:getWidth() - 1 do
                local sprite = grid:getSprite(x, y, z)
                if sprite then
                    local texture = getTexture(sprite:getName())
                    if not texture then return nil end
                    local part = {
                        texture = texture,
                        x = IsoUtils.XToScreen(x, y, z, 0) + texture:getOffsetX(),
                        y = IsoUtils.YToScreen(x, y, z, 0) + texture:getOffsetY(),
                        width = texture:getWidth(),
                        height = texture:getHeight(),
                    }
                    parts[#parts + 1] = part
                    left, top = math.min(left, part.x), math.min(top, part.y)
                    right, bottom = math.max(right, part.x + part.width), math.max(bottom, part.y + part.height)
                end
            end
        end
    end
    if #parts < 2 or right <= left or bottom <= top then return nil end
    return { parts = parts, left = left, top = top, width = right - left, height = bottom - top }
end

function DismantlePreview.resolve(moveProps)
    -- In the isometric view, east faces down-right and south faces down-left.
    local faces = moveProps.getFaces and moveProps:getFaces() or {}
    local worldName = moveProps.spriteName
    local worldGrid = moveProps.sprite and moveProps.sprite:getSpriteGrid()
    local fallback
    for _, name in ipairs({ faces.E or false, faces.S or false, worldName or false }) do
        if name and name ~= "" then
            fallback = fallback or getTexture(name)
            if worldGrid then
                local sprite = moveProps.sprite
                if name ~= worldName then sprite = getSprite(name) end
                -- A facing without a full grid may still have a usable tile texture.
                local grid = sprite and sprite:getName() == name and sprite:getSpriteGrid()
                local preview = fromGrid(grid)
                if preview then return fallback, preview end
            elseif fallback then
                return fallback
            end
        end
    end
    return fallback
end

function DismantlePreview.draw(panel, preview, centerX, centerY, size, alpha)
    local scale = size / math.max(preview.width, preview.height)
    local x = centerX - preview.width * scale / 2
    local y = centerY - preview.height * scale / 2
    for _, part in ipairs(preview.parts) do
        panel:drawTextureScaled(part.texture, x + (part.x - preview.left) * scale,
            y + (part.y - preview.top) * scale, part.width * scale, part.height * scale, alpha, 1, 1, 1)
    end
end

return DismantlePreview

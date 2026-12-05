require "ISUI/ISButtonPrompt"
local Options = require "RadialReach/Options"

local ControllerPrompts = {}
local iconCell, iconSize, labelInset = 36, 24, 6
local bottomInset, groupGap, hotbarGap = 12, 12, 7
local cornerSize, boxSize = 9, 20
local boxCuts = { 0, cornerSize, boxSize - cornerSize, boxSize }
local glyphFields = { "buttonX", "buttonY", "buttonLB", "buttonA", "buttonB", "buttonRB" }
local glyphLabels = { A = true, B = true, X = true, Y = true, LB = true, RB = true }
local boxTexture, circleTexture

local function drawBox(panel, x, y, width, height)
    boxTexture = boxTexture or getTexture("media/textures/RadialReach/ControllerHintBox.png")
    local columns = { 0, cornerSize, width - cornerSize, width }
    local rows = { 0, cornerSize, height - cornerSize, height }
    -- Stretch only the center and straight edges, keeping the round corners at native size.
    for row = 1, 3 do
        for column = 1, 3 do
            panel:drawSubTexture(boxTexture, boxCuts[column], boxCuts[row],
                boxCuts[column + 1] - boxCuts[column], boxCuts[row + 1] - boxCuts[row],
                x + columns[column], y + rows[row], columns[column + 1] - columns[column], rows[row + 1] - rows[row],
                1, 1, 1, 1)
        end
    end
end

local function divider(panel, x, y, width, height)
    panel:drawRect(x, y, width, height, 0.38, 223 / 255, 212 / 255, 187 / 255)
end

local function drawGlyph(panel, prompt, x, y, manager, drawText)
    circleTexture = circleTexture or getTexture("media/textures/RadialReach/HeldItemCircle.png")
    panel:drawTextureScaledAspect(circleTexture, x, y, iconSize, iconSize, prompt.alpha, 1, 1, 1)
    local texture = prompt.texture
    local prefix = type(texture) == "table" and texture.getFileNamePrefix and texture:getFileNamePrefix()
    local glyph = (prefix == "STEAMDECK" or prefix == "XBOX") and texture.suffix
    if glyph and glyphLabels[glyph] then
        local font = UIFont.NewSmall
        local width = manager:MeasureStringX(font, glyph)
        local height = manager:getFontFromEnum(font):getLineHeight()
        drawText(panel, glyph, math.floor(x + (iconSize - width) / 2), math.floor(y + (iconSize - height) / 2),
            232 / 255, 220 / 255, 192 / 255, prompt.alpha, font)
    else
        panel:drawTextureScaledAspect(texture, x + 3, y + 3, iconSize - 6, iconSize - 6, prompt.alpha,
            prompt.r or 1, prompt.g or 1, prompt.b or 1)
    end
end

local function measure(group, stacked, rowHeight)
    local width = 0
    for _, prompt in ipairs(group.prompts) do
        width = stacked and math.max(width, prompt.width) or width + prompt.width
    end
    group.width = width
    group.height = rowHeight * (stacked and #group.prompts or 1)
end

local function place(panel, left, right, stacked, rowHeight)
    local playerNum = panel.player
    local screenLeft = getPlayerScreenLeft(playerNum)
    measure(left, stacked, rowHeight)
    measure(right, stacked, rowHeight)
    left.x = screenLeft + panel.lmargin
    right.x = screenLeft + getPlayerScreenWidth(playerNum) - panel.rmargin - right.width
    if left.x + left.width + groupGap > right.x then return false end

    local bottom = getPlayerScreenTop(playerNum) + getPlayerScreenHeight(playerNum) - bottomInset
    local hotbar = getPlayerHotbar(playerNum)
    if hotbar and hotbar:isVisible() and bottom > hotbar:getY() then
        for _, group in ipairs({ left, right }) do
            if group.width > 0 and group.x < hotbar:getRight() and group.x + group.width > hotbar:getX()
                and bottom - group.height < hotbar:getBottom() then
                bottom = hotbar:getY() - hotbarGap
                break
            end
        end
    end
    left.y, right.y = bottom - left.height, bottom - right.height
    return bottom - math.max(left.height, right.height) >= panel:getTopOf() - 8
end

local function drawGroup(panel, group, stacked, rowHeight, textHeight, originalHeight, manager, drawText, drawTextRight)
    if group.width == 0 then return end
    drawBox(panel, group.x, group.y, group.width, group.height)
    local right = group.right
    local cursor = right and group.x + group.width or group.x
    for index, prompt in ipairs(group.prompts) do
        local width = stacked and group.width or prompt.width
        local x = right and cursor - width or cursor
        local y = group.y + (stacked and (#group.prompts - index) * rowHeight or 0)
        if index > 1 then
            if stacked then
                divider(panel, x + 1, y + rowHeight, width - 2, 1)
            else
                divider(panel, cursor, y + 1, 1, rowHeight - 2)
            end
        end
        local boundary = right and x + width - iconCell or x + iconCell
        divider(panel, boundary, y + 1, 1, rowHeight - 2)
        local iconX = (right and boundary or x) + (iconCell - iconSize) / 2
        -- Native X/A presses shift the glyph down and right. Keep the movement inside its cell.
        local offset = prompt.iconY + prompt.texture:getHeight() / 2 - prompt.labelY - originalHeight / 2
        offset = math.max(0, math.min(3, offset))
        drawGlyph(panel, prompt, math.floor(iconX + offset),
            math.floor(y + (rowHeight - iconSize) / 2 + offset), manager, drawText)
        local labelX = boundary + (right and -labelInset or labelInset)
        local labelY = math.floor(y + (rowHeight - textHeight) / 2)
        local drawLabel = right and drawTextRight or drawText
        drawLabel(panel, prompt.label, labelX + 2, labelY + 2, 0, 0, 0, prompt.labelAlpha * 0.45, UIFont.NewMedium)
        drawLabel(panel, prompt.label, labelX + 1, labelY + 1, 0, 0, 0, prompt.labelAlpha * 0.95, UIFont.NewMedium)
        drawLabel(panel, prompt.label, labelX, labelY, prompt.labelR, prompt.labelG, prompt.labelB,
            prompt.labelAlpha, UIFont.NewMedium)
        if not stacked then cursor = cursor + (right and -width or width) end
    end
end

local function drawBoxed(panel, prompts, drawText, drawTextRight)
    local manager = getTextManager()
    local textHeight = manager:getFontFromEnum(UIFont.NewMedium):getLineHeight()
    local originalHeight = manager:getFontFromEnum(UIFont.NewLarge):getLineHeight()
    local rowHeight = math.max(34, textHeight + 6)
    local left, right = { prompts = {} }, { prompts = {}, right = true }
    for _, prompt in ipairs(prompts) do
        prompt.width = iconCell + 2 * labelInset + manager:MeasureStringX(UIFont.NewMedium, prompt.label)
        local group = prompt.right and right or left
        group.prompts[#group.prompts + 1] = prompt
    end
    local stacked = Options.stackControllerHints()
    if not place(panel, left, right, stacked, rowHeight) then
        if stacked or not place(panel, left, right, true, rowHeight) then return false end
        stacked = true
    end
    drawGroup(panel, left, stacked, rowHeight, textHeight, originalHeight, manager, drawText, drawTextRight)
    drawGroup(panel, right, stacked, rowHeight, textHeight, originalHeight, manager, drawText, drawTextRight)
    return true
end

function ControllerPrompts.install()
    local prerender = ISButtonPrompt.prerender
    ISButtonPrompt.prerender = function(self, ...)
        local mode = Options.controllerHintMode()
        if mode == "vanilla" or self.player == nil or getFocusForPlayer(self.player) then
            return prerender(self, ...)
        end

        local drawTexture, drawText, drawTextRight = self.drawTexture, self.drawText, self.drawTextRight
        local ownTexture = rawget(self, "drawTexture")
        local ownText, ownTextRight = rawget(self, "drawText"), rawget(self, "drawTextRight")
        local prompts, icon = {}, nil
        local function drawIcon(prompt)
            drawTexture(self, prompt.texture, prompt.iconX, prompt.iconY, prompt.alpha, prompt.r, prompt.g, prompt.b)
        end
        local function flushIcon()
            if not icon then return end
            drawIcon(icon)
            icon = nil
        end
        -- Native prerender draws each gameplay glyph immediately before its translated label.
        self.drawTexture = function(panel, texture, x, y, alpha, r, g, b)
            flushIcon()
            if texture then
                for _, field in ipairs(glyphFields) do
                    if texture == panel[field] then
                        icon = { texture = texture, iconX = x, iconY = y, alpha = alpha, r = r, g = g, b = b }
                        return
                    end
                end
            end
            return drawTexture(panel, texture, x, y, alpha, r, g, b)
        end
        local function captureLabel(draw, alignRight)
            return function(panel, label, x, y, r, g, b, alpha, font)
                if icon and label and label ~= "" and font == UIFont.NewLarge then
                    if mode == "boxed" then
                        icon.right, icon.label, icon.labelX, icon.labelY = alignRight, label, x, y
                        icon.labelR, icon.labelG, icon.labelB, icon.labelAlpha = r, g, b, alpha
                        prompts[#prompts + 1] = icon
                    end
                    icon = nil
                    return
                end
                flushIcon()
                return draw(panel, label, x, y, r, g, b, alpha, font)
            end
        end
        self.drawText = captureLabel(drawText, false)
        self.drawTextRight = captureLabel(drawTextRight, true)
        local ok, result = pcall(prerender, self, ...)
        self.drawTexture, self.drawText, self.drawTextRight = ownTexture, ownText, ownTextRight
        if not ok then error(result) end
        flushIcon()
        if #prompts > 0 and not drawBoxed(self, prompts, drawText, drawTextRight) then
            for _, prompt in ipairs(prompts) do
                drawIcon(prompt)
                local drawLabel = prompt.right and drawTextRight or drawText
                drawLabel(self, prompt.label, prompt.labelX, prompt.labelY,
                    prompt.labelR, prompt.labelG, prompt.labelB, prompt.labelAlpha, UIFont.NewLarge)
            end
        end
        return result
    end
end

return ControllerPrompts

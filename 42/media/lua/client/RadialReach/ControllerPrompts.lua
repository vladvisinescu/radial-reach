require "ISUI/ISButtonPrompt"
local Options = require "RadialReach/Options"

local ControllerPrompts = {}
local iconGap, promptGap, bottomInset = 7, 16, 12

local function drawRow(panel, prompts, left, right, drawTexture)
    local playerNum = panel.player
    local leftEdge = getPlayerScreenLeft(playerNum) + panel.lmargin
    local rightEdge = getPlayerScreenLeft(playerNum) + getPlayerScreenWidth(playerNum) - panel.rmargin
    local manager = getTextManager()
    local font = UIFont.NewMedium
    local lineHeight = manager:getFontFromEnum(font):getLineHeight()
    local originalHeight = manager:getFontFromEnum(UIFont.NewLarge):getLineHeight()
    local rowHeight = lineHeight
    local leftWidth, rightWidth = 0, 0
    for _, prompt in ipairs(prompts) do
        prompt.iconWidth = prompt.texture:getWidth()
        prompt.iconHeight = prompt.texture:getHeight()
        prompt.width = prompt.iconWidth + iconGap + manager:MeasureStringX(font, prompt.label)
        rowHeight = math.max(rowHeight, prompt.iconHeight)
        if prompt.right then
            rightWidth = rightWidth + prompt.width + promptGap
        else
            leftWidth = leftWidth + prompt.width + promptGap
        end
    end
    local leftEnd = leftEdge + math.max(0, leftWidth - promptGap)
    local rightStart = rightEdge - math.max(0, rightWidth - promptGap)
    if leftEnd + promptGap > rightStart then return false end

    local y = getPlayerScreenTop(playerNum) + getPlayerScreenHeight(playerNum) - bottomInset - rowHeight
    local hotbar = getPlayerHotbar(playerNum)
    if hotbar and hotbar:isVisible() and y + rowHeight > hotbar:getY() and y < hotbar:getBottom() then
        local leftOverlap = leftWidth > 0 and leftEnd > hotbar:getX() and leftEdge < hotbar:getRight()
        local rightOverlap = rightWidth > 0 and rightEdge > hotbar:getX() and rightStart < hotbar:getRight()
        if leftOverlap or rightOverlap then y = hotbar:getY() - iconGap - rowHeight end
    end
    if y < panel:getTopOf() then return false end

    local labelY = math.floor(y + (rowHeight - lineHeight) / 2)
    for _, prompt in ipairs(prompts) do
        local iconX, labelX
        if prompt.right then
            iconX = rightEdge - prompt.iconWidth
            labelX = iconX - iconGap
            rightEdge = rightEdge - prompt.width - promptGap
        else
            iconX = leftEdge
            labelX = iconX + prompt.iconWidth + iconGap
            leftEdge = leftEdge + prompt.width + promptGap
        end
        -- Build 42 shifts the pressed X/A glyph down and right by the same amount.
        local offset = prompt.iconY + prompt.iconHeight / 2 - prompt.labelY - originalHeight / 2
        local iconY = math.floor(y + (rowHeight - prompt.iconHeight) / 2 + offset)
        drawTexture(panel, prompt.texture, iconX + offset, iconY, prompt.alpha, prompt.r, prompt.g, prompt.b)
        local drawLabel = prompt.right and right or left
        drawLabel(panel, prompt.label, labelX, labelY, prompt.labelR, prompt.labelG, prompt.labelB, prompt.labelAlpha, font)
    end
    return true
end

function ControllerPrompts.install()
    local prerender = ISButtonPrompt.prerender
    ISButtonPrompt.prerender = function(self, ...)
        if not Options.enabled("compactControllerPrompts") or self.player == nil or getFocusForPlayer(self.player) then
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
            if texture and (texture == panel.buttonX or texture == panel.buttonY or texture == panel.buttonLB
                or texture == panel.buttonA or texture == panel.buttonB or texture == panel.buttonRB) then
                icon = { texture = texture, iconX = x, iconY = y, alpha = alpha, r = r, g = g, b = b }
                return
            end
            return drawTexture(panel, texture, x, y, alpha, r, g, b)
        end
        local function captureLabel(draw, alignRight)
            return function(panel, label, x, y, r, g, b, alpha, font)
                if icon and label and label ~= "" and font == UIFont.NewLarge then
                    icon.right, icon.label, icon.labelX, icon.labelY = alignRight, label, x, y
                    icon.labelR, icon.labelG, icon.labelB, icon.labelAlpha = r, g, b, alpha
                    prompts[#prompts + 1] = icon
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
        if #prompts > 0 and not drawRow(self, prompts, drawText, drawTextRight, drawTexture) then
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

local _, ns = ...
local themes = {
    order = {"classic", "line", "groups", "gold"},
    names = {classic="经典彩线", line="细线文字", groups="分组按钮", gold="金边页签"},
}
ns.ChannelBarThemes = themes

-- The inset corners stay six UI units wide at every button size. Only the
-- middle strips stretch. The same art works for an individual tab or a tall group.
local atlas = "Interface\\AddOns\\TinyUI\\ChannelBar\\Themes.tga"
local cells = {group=0, focus=1, tab=2, hoverTab=3, activeTab=4}
local cuts = {0, 12, 20, 32}
local horizontal = {{"LEFT",0,"LEFT",6}, {"LEFT",6,"RIGHT",-6}, {"RIGHT",-6,"RIGHT",0}}
local vertical = {{"TOP",0,"TOP",-6}, {"TOP",-6,"BOTTOM",6}, {"BOTTOM",6,"BOTTOM",0}}

local function showArt(owner, cell, red, green, blue, alpha)
    local art = owner.channelArt
    if not art then
        art = {pieces={}}
        owner.channelArt = art
        for _, y in ipairs(vertical) do
            for _, x in ipairs(horizontal) do
                local piece = owner:CreateTexture(nil, "ARTWORK", nil, -1)
                piece:SetTexture(atlas)
                piece:SetPoint("TOPLEFT", owner, y[1] .. x[1], x[2], y[2])
                piece:SetPoint("BOTTOMRIGHT", owner, y[3] .. x[3], x[4], y[4])
                art.pieces[#art.pieces+1] = piece
            end
        end
    end
    local newCell = art.cell ~= cell
    local newTint = art.red ~= red or art.green ~= green or art.blue ~= blue or art.alpha ~= alpha
    if art.shown and not newCell and not newTint then return end
    local left, top = (cell % 3) * 36 + 2, math.floor(cell / 3) * 36 + 2
    for i, piece in ipairs(art.pieces) do
        if newCell then
            local col, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
            piece:SetTexCoord((left + cuts[col])/128, (left + cuts[col+1])/128,
                (top + cuts[row])/128, (top + cuts[row+1])/128)
        end
        if newTint then piece:SetVertexColor(red, green, blue, alpha) end
        if not art.shown then piece:Show() end
    end
    art.cell, art.red, art.green, art.blue, art.alpha = cell, red, green, blue, alpha
    art.shown = true
end

local function hideArt(owner)
    local art = owner.channelArt
    if not art or not art.shown then return end
    for _, piece in ipairs(art.pieces) do piece:Hide() end
    art.shown = false
end

function themes.ArrangeButton(button, theme, width)
    if button.channelTheme ~= theme then
        button.channelTheme = theme
        button.base:SetShown(theme == "classic")
        button.fill:SetShown(theme == "classic" or theme == "line")
        button.accent:SetShown(theme == "classic")
        button.accent:ClearAllPoints()
        if theme == "classic" then
            button.accent:SetPoint("BOTTOMLEFT")
            button.accent:SetPoint("BOTTOMRIGHT")
        elseif theme == "line" then
            button.accent:SetPoint("BOTTOM", button, "BOTTOM", 0, 0.5)
            button.accent:SetHeight(2)
        end
        if theme == "classic" or theme == "line" then hideArt(button) end
    end
    if theme == "line" then button.accent:SetWidth(math.min(26, math.max(11, width - 13))) end
end

function themes.PaintButton(button, active, r, g, b)
    local theme, hover = button.channelTheme, button.hover
    if theme == "classic" then
        button.base:SetColorTexture(1, 1, 1, hover and 0.10 or 0.045)
        button.fill:SetColorTexture(r, g, b, active and 0.30 or (hover and 0.14 or 0))
        button.accent:SetColorTexture(r, g, b, active and 1 or 0.8)
        button.accent:SetHeight(active and 3 or 2)
    elseif theme == "line" then
        button.fill:SetColorTexture(1, 1, 1, hover and 0.07 or 0)
        button.accent:SetShown(active)
        if active then button.accent:SetColorTexture(r, g, b, 1) end
    elseif theme == "groups" then
        if active or hover then
            showArt(button, cells.focus, r, g, b, active and 1 or 0.32)
        else
            hideArt(button)
        end
    elseif theme == "gold" then
        local cell = active and cells.activeTab or (hover and cells.hoverTab or cells.tab)
        showArt(button, cell, 1, 1, 1, 1)
    end
end

-- Segment frames sit below the buttons. Recycle them across group changes,
-- row wraps, rotation and theme switches; they never handle mouse events.
function themes.BeginSegment(bar, index, x, y)
    bar.themeSegments = bar.themeSegments or {}
    local segment = bar.themeSegments[index]
    if not segment then
        segment = CreateFrame("Frame", nil, bar)
        segment:SetFrameLevel(bar:GetFrameLevel())
        segment:EnableMouse(false)
        bar.themeSegments[index] = segment
    end
    segment:ClearAllPoints()
    segment:SetPoint("TOPLEFT", bar, "TOPLEFT", x, -y)
    segment.startX, segment.startY = x, y
    segment.spanWidth, segment.spanHeight = 0, 0
    return segment
end

function themes.FinishSegments(bar, count, theme, isVertical)
    local segments = bar.themeSegments
    if not segments then return end
    for i = 1, count do
        local segment = segments[i]
        segment:SetSize(segment.spanWidth, segment.spanHeight)
        if theme == "groups" then
            if segment.rail then segment.rail:Hide() end
            showArt(segment, cells.group, 1, 1, 1, 1)
        else
            hideArt(segment)
            if not segment.rail then
                segment.rail = segment:CreateTexture(nil, "ARTWORK")
                segment.rail:SetPoint("BOTTOMLEFT")
                segment.rail:SetColorTexture(0.65, 0.53, 0.31, 0.53)
            end
            segment.rail:SetSize(isVertical and 1 or segment.spanWidth,
                isVertical and segment.spanHeight or 1)
            segment.rail:Show()
        end
        segment:Show()
    end
    for i = count + 1, bar.visibleSegments or 0 do segments[i]:Hide() end
    bar.visibleSegments = count
end

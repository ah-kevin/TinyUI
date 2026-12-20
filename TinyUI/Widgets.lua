-- The settings hub owns its controls; no global templates or hooks on other addons.
local ui = {}
TinyUI.UI = ui

local textStyles = {
    body =    { "GameFontHighlight",      0.865, 0.902, 0.93 },
    title =   { "GameFontNormalLarge",    0.96,  0.975, 1 },
    section = { "GameFontNormal",         0.97,  0.822, 0.553 },
    muted =   { "GameFontHighlightSmall", 0.655, 0.731, 0.799 },
    accent =  { "GameFontHighlight",      0.42,  0.907, 0.837 },
    warn =    { "GameFontHighlightSmall", 1,     0.785, 0.437 },
}

function ui.Label(parent, text, x, y, width, kind)
    local style = textStyles[kind or "body"]
    local label = parent:CreateFontString(nil, "OVERLAY", style[1])
    label:SetPoint("TOPLEFT", x, -y)
    label:SetJustifyH("LEFT")
    if width then label:SetWidth(width) end
    label:SetTextColor(style[2], style[3], style[4])
    label:SetText(text or "")
    return label
end

function ui.Fill(frame, layer, r, g, b, a)
    local fill = frame:CreateTexture(nil, layer)
    fill:SetAllPoints()
    fill:SetColorTexture(r, g, b, a or 1)
    return fill
end

function ui.Rule(parent, x, y, width)
    local line = parent:CreateTexture(nil, "BORDER")
    line:SetPoint("TOPLEFT", x, -y)
    line:SetSize(width, 1)
    line:SetColorTexture(0.35, 0.48, 0.59, 0.27)
    return line
end

function ui.Header(parent, title, scope, subtitle)
    local heading = ui.Label(parent, title, 12, 9, nil, "title")
    if scope and scope ~= "" then
        local label = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("LEFT", heading, "RIGHT", 14, 0)
        label:SetTextColor(0.56, 0.77, 0.78)
        label:SetText(scope)
    end
    local note = ui.Label(parent, subtitle, 12, 40, 680, "muted")
    ui.Rule(parent, 12, 63, 680)
    return note
end

-- Inset surfaces use two layers instead of child frames above their content.
local function inset(frame, layer)
    local surface = frame:CreateTexture(nil, layer, nil, 1)
    surface:SetPoint("TOPLEFT", 1, -1)
    surface:SetPoint("BOTTOMRIGHT", -1, 1)
    return surface
end

function ui.Panel(parent, x, y, width, height)
    local panel = CreateFrame("Frame", nil, parent)
    panel:SetPoint("TOPLEFT", x, -y)
    panel:SetSize(width, height)
    ui.Fill(panel, "BACKGROUND", 0.153, 0.219, 0.274)
    inset(panel, "BACKGROUND"):SetColorTexture(0.076, 0.113, 0.153, 1)
    return panel
end

local function showReason(self)
    if not self.unavailableReason or not GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.unavailableReason, 1, 0.83, 0.53, true)
    GameTooltip:Show()
end
local function hideReason(self)
    if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
end

function ui.Button(parent, text, x, y, width, onClick, kind)
    local button = CreateFrame("Button", nil, parent)
    button:SetPoint("TOPLEFT", x, -y)
    button:SetSize(width, 28)
    local border = ui.Fill(button, "BACKGROUND", 0.20, 0.294, 0.36)
    local surface = inset(button, "BACKGROUND")
    ui.Fill(button, "HIGHLIGHT", 0.36, 0.84, 0.81, 0.15)
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("CENTER")
    label:SetWordWrap(false)
    button:SetFontString(label)
    button:SetText(text)
    button:SetScript("OnClick", onClick)
    function button:SetSelected(on)
        if on then
            border:SetColorTexture(0.22, 0.63, 0.60, 1)
            surface:SetColorTexture(0.068, 0.269, 0.287, 1)
            label:SetTextColor(0.71, 1, 0.936)
        elseif kind == "primary" then
            border:SetColorTexture(0.36, 0.83, 0.765, 1)
            surface:SetColorTexture(0.256, 0.716, 0.663, 1)
            label:SetTextColor(0.016, 0.105, 0.13)
        else
            border:SetColorTexture(0.20, 0.294, 0.36, 1)
            surface:SetColorTexture(0.112, 0.171, 0.222, 1)
            label:SetTextColor(0.86, 0.919, 0.948)
        end
    end
    function button:SetAvailable(enabled, reason)
        self.unavailableReason = not enabled and reason or nil
        self:SetEnabled(not not enabled)
        self:SetAlpha(enabled and 1 or 0.48)
    end
    button:SetSelected(false)
    if button.SetMotionScriptsWhileDisabled then button:SetMotionScriptsWhileDisabled(true) end
    button:SetScript("OnEnter", showReason)
    button:SetScript("OnLeave", hideReason)
    return button
end

function ui.Check(parent, text, x, y, onClick)
    local box = CreateFrame("CheckButton", nil, parent)
    box:SetPoint("TOPLEFT", x, -y)
    box:SetSize(26, 26)
    local outline = ui.Icon(box, 12, 24)
    outline:SetPoint("CENTER")
    outline:SetVertexColor(0.42, 0.57, 0.65)
    local checked = ui.Icon(box, 13, 24)
    checked:SetPoint("CENTER")
    checked:SetVertexColor(0.38, 0.88, 0.79)
    box:SetCheckedTexture(checked)
    local muted = ui.Icon(box, 13, 24)
    muted:SetPoint("CENTER")
    muted:SetVertexColor(0.32, 0.47, 0.5)
    box:SetDisabledCheckedTexture(muted)
    local hover = box:CreateTexture(nil, "HIGHLIGHT")
    hover:SetPoint("CENTER")
    hover:SetSize(19, 19)
    hover:SetColorTexture(0.43, 0.85, 0.79, 0.28)
    local label = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", box, "RIGHT", 3, 0)
    label:SetTextColor(0.865, 0.902, 0.93)
    label:SetText(text)
    box:SetHitRectInsets(0, -label:GetStringWidth() - 4, 0, 0)
    box:SetScript("OnClick", onClick)
    return box
end

function ui.Slider(parent, title, x, y, width, minimum, maximum, step, format, onChange)
    ui.Label(parent, title, x, y)
    local value = ui.Label(parent, "", x + width - 100, y, 100, "accent")
    value:SetJustifyH("RIGHT")
    local bar = CreateFrame("Slider", nil, parent)
    bar:SetPoint("TOPLEFT", x, -y - 20)
    bar:SetSize(width, 20)
    bar:SetOrientation("HORIZONTAL")
    bar:SetMinMaxValues(minimum, maximum)
    bar:SetValueStep(step)
    bar:SetObeyStepOnDrag(true)
    local track = bar:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT")
    track:SetPoint("RIGHT")
    track:SetHeight(4)
    track:SetColorTexture(0.17, 0.25, 0.31, 1)
    local fill = bar:CreateTexture(nil, "BORDER")
    fill:SetPoint("LEFT")
    fill:SetHeight(4)
    fill:SetColorTexture(0.19, 0.61, 0.59, 1)
    local thumb = bar:CreateTexture(nil, "OVERLAY")
    thumb:SetSize(10, 16)
    thumb:SetColorTexture(0.54, 0.95, 0.87, 1)
    bar:SetThumbTexture(thumb)
    local syncing
    local function update(v)
        value:SetText(format(v))
        local low, high = bar:GetMinMaxValues()
        local fraction = high > low and math.max(0, math.min(1, (v - low) / (high - low))) or 0
        fill:SetWidth(math.max(1, width * fraction))
        fill:SetShown(fraction > 0)
    end
    function bar:SyncValue(v)
        syncing = true
        self:SetValue(v)
        update(v)
        syncing = false
    end
    bar:SetScript("OnValueChanged", function(_, v)
        if syncing then return end
        local low, high = bar:GetMinMaxValues()
        local n = math.min(high, low + math.floor((v - low) / step + 0.5) * step)
        update(n)
        onChange(n)
    end)
    return bar
end

function ui.Tabs(parent, titles, x, y, width, onSelect)
    local buttons, markers = {}, {}
    local function selectTab(index)
        if not buttons[index] then return end
        for i, button in ipairs(buttons) do
            button:SetSelected(i == index)
            markers[i]:SetShown(i == index)
        end
        onSelect(index)
    end
    local step = (width + 4) / #titles
    for i, title in ipairs(titles) do
        local left = math.floor((i - 1) * step)
        local button = ui.Button(parent, title, x + left, y, math.floor(i * step) - left - 4,
            function() selectTab(i) end)
        button:SetHeight(32)
        local marker = button:CreateTexture(nil, "ARTWORK")
        marker:SetPoint("BOTTOMLEFT", 1, 0)
        marker:SetPoint("BOTTOMRIGHT", -1, 0)
        marker:SetHeight(2)
        marker:SetColorTexture(0.41, 0.89, 0.81, 1)
        buttons[i], markers[i] = button, marker
    end
    return selectTab
end

ui.atlas = "Interface\\AddOns\\TinyUI\\Artwork.tga"
function ui.Icon(parent, index, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    local x, y = (index % 8) * 64 + 2, math.floor(index / 8) * 64 + 2
    icon:SetTexture(ui.atlas)
    icon:SetTexCoord(x / 512, (x + 60) / 512, y / 512, (y + 60) / 512)
    icon:SetSize(size, size)
    return icon
end

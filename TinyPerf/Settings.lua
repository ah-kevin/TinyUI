local _, ns = ...
local panel, refreshStandalone, refreshEmbedded
local corners = {{"左上", "TOPLEFT"}, {"右上", "TOPRIGHT"}, {"左下", "BOTTOMLEFT"}, {"右下", "BOTTOMRIGHT"}}

function ns.RefreshSettings()
    if panel and panel:IsVisible() then refreshStandalone() end
    if refreshEmbedded then refreshEmbedded() end
end

local function Label(parent, label, x, y)
    local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    text:SetPoint("TOPLEFT", x, y)
    text:SetText(label)
    return text
end

local function Button(parent, label, x, y, width, callback)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 26)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(label)
    button:SetScript("OnClick", callback)
    return button
end

local function Check(parent, key, label, x, y)
    local button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    button:SetSize(26, 26)
    button:SetPoint("TOPLEFT", x, y)
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    button.text:SetPoint("LEFT", button, "RIGHT", 3, 0)
    button.text:SetText(label)
    button:SetScript("OnClick", function(self)
        TinyPerfDB[key] = self:GetChecked() and true or false
        ns.Apply()
    end)
    return button
end

local function Slider(parent, key, title, y, minimum, maximum, step, format)
    local label = Label(parent, title, 24, y)
    local value = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    value:SetPoint("TOPRIGHT", -26, y)
    local slider = CreateFrame("Slider", nil, parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", 30, y - 26)
    slider:SetPoint("TOPRIGHT", -40, y - 26)
    slider:SetHeight(18)
    slider:SetMinMaxValues(minimum, maximum)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    if slider.Low then slider.Low:SetText("") end
    if slider.High then slider.High:SetText("") end
    if slider.Text then slider.Text:SetText("") end
    slider:SetScript("OnValueChanged", function(_, amount)
        amount = math.floor(amount / step + 0.5) * step
        value:SetText(format(amount))
        if parent.refreshing or TinyPerfDB[key] == amount then return end
        TinyPerfDB[key] = amount
        ns.Apply(key == "interval")
    end)
    return slider
end

local function BuildControls(parent, embedded)
    if embedded then
        Label(parent, "实时预览", 24, -15)
        local preview = ns.CreatePreview(parent)
        preview:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, -34)
    else
        local subtitle = Label(parent, "修改后即时预览 · 自动保存", 24, -44)
        subtitle:SetTextColor(0.66, 0.7, 0.76)
    end

    Label(parent, "显示内容", 24, -80)
    local checks = {
        fps = Check(parent, "fps", "帧数", 24, -102),
        home = Check(parent, "home", "本地延迟", 116, -102),
        world = Check(parent, "world", "世界延迟", 220, -102),
        clock = Check(parent, "clock", "本地时间", 326, -102),
        colors = Check(parent, "colors", "异常数值变色", 24, -338),
        locked = Check(parent, "locked", "锁定位置（鼠标穿透）", 220, -338),
    }
    local sliders = {
        fontSize = Slider(parent, "fontSize", "字号", -154, 12, 28, 1,
            function(v) return string.format("%d", v) end),
        background = Slider(parent, "background", "背景不透明度（0 为透明）", -216, 0, 0.8, 0.05,
            function(v) return string.format("%.0f%% 不透明", v * 100) end),
        interval = Slider(parent, "interval", "刷新间隔", -278, 0.5, 5, 0.5,
            function(v) return string.format("%.1f 秒", v) end),
    }
    Label(parent, "快捷定位", 24, -386)
    for i, entry in ipairs(corners) do
        local corner = entry[2]
        Button(parent, entry[1], 24 + (i - 1) * 100, -408, 90, function() ns.Place(corner) end)
    end
    local help = Label(parent, "解锁后 Shift + 拖动信息条，右键打开设置。", 24, -452)
    help:SetTextColor(0.66, 0.7, 0.76)
    local function Refresh()
        if not TinyPerfDB then return end
        parent.refreshing = true
        for key, widget in pairs(checks) do widget:SetChecked(TinyPerfDB[key]) end
        for key, widget in pairs(sliders) do widget:SetValue(TinyPerfDB[key]) end
        parent.refreshing = nil
    end
    Button(parent, "恢复默认", 24, -486, 100, ns.Reset)
    if not embedded then Button(parent, "完成", 326, -486, 100, function() parent:Hide() end) end
    return Refresh
end

local function BuildStandalone()
    panel = CreateFrame("Frame", "TinyPerfSettings", UIParent, "BasicFrameTemplateWithInset")
    panel:Hide()
    panel:SetSize(450, 530)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel.TitleText:SetText("TinyPerf · 显示设置")
    table.insert(UISpecialFrames, "TinyPerfSettings")
    refreshStandalone = BuildControls(panel)
    panel:SetScript("OnShow", refreshStandalone)
end

function ns.OpenSettings()
    if not TinyPerfDB then return end
    if TinyUI and TinyUI.OpenPage and TinyUI.OpenPage("tinyperf") then return end
    if not panel then BuildStandalone() end
    if panel:IsShown() then
        refreshStandalone()
    else
        panel:Show()
    end
end

local function BuildEmbedded(parent)
    local ui = TinyUI.UI
    ui.Header(parent, "性能与时间", "账号共享", "在游戏画面上显示帧数、延迟和本地时间。")
    ui.Button(parent, "恢复默认", 584, 5, 108, ns.Reset)

    local previewPanel = ui.Panel(parent, 12, 74, 680, 92)
    ui.Label(previewPanel, "实时预览", 14, 12, nil, "section")
    local preview = ns.CreatePreview(previewPanel)
    preview:SetPoint("TOPLEFT", previewPanel, "TOPLEFT", 14, -38)

    local display = ui.Panel(parent, 12, 178, 680, 83)
    ui.Label(display, "显示内容", 14, 12, nil, "section")
    local checks, sliders = {}, {}
    local function CheckOption(owner, key, label, x, y)
        checks[key] = ui.Check(owner, label, x, y, function(self)
            TinyPerfDB[key] = self:GetChecked() and true or false
            ns.Apply()
        end)
    end
    CheckOption(display, "fps", "帧数", 14, 41)
    CheckOption(display, "home", "本地延迟", 172, 41)
    CheckOption(display, "world", "世界延迟", 330, 41)
    CheckOption(display, "clock", "本地时间", 488, 41)

    local appearance = ui.Panel(parent, 12, 273, 680, 173)
    ui.Label(appearance, "外观与刷新", 14, 12, nil, "section")
    local function SliderOption(key, label, x, y, minimum, maximum, step, format)
        sliders[key] = ui.Slider(appearance, label, x, y, 312, minimum, maximum, step, format, function(amount)
            if TinyPerfDB[key] == amount then return end
            TinyPerfDB[key] = amount
            ns.Apply(key == "interval")
        end)
    end
    SliderOption("fontSize", "字号", 14, 42, 12, 28, 1, function(v) return ("%d"):format(v) end)
    SliderOption("background", "背景不透明度", 354, 42, 0, 0.8, 0.05,
        function(v) return ("%.0f%%"):format(v * 100) end)
    SliderOption("interval", "刷新间隔", 14, 106, 0.5, 5, 0.5,
        function(v) return ("%.1f 秒"):format(v) end)
    CheckOption(appearance, "colors", "异常数值变色", 354, 108)

    local position = ui.Panel(parent, 12, 458, 680, 129)
    ui.Label(position, "快捷定位", 14, 12, nil, "section")
    CheckOption(position, "locked", "锁定位置（鼠标穿透）", 433, 6)
    for index, entry in ipairs(corners) do
        local corner = entry[2]
        ui.Button(position, entry[1], 14 + (index - 1) * 164, 43, 158, function() ns.Place(corner) end)
    end
    ui.Label(position, "解锁后 Shift + 拖动信息条可移动，右键打开设置。", 14, 88, nil, "muted")

    return function()
        if not TinyPerfDB then return end
        for key, widget in pairs(checks) do widget:SetChecked(TinyPerfDB[key]) end
        for key, widget in pairs(sliders) do widget:SyncValue(TinyPerfDB[key]) end
    end
end

if TinyUI and TinyUI.RegisterPage then
    TinyUI.RegisterPage("tinyperf", "性能与时间", function(parent)
        local refresh = TinyUI.UI and BuildEmbedded(parent) or BuildControls(parent, true)
        refreshEmbedded = function()
            if parent:IsVisible() then refresh() end
        end
        return function()
            refresh()
            if TinyPerfDB then ns.Update() end
        end
    end)
end

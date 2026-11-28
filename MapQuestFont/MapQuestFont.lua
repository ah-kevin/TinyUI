local addonName = ...
local defaults = { enabled = true, fixedSize = true, titleSize = 18, objectiveSize = 16 }
local minimum, maximum = 8, 28
local db, category, panel
local titleSlider, objectiveSlider, enabledButton, fixedSizeButton
local titlePreview, objectivePreview, modeLabel
local revision = 0
local queued, deferred, hooksInstalled, mapHooked, syncing = false, false, false, false, false
local originals = setmetatable({}, { __mode = "k" })
local applied = setmetatable({}, { __mode = "k" })
local events = CreateFrame("Frame")

local function ReadSize(value, fallback)
    if type(value) ~= "number" or value ~= value then return fallback end
    if value < minimum or value > maximum then return fallback end
    return math.floor(value + 0.5)
end

local function Restore(fontString, original)
    local file, size, flags = original.file, original.size, original.flags
    if original.object then
        fontString:SetFontObject(original.object)
        file, size, flags = original.object:GetFont()
    end
    -- Reassigning the same FontObject need not clear a local SetFont override.
    fontString:SetFont(file, size, flags or "")
    if original.height then fontString:SetHeight(original.height) end
    applied[fontString] = nil
end

local function ApplyFont(fontString, size, autoHeight)
    if not db.enabled or applied[fontString] == revision then return end
    local original = originals[fontString]
    if not original then
        local file, nativeSize, flags = fontString:GetFont()
        original = {
            file = file, size = nativeSize, flags = flags or "",
            object = fontString:GetFontObject(),
            height = autoHeight and fontString:GetHeight() or nil,
        }
        originals[fontString] = original
    end
    fontString:SetFont(original.file, size, original.flags)
    if autoHeight then fontString:SetHeight(0) end
    applied[fontString] = revision
end

local function ApplyPool(pool, isTitle)
    if not db.enabled then return end
    if InCombatLockdown() then deferred = true; return end
    -- Cancel only scaling below UIParent, preserving the user's global UI scale.
    local scale = db.fixedSize and (QuestScrollFrame:GetEffectiveScale() / UIParent:GetEffectiveScale()) or 1
    for frame in pool:EnumerateActive() do
        if isTitle then
            ApplyFont(frame.Text, db.titleSize / scale)
            ApplyFont(frame.TagText, db.titleSize / scale)
        else
            ApplyFont(frame.Text, db.objectiveSize / scale)
            ApplyFont(frame.Dash, db.objectiveSize / scale, true)
        end
    end
end

local function Refresh()
    if InCombatLockdown() then deferred = true; return end
    deferred = false
    if not db.enabled and not next(applied) then return end
    -- Remove our local overrides before the native quest rows are rebuilt.
    -- The pool hooks reapply the selected sizes before native height calculation.
    revision = revision + 1
    for fontString, original in pairs(originals) do
        if applied[fontString] then Restore(fontString, original) end
    end
    if hooksInstalled and WorldMapFrame:IsShown() then
        QuestLogQuests_Update()
    end
end

local function QueueRefresh()
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        Refresh()
    end)
end

local function InstallHooks()
    if not db then return end
    if WorldMapFrame and not mapHooked then
        mapHooked = true
        local lastScale = WorldMapFrame:GetScale()
        hooksecurefunc(WorldMapFrame, "SetScale", function(self)
            local scale = self:GetScale()
            if scale ~= lastScale then
                lastScale = scale
                if db.enabled then QueueRefresh() end
            end
        end)
        WorldMapFrame:HookScript("OnShow", function()
            InstallHooks()
            QueueRefresh()
        end)
    end
    if hooksInstalled or not QuestScrollFrame or not QuestScrollFrame.titleFramePool
        or not QuestScrollFrame.objectiveFramePool then return end

    hooksInstalled = true
    hooksecurefunc(QuestScrollFrame.titleFramePool, "Acquire", function(pool)
        ApplyPool(pool, true)
    end)
    hooksecurefunc(QuestScrollFrame.objectiveFramePool, "Acquire", function(pool)
        ApplyPool(pool, false)
    end)
    QueueRefresh()
end

local function UpdatePreview()
    local titleFile, nativeTitleSize, titleFlags = GameFontNormalLeft:GetFont()
    local objectiveFile, nativeObjectiveSize, objectiveFlags = ObjectiveFont:GetFont()
    titlePreview:SetFont(titleFile, db.enabled and db.titleSize or nativeTitleSize, titleFlags or "")
    objectivePreview:SetFont(objectiveFile, db.enabled and db.objectiveSize or nativeObjectiveSize, objectiveFlags or "")
    if not db.enabled then
        modeLabel:SetText("当前：原生字号（保留自定义数值）")
    elseif db.fixedSize then
        modeLabel:SetText("当前：字号不随地图缩放")
    else
        modeLabel:SetText("当前：字号跟随地图缩放")
    end
end

local function SyncPanel()
    syncing = true
    enabledButton:SetChecked(db.enabled)
    fixedSizeButton:SetChecked(db.fixedSize)
    titleSlider:SetValue(db.titleSize)
    objectiveSlider:SetValue(db.objectiveSize)
    syncing = false
    UpdatePreview()
end

local function CreateSizeSlider(key, label, y)
    local slider = CreateFrame("Slider", nil, panel)
    slider:SetPoint("TOPLEFT", 28, y)
    slider:SetSize(260, 18)
    slider:SetOrientation("HORIZONTAL")
    local track = slider:CreateTexture(nil, "BACKGROUND")
    track:SetPoint("LEFT", 0, 0)
    track:SetPoint("RIGHT", 0, 0)
    track:SetHeight(5)
    track:SetColorTexture(0.15, 0.15, 0.15, 0.9)
    slider:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    slider:GetThumbTexture():SetSize(16, 24)
    slider.Text = slider:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    slider.Text:SetPoint("BOTTOM", slider, "TOP", 0, 8)
    slider.Low = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    slider.Low:SetPoint("TOPLEFT", slider, "BOTTOMLEFT", 0, -4)
    slider.High = slider:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    slider.High:SetPoint("TOPRIGHT", slider, "BOTTOMRIGHT", 0, -4)
    slider:SetMinMaxValues(minimum, maximum)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    slider.Low:SetText(tostring(minimum))
    slider.High:SetText(tostring(maximum))
    slider:SetScript("OnValueChanged", function(self, value)
        local size = math.floor(value + 0.5)
        self.Text:SetText(label .. "：" .. size)
        if syncing then return end
        db[key] = size
        UpdatePreview()
        QueueRefresh()
    end)
    return slider
end

local function CreateSettings()
    panel = CreateFrame("Frame")
    panel.name = "地图任务字号"

    local heading = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 20, -20)
    heading:SetText("地图任务字号")

    local description = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    description:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -12)
    description:SetWidth(540)
    description:SetJustifyH("LEFT")
    description:SetText("只调整按 M 后，世界地图右侧任务列表的文字。\n保留现有字体和颜色；不修改屏幕上的任务追踪栏或地图图钉。")

    enabledButton = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    enabledButton:SetPoint("TOPLEFT", 20, -88)
    local enabledLabel = enabledButton:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    enabledLabel:SetPoint("LEFT", enabledButton, "RIGHT", 2, 0)
    enabledLabel:SetText("启用自定义字号")
    enabledButton:SetScript("OnClick", function(self)
        db.enabled = self:GetChecked()
        UpdatePreview()
        QueueRefresh()
    end)

    fixedSizeButton = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    fixedSizeButton:SetPoint("TOPLEFT", 20, -122)
    local fixedLabel = fixedSizeButton:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fixedLabel:SetPoint("LEFT", fixedSizeButton, "RIGHT", 2, 0)
    fixedLabel:SetText("字号不随地图缩放（推荐）")
    fixedSizeButton:SetScript("OnClick", function(self)
        db.fixedSize = self:GetChecked()
        UpdatePreview()
        QueueRefresh()
    end)

    titleSlider = CreateSizeSlider("titleSize", "任务标题显示字号", -190)
    objectiveSlider = CreateSizeSlider("objectiveSize", "目标与进度显示字号", -260)

    titlePreview = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    titlePreview:SetPoint("TOPLEFT", 340, -178)
    titlePreview:SetText("[7] 新的背包")
    objectivePreview = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    objectivePreview:SetPoint("TOPLEFT", 340, -248)
    objectivePreview:SetText("- 0/8 帆布脚料")

    local restore = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    restore:SetPoint("TOPLEFT", 24, -322)
    restore:SetSize(148, 26)
    restore:SetText("恢复原生字号")
    restore:SetScript("OnClick", function()
        db.enabled = false
        SyncPanel()
        QueueRefresh()
    end)

    modeLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    modeLabel:SetPoint("TOPLEFT", restore, "TOPRIGHT", 12, -6)
    modeLabel:SetWidth(330)
    modeLabel:SetJustifyH("LEFT")

    local hint = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", restore, "BOTTOMLEFT", 0, -16)
    hint:SetWidth(540)
    hint:SetJustifyH("LEFT")
    hint:SetText("设置自动保存。固定字号时，地图缩放不会放大任务文字。\n恢复原生只撤销字号覆盖，不会更改 Leatrix Maps 的窗口缩放。\n战斗中延后到脱战应用。快捷命令：/mqfont")

    panel:SetScript("OnShow", SyncPanel)
    category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
    Settings.RegisterAddOnCategory(category)
    SyncPanel()
end

events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name == addonName then
            if type(MapQuestFontDB) ~= "table" then MapQuestFontDB = {} end
            db = MapQuestFontDB
            if type(db.enabled) ~= "boolean" then db.enabled = defaults.enabled end
            if type(db.fixedSize) ~= "boolean" then db.fixedSize = defaults.fixedSize end
            db.titleSize = ReadSize(db.titleSize, defaults.titleSize)
            db.objectiveSize = ReadSize(db.objectiveSize, defaults.objectiveSize)
            CreateSettings()
        end
        InstallHooks()
    elseif event == "PLAYER_LOGIN" then
        InstallHooks()
    elseif event == "PLAYER_REGEN_ENABLED" and deferred then
        QueueRefresh()
    end
end)
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")

SLASH_MAPQUESTFONT1 = "/mqfont"
SLASH_MAPQUESTFONT2 = "/mapquestfont"
SlashCmdList.MAPQUESTFONT = function()
    Settings.OpenToCategory(category:GetID())
end
